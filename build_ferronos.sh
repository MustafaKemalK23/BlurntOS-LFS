#!/usr/bin/env bash
set -e

# ==============================================================================
#  FerronOS 1.0 - Automated ISO Builder
#  100% Independent, Pure Linux System (No Debian/Ubuntu/Arch traces)
# ==============================================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
BOLD='\033[1m'
NC='\033[0m'

echo -e "${CYAN}${BOLD}"
cat << "EOF"
  ______                         ____   _____ 
 |  ____|                       / __ \ / ____|
 | |__ ___ _ __ _ __ ___  _ __ | |  | | (___  
 |  __/ _ \ '__| '__/ _ \| '_ \| |  | |\___ \ 
 | | |  __/ |  | | | (_) | | | | |__| |____) |
 |_|  \___|_|  |_|  \___/|_| |_|\____/|_____/ 
 ============================================
 FerronOS 1.0 - Independent Linux Distribution
 ============================================
EOF
echo -e "${NC}"

WORKDIR="$(cd "$(dirname "$0")" && pwd)"
SRC_DIR="${WORKDIR}/src"
ROOTFS="${WORKDIR}/rootfs"
ISO_DIR="${WORKDIR}/iso"
OUT_ISO="${WORKDIR}/FerronOS-1.0-x86_64.iso"

KERNEL_VER="6.6.80"
BUSYBOX_VER="1.36.1"
NPROC=$(nproc)

echo -e "${BLUE}[*] CPU Cores: ${NPROC}${NC}"
echo -e "${BLUE}[*] Working Directory: ${WORKDIR}${NC}"

mkdir -p "${SRC_DIR}" "${ROOTFS}" "${ISO_DIR}/boot/grub"

# ------------------------------------------------------------------------------
# 1. DOWNLOAD OFFICIAL SOURCES
# ------------------------------------------------------------------------------
echo -e "\n${YELLOW}=== STEP 1: Downloading Official Sources ===${NC}"

cd "${SRC_DIR}"

if [ ! -f "busybox-${BUSYBOX_VER}.tar.bz2" ]; then
    echo -e "${GREEN}[+] Downloading BusyBox ${BUSYBOX_VER}...${NC}"
    wget -c "https://busybox.net/downloads/busybox-${BUSYBOX_VER}.tar.bz2"
fi

if [ ! -f "linux-${KERNEL_VER}.tar.xz" ]; then
    echo -e "${GREEN}[+] Downloading Linux Kernel ${KERNEL_VER} LTS...${NC}"
    wget -c "https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-${KERNEL_VER}.tar.xz"
fi

# ------------------------------------------------------------------------------
# 2. BUILD BUSYBOX (USERSPACE & UTILITIES)
# ------------------------------------------------------------------------------
echo -e "\n${YELLOW}=== STEP 2: Building FerronOS Userspace (BusyBox) ===${NC}"

cd "${SRC_DIR}"
if [ ! -d "busybox-${BUSYBOX_VER}" ]; then
    echo -e "${GREEN}[+] Extracting BusyBox archive...${NC}"
    tar -xf "busybox-${BUSYBOX_VER}.tar.bz2"
fi

cd "busybox-${BUSYBOX_VER}"
make distclean || true
make defconfig

# Build an independent static binary with no shared library dependencies
sed -i 's/# CONFIG_STATIC is not set/CONFIG_STATIC=y/' .config
sed -i 's/# CONFIG_CTTYHACK is not set/CONFIG_CTTYHACK=y/' .config

echo -e "${GREEN}[+] Compiling BusyBox statically (-j${NPROC})...${NC}"
make -j${NPROC}
make install CONFIG_PREFIX="${ROOTFS}"

# ------------------------------------------------------------------------------
# 3. CONFIGURE ROOTFS & FERRONOS IDENTITY
# ------------------------------------------------------------------------------
echo -e "\n${YELLOW}=== STEP 3: Configuring FerronOS Root Filesystem ===${NC}"

cd "${ROOTFS}"
mkdir -p dev proc sys etc root home/ferron tmp run var/log var/run mnt

