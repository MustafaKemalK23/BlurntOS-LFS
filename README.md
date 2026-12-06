# FerronOS 1.0

**FerronOS 1.0** is a 100% independent, minimalist x86_64 Linux operating system built from scratch—containing zero traces, repositories, or package managers from any other Linux distribution (such as Debian, Ubuntu, or Arch).

---

## ✨ Features

- **100% Independent Kernel & Userspace:** Built directly on the official LTS Linux Kernel (`6.6.80-FerronOS`) and a static userspace with no external shared library dependencies.
- **Custom Package Manager (`frn`):** A lightweight, fast, and independent package management system built specifically for FerronOS.
- **Hybrid Boot (UEFI + Legacy BIOS):** Bootable ISO supporting both modern UEFI systems and legacy BIOS/CSM hardware.
- **Live RAM Execution:** The ~33 MB image runs entirely in memory (`initramfs`), booting in under a second without touching your host disk.
- **Custom Identity:** Features a custom `FerronOS 1.0` GRUB bootloader menu, ASCII welcome banner, and standard `root@FerronOS:~#` shell experience.

---

## 📦 `frn` Package Manager

FerronOS includes its own `.frn` package format and `frn` CLI utility:

```bash
frn list                  # List all installed packages
frn info <package_name>   # Show detailed package information
frn install <file.frn>    # Install a .frn package
frn remove <package_name> # Remove an installed package and its files
frn build <directory>     # Build a new .frn package from a directory
```

The first official package, **`ferronfetch`**, comes pre-installed (run `ferronfetch` to display system information).

---

## 🚀 Running & Testing

### Virtual Machine (VirtualBox / VMware / QEMU)
1. Create a 64-bit Linux (`Other Linux (64-bit)`) virtual machine (256 MB RAM is more than enough).
2. Attach `FerronOS-1.0-x86_64.iso` to the optical drive and boot.

### Real Hardware (USB Flash Drive)
Since the ISO is hybrid-bootable, you can flash it directly to a USB drive using **BalenaEtcher**, **Rufus (DD mode)**, or `dd`:

```bash
sudo dd if=FerronOS-1.0-x86_64.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

---

## 🛠️ Building from Source

To build the ISO from scratch on your own machine:

```bash
chmod +x build_ferronos.sh
./build_ferronos.sh
```

> **Note:** The build process runs in an isolated workspace without modifying your host system, and all temporary source/build files are automatically cleaned up upon completion.
