#!/usr/bin/env bash
set -e

# ==============================================================================
#  BlurntOS LFS 1.0 - Automated ISO Builder
#  Kernel and BusyBox built from source
# ==============================================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
BOLD='\033[1m'
NC='\033[0m'

echo -e "${CYAN}${BOLD}"
cat "$(dirname "$0")/overlay/etc/fastfetch/blurntos.txt" | sed 's/\$1//g'
echo "  BlurntOS LFS 1.0"
echo -e "${NC}"

WORKDIR="$(cd "$(dirname "$0")" && pwd)"
SRC_DIR="${WORKDIR}/src"
ROOTFS="${WORKDIR}/rootfs"
ISO_DIR="${WORKDIR}/iso"
OUT_ISO="${WORKDIR}/BlurntOS-LFS-1.0-x86_64.iso"

KERNEL_VER="6.6.80"
BUSYBOX_VER="1.36.1"
NPROC=$(nproc)
# Keep the builder's user and host name out of the kernel version string
export KBUILD_BUILD_USER=blurnt KBUILD_BUILD_HOST=BlurntOS
export TAR_OPTIONS=--no-same-owner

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
echo -e "\n${YELLOW}=== STEP 2: Building BlurntOS LFS Userspace (BusyBox) ===${NC}"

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
# 3. CONFIGURE ROOTFS & BLURNTOS IDENTITY
# ------------------------------------------------------------------------------
echo -e "\n${YELLOW}=== STEP 3: Configuring BlurntOS LFS Root Filesystem ===${NC}"

cd "${ROOTFS}"
mkdir -p dev proc sys etc root home/blurnt tmp run var/log var/run mnt

# BlurntOS identity, init, the blnt package manager and fastfetch settings
cp -a "${WORKDIR}/overlay/." "${ROOTFS}/"
chmod +x init bin/blnt

# fastfetch and the libraries it needs are copied from the build machine
FASTFETCH="$(command -v fastfetch)" || { echo -e "${RED}[!] Install fastfetch first.${NC}"; exit 1; }
install -Dm755 "$(readlink -f "$FASTFETCH")" usr/bin/fastfetch
for lib in $(ldd "$FASTFETCH" | grep -o '/[^ )]*'); do
    install -Dm755 "$(readlink -f "$lib")" "${ROOTFS}${lib}"
done

python3 "${WORKDIR}/tools/mkinitrd.py" "${ROOTFS}" "${ISO_DIR}/boot/initrd.img"

# ------------------------------------------------------------------------------
# 4. LINUX KERNEL BUILD
# ------------------------------------------------------------------------------
echo -e "\n${YELLOW}=== STEP 4: Building BlurntOS LFS Linux Kernel ===${NC}"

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

# Display output (without these the screen stays black after boot on UEFI)
for opt in FB FB_EFI FB_VESA SYSFB_SIMPLEFB DRM_SIMPLEDRM DRM_BOCHS DRM_VIRTIO_GPU DRM_FBDEV_EMULATION FRAMEBUFFER_CONSOLE; do
    scripts/config --enable "CONFIG_${opt}"
done

# BlurntOS LFS branding
scripts/config --set-str CONFIG_LOCALVERSION "-BlurntOS"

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
echo -e "\n${YELLOW}=== STEP 5: Generating BlurntOS LFS Bootable ISO ===${NC}"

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
set menu_color_highlight=black/yellow

menuentry "BlurntOS LFS 1.0" {
    linux /boot/vmlinuz quiet loglevel=3
    initrd /boot/initrd.img
}

menuentry "BlurntOS LFS 1.0 (Verbose Mode)" {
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

echo -e "\n${GREEN}${BOLD}=== SUCCESS! BlurntOS LFS ISO Created ===${NC}"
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

echo -e "${GREEN}${BOLD}[✔] Cleanup complete! Only the BlurntOS LFS ISO remains.${NC}"
echo -e "${CYAN}Location: ${OUT_ISO}${NC}"