# /etc/hostname
echo "FerronOS" > etc/hostname

# /etc/hosts
cat << "EOF" > etc/hosts
127.0.0.1   localhost
127.0.1.1   FerronOS
::1         localhost ip6-localhost ip6-loopback
EOF

# /etc/os-release (Distribution identity)
cat << "EOF" > etc/os-release
NAME="FerronOS"
PRETTY_NAME="FerronOS 1.0"
ID=ferronos
VERSION="1.0"
VERSION_ID="1.0"
HOME_URL="https://ferronos.org"
SUPPORT_URL="https://ferronos.org/support"
BUG_REPORT_URL="https://ferronos.org/bugs"
ANSI_COLOR="1;36"
EOF

# /etc/issue (Boot welcome banner)
cat << "EOF" > etc/issue

  ______                         ____   _____ 
 |  ____|                       / __ \ / ____|
 | |__ ___ _ __ _ __ ___  _ __ | |  | | (___  
 |  __/ _ \ '__| '__/ _ \| '_ \| |  | |\___ \ 
 | | |  __/ |  | | | (_) | | | | |__| |____) |
 |_|  \___|_|  |_|  \___/|_| |_|\____/|_____/ 

 FerronOS 1.0

EOF

# /etc/passwd & /etc/group & /etc/shadow
cat << "EOF" > etc/passwd
root:x:0:0:root:/root:/bin/sh
ferron:x:1000:1000:Ferron User:/home/ferron:/bin/sh
nobody:x:65534:65534:nobody:/:/bin/false
EOF

cat << "EOF" > etc/group
root:x:0:
ferron:x:1000:
wheel:x:10:root,ferron
users:x:100:
EOF

cat << "EOF" > etc/shadow
root:::0:99999:7:::
ferron:::0:99999:7:::
nobody:*:19000:0:99999:7:::
EOF
chmod 600 etc/shadow

# /etc/profile
cat << "EOF" > etc/profile
export PATH=/bin:/sbin:/usr/bin:/usr/sbin
export PS1='\[\033[01;32m\]\u@FerronOS\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]# '
export TERM=linux
export USER=root
export HOME=/root

alias ll='ls -lah'
alias l='ls -lh'
EOF

# /init (PID 1 init process)
cat << "EOF" > init
#!/bin/sh
export PATH=/bin:/sbin:/usr/bin:/usr/sbin
export PS1='\[\033[01;32m\]\u@FerronOS\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]# '
export USER=root
export HOME=/root
export TERM=linux
export ENV=/etc/profile

# Mount virtual filesystems
mount -t proc none /proc
mount -t sysfs none /sys
mount -t devtmpfs none /dev 2>/dev/null || true
mount -t tmpfs none /tmp
mount -t tmpfs none /run

# PTY terminal support
mkdir -p /dev/pts
mount -t devpts devpts /dev/pts 2>/dev/null || true

# Bring up loopback interface
ifconfig lo 127.0.0.1 up 2>/dev/null || true

# Set hostname
hostname FerronOS

clear
cat /etc/issue

cd /root
while true; do
    setsid cttyhack /bin/sh -l 2>/dev/null || /bin/sh -l
done
EOF

chmod +x init

# Create device nodes with fakeroot and pack initramfs
echo -e "${GREEN}[+] Creating device nodes with fakeroot and packing initramfs...${NC}"
fakeroot bash -c "
cd '${ROOTFS}'
mknod dev/console c 5 1 2>/dev/null || true
mknod dev/null c 1 3 2>/dev/null || true
chmod 600 dev/console
chmod 666 dev/null
find . -print0 | cpio --null -ov --format=newc | gzip -9 > '${ISO_DIR}/boot/initrd.img'
"

# ------------------------------------------------------------------------------
# 4. LINUX KERNEL BUILD
# ------------------------------------------------------------------------------
echo -e "\n${YELLOW}=== STEP 4: Building FerronOS Linux Kernel ===${NC}"

