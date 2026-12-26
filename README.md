<div align="center">

<img src="assets/banner.svg" alt="BlurntOS LFS" width="100%">

<br>

**A tiny Linux system with a kernel and userspace built from source, running entirely from RAM.**

[![Release](https://img.shields.io/github/v/release/MustafaKemalK23/BlurntOS-LFS?style=flat-square&color=f5d547&label=release)](https://github.com/MustafaKemalK23/BlurntOS-LFS/releases/latest)
![Kernel](https://img.shields.io/badge/Linux-6.6.80_LTS-111318?style=flat-square&logo=linux&logoColor=white)
![Architecture](https://img.shields.io/badge/arch-x86__64-111318?style=flat-square)
![Boot](https://img.shields.io/badge/boot-UEFI_%2B_BIOS-111318?style=flat-square)
[![License](https://img.shields.io/badge/license-MIT-111318?style=flat-square)](LICENSE)

[**Download**](https://github.com/MustafaKemalK23/BlurntOS-LFS/releases/latest) ·
[Quick start](#quick-start) ·
[Package manager](#the-blnt-package-manager) ·
[Build](#building-from-source) ·
[Changelog](CHANGELOG.md)

</div>

<p align="center"><img src="assets/boot.png" alt="BlurntOS LFS after boot, showing fastfetch" width="800"></p>

## Features

- **Built from source.** Linux 6.6.80 LTS and a static BusyBox 1.36.1.
- **Runs from RAM.** The whole system lives in the initramfs and leaves your disk alone.
- **Boots on old and new machines.** One ISO for both UEFI and legacy BIOS.
- **Its own package manager.** `blnt` installs, removes and builds `.blnt` packages.
- **fastfetch at boot.** System information next to the BlurntOS logo.

## Quick start

Download the ISO and its checksum from the [latest release](https://github.com/MustafaKemalK23/BlurntOS-LFS/releases/latest), then verify it:

```bash
sha256sum -c BlurntOS-LFS-1.0-x86_64.iso.sha256
```

### Try it in QEMU

```bash
qemu-system-x86_64 -enable-kvm -m 512 -cdrom BlurntOS-LFS-1.0-x86_64.iso
```

### Write it to a USB drive

> [!WARNING]
> This erases everything on the target drive. Replace `/dev/sdX` with your USB drive and check it with `lsblk` first.

```bash
sudo dd if=BlurntOS-LFS-1.0-x86_64.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

Turn off Secure Boot before booting from the drive.

> [!NOTE]
> The system starts in a root shell without a password, and changes are lost at power-off.
> Version 1.0 was tested in QEMU in both UEFI and BIOS mode.

## The `blnt` package manager

| Command | What it does |
|---|---|
| `blnt list` | List installed packages |
| `blnt info <package>` | Show package details |
| `blnt install <file.blnt>` | Install a package |
| `blnt remove <package>` | Remove a package and its files |
| `blnt build <directory>` | Build a package from a directory |

<details>
<summary><b>Create your own package</b></summary>

<br>

A package is a directory with a `meta` file and a `files/` tree that is copied to `/`:

```
hello/
├── meta
└── files/
    └── usr/bin/hello
```

```sh
# meta
NAME="hello"
VERSION="1.0"
DESC="Says hello"
AUTHOR="You"
```

```bash
blnt build hello
blnt install hello-1.0.blnt
```

Optional `preinst.sh`, `postinst.sh` and `prerm.sh` scripts run before install, after install and before removal.

</details>

<details>
<summary><b>More screenshots</b></summary>

<br>

<p align="center">
<img src="assets/grub.png" alt="GRUB boot menu" width="800"><br><br>
<img src="assets/blnt.png" alt="blnt list and os-release output" width="800">
</p>

</details>

## Building from source

On a Debian-based system, install the build tools. `fastfetch` must also be installed and in your `PATH`.

```bash
sudo apt install build-essential flex bison bc libelf-dev libssl-dev wget grub-efi-amd64-bin grub-pc-bin xorriso mtools
```

```bash
git clone https://github.com/MustafaKemalK23/BlurntOS-LFS.git
cd BlurntOS-LFS
./build_blurntos.sh
```

The script downloads the sources, builds everything and writes the ISO to the project directory. Compiling the kernel takes most of the time.

## Project layout

```
.
├── build_blurntos.sh   Builds the ISO from start to finish
├── overlay/            Files added to the system: init, settings, blnt, logo, font
├── tools/              Console font and initramfs generators
└── assets/             Logo and screenshots
```

## Credits

[Linux](https://kernel.org) · [BusyBox](https://busybox.net) · [GNU GRUB](https://www.gnu.org/software/grub/) · [fastfetch](https://github.com/fastfetch-cli/fastfetch) · [GNU Unifont](https://unifoundry.com/unifont/) (console font glyphs)

`fastfetch` and the glibc libraries it needs are copied from the build machine; the release ISO was built on a Debian-based system.

## License

The files in this repository are released under the [MIT License](LICENSE). Bundled third-party software keeps its own license, including Linux and BusyBox (GPL-2.0), GRUB (GPL-3.0), glibc (LGPL-2.1) and the GNU Unifont glyphs in the console font.
