<div align="center">

# BlurntOS LFS 1.0

**Sıfırdan derlenen Linux çekirdeği ve BusyBox üzerine kurulu, tamamen RAM'de çalışan küçük bir Linux sistemi.**

![sürüm](https://img.shields.io/badge/s%C3%BCr%C3%BCm-1.0-yellow)
![mimari](https://img.shields.io/badge/mimari-x86__64-blue)
![çekirdek](https://img.shields.io/badge/Linux-6.6.80%20LTS-informational)
![boyut](https://img.shields.io/badge/ISO-~36%20MB-success)

![BlurntOS LFS açılış ekranı](assets/fastfetch.png)

</div>

## Özellikler

| | |
|---|---|
| **Çekirdek** | Linux 6.6.80 LTS |
| **Kullanıcı alanı** | Statik BusyBox 1.36.1 |
| **Paket yöneticisi** | `blnt` (`.blnt` paketleri) |
| **Sistem bilgisi** | BlurntOS logolu `fastfetch`, açılışta otomatik çalışır |
| **Çalışma şekli** | initramfs, diske dokunmaz |
| **Açılış** | GRUB, UEFI ve eski BIOS (Secure Boot kapalı) |

`fastfetch` ve ihtiyaç duyduğu glibc kütüphaneleri ISO'yu derleyen makineden alınır.

## İndir ve çalıştır

ISO dosyası [Releases](../../releases) sayfasındadır. USB belleğe yazmak için:

```bash
sudo dd if=BlurntOS-LFS-1.0-x86_64.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

`/dev/sdX` yerine USB belleğin aygıt adını yaz. **O aygıttaki her şey silinir.**

## `blnt` paket yöneticisi

```bash
blnt list                   # kurulu paketler
blnt info <paket>           # paket ayrıntıları
blnt install <dosya.blnt>   # paket kur
blnt remove <paket>         # paket kaldır
blnt build <klasör>         # klasörden paket üret
```

## Kaynaktan derleme

Debian tabanlı bir sistemde:

```bash
sudo apt install build-essential flex bison bc libelf-dev libssl-dev wget cpio grub-efi-amd64-bin grub-pc-bin xorriso mtools
```

```bash
bash build_blurntos.sh
```

`fastfetch` kurulu ve `PATH` içinde olmalıdır.

## Depo düzeni

```
build_blurntos.sh   ISO'yu baştan sona üretir
overlay/            sisteme eklenen dosyalar (init, ayarlar, blnt, logo, yazı tipi)
tools/              yazı tipi ve initramfs üretici betikler
assets/             ekran görüntüleri
```

Konsol yazı tipi [GNU Unifont](https://unifoundry.com/unifont/) glyph'lerinden üretilmiştir.