cd "${SRC_DIR}"
if [ ! -d "linux-${KERNEL_VER}" ]; then
    echo -e "${GREEN}[+] Extracting kernel archive...${NC}"
    tar -xf "linux-${KERNEL_VER}.tar.xz"
fi

cd "linux-${KERNEL_VER}"

echo -e "${GREEN}[+] Generating default kernel configuration (defconfig)...${NC}"
make defconfig

# Enable critical options for ISO and Live Boot
scripts/config --enable CONFIG_BLK_DEV_INITRD
scripts/config --enable CONFIG_RD_GZIP
scripts/config --enable CONFIG_DEVTMPFS
scripts/config --enable CONFIG_DEVTMPFS_MOUNT
scripts/config --enable CONFIG_ISO9660_FS
scripts/config --enable CONFIG_OVERLAY_FS
scripts/config --enable CONFIG_SQUASHFS
scripts/config --enable CONFIG_VIRTIO
scripts/config --enable CONFIG_VIRTIO_PCI
scripts/config --enable CONFIG_VIRTIO_BLK
scripts/config --enable CONFIG_VIRTIO_NET
scripts/config --enable CONFIG_EXT4_FS
scripts/config --enable CONFIG_VFAT_FS

# FerronOS branding
scripts/config --set-str CONFIG_LOCALVERSION "-FerronOS"

# Disable debug symbols to speed up compilation
scripts/config --disable CONFIG_DEBUG_INFO
scripts/config --disable CONFIG_DEBUG_INFO_DWARF_TOOLCHAIN_DEFAULT
scripts/config --disable CONFIG_DEBUG_INFO_DWARF5

make olddefconfig

echo -e "${GREEN}[+] Compiling kernel (make -j${NPROC} bzImage)...${NC}"
echo -e "${CYAN}[!] This step may take 8-15 minutes depending on your CPU.${NC}"
make -j${NPROC} bzImage

cp arch/x86/boot/bzImage "${ISO_DIR}/boot/vmlinuz"

# ------------------------------------------------------------------------------
# 5. BOOTABLE ISO GENERATION
# ------------------------------------------------------------------------------
echo -e "\n${YELLOW}=== STEP 5: Generating FerronOS Bootable ISO ===${NC}"

cat << "EOF" > "${ISO_DIR}/boot/grub/grub.cfg"
set default=0
set timeout=5

insmod efi_gop
insmod font
if loadfont ${prefix}/fonts/unicode.pf2 ; then
    insmod gfxterm
    set gfxmode=auto
    set gfxpayload=keep
    terminal_output gfxterm
fi

set menu_color_normal=light-gray/black
set menu_color_highlight=black/light-cyan

menuentry "FerronOS 1.0" {
    linux /boot/vmlinuz quiet loglevel=3
    initrd /boot/initrd.img
}

menuentry "FerronOS 1.0 (Verbose Mode)" {
    linux /boot/vmlinuz
    initrd /boot/initrd.img
}

menuentry "Reboot System" {
    reboot
}

menuentry "Power Off System" {
    halt
}
EOF

echo -e "${GREEN}[+] Creating ISO image with grub-mkrescue...${NC}"
grub-mkrescue -o "${OUT_ISO}" "${ISO_DIR}"

echo -e "\n${GREEN}${BOLD}=== SUCCESS! FerronOS ISO Created ===${NC}"
ls -lh "${OUT_ISO}"
file "${OUT_ISO}"

# ------------------------------------------------------------------------------
# 6. CLEANUP
# ------------------------------------------------------------------------------
echo -e "\n${YELLOW}=== STEP 6: Cleaning Up Build Artifacts ===${NC}"
echo -e "${BLUE}[*] Removing source code and temporary build directories...${NC}"

rm -rf "${SRC_DIR}"
rm -rf "${ROOTFS}"
rm -rf "${ISO_DIR}"

echo -e "${GREEN}${BOLD}[✔] Cleanup complete! Only the FerronOS ISO remains.${NC}"
echo -e "${CYAN}Location: ${OUT_ISO}${NC}"
