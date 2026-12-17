# HornetWRT-Gen1

Firmware Arcadyan AW1000 Gen1. Stable release belum tersedia; [Beta 1 (Build #9)](https://github.com/Zairifki/HornetWRT-Gen1/releases/tag/v25.12-gen1-beta.1) untuk ujian terkawal. NSS 12.5, kernel 6.12.112, feed OPKG sendiri.

## SSH: Muat turun dan semak firmware AW1000 Gen1

**Beta, belum disahkan boot pada perkakasan sebenar.** Arahan ini hanya memuat turun, menyediakan sandaran dan menjalankan ujian keserasian; ia tidak menjalankan flash. Pastikan model AW1000 Gen1, bekalan kuasa stabil, sambungan LAN, recovery yang diketahui dan ruang /tmp mencukupi (sekurang-kurangnya 80 MiB). Jangan gunakan untuk pemasangan factory atau model lain.

```sh
(
  set -e
  umask 077
  cat /tmp/sysinfo/board_name
  test "$(cat /tmp/sysinfo/board_name)" = 'arcadyan,aw1000'
  df -h /tmp
  sysupgrade -b /tmp/hornet-backup.tar.gz
  cd /tmp
  f='hornetwrt-25.12-snapshot-r0-84b665b-qualcommax-ipq807x-arcadyan_aw1000-squashfs-sysupgrade.bin'
  d=$(mktemp -d /tmp/hornet-fw.XXXXXX)
  trap 'rm -rf "$d"' EXIT
  download() {
    if command -v curl >/dev/null 2>&1; then
      if curl -fL --proto '=https' --proto-redir '=https' --retry 3 --connect-timeout 15 --max-time "$3" -o "$1" "$2"; then
        return 0
      fi
      echo "CURL gagal; mencuba WGET." >&2
    fi
    if command -v wget >/dev/null 2>&1; then
      for attempt in 1 2 3; do
        rm -f "$1"
        if wget -T 30 -O "$1" "$2"; then return 0; fi
        sleep 2
      done
    fi
    rm -f "$1"
    echo "Download gagal. Semak sambungan GitHub, DNS dan proxy." >&2
    return 1
  }
  download "$d/$f" "https://github.com/Zairifki/HornetWRT-Gen1/releases/download/v25.12-gen1-beta.1/$f" 900
  printf '%s  %s\n' '802744c5ab604e7c4301302b63285db6488846dc15f48a49f9ab6e7edff4bed3' "$d/$f" | sha256sum -c -
  sysupgrade -T "$d/$f"
  mv -f "$d/$f" "/tmp/$f"
)
```

Salin sandaran `/tmp/hornet-backup.tar.gz` ke komputer dan simpan di tempat selamat (ia mungkin mengandungi kata laluan). Ujian `sysupgrade -T` bukan jaminan boot. Jangan flash beta ini sehingga keserasian perkakasan dan recovery disahkan. Apabila ujian perkakasan dibenarkan dan semuanya sudah disahkan, arahan sysupgrade biasa dari sesi LAN ialah:

```sh
sysupgrade -T '/tmp/hornetwrt-25.12-snapshot-r0-84b665b-qualcommax-ipq807x-arcadyan_aw1000-squashfs-sysupgrade.bin' &&
sysupgrade '/tmp/hornetwrt-25.12-snapshot-r0-84b665b-qualcommax-ipq807x-arcadyan_aw1000-squashfs-sysupgrade.bin'
```

Arahan kedua memulakan flash dan reboot; jangan putuskan kuasa. Jangan gunakan `-F`. Tidak perlu menjalankan arahan flash untuk membaiki OPKG.

### Jika WGET timeout

Panduan SSH memilih CURL dahulu (retry, timeout dan redirect HTTPS), kemudian WGET jika CURL tiada atau gagal. Fail sementara dibuang jika download atau ujian gagal. Pada satu AW1000, CURL berjaya memuat turun aset Hornet Theme walaupun WGET/uclient-fetch timeout. Firmware ini belum diuji muat turun pada router tersebut. Ini bukan pembaikan downloader OPKG atau konfigurasi Passwall2.

### OPKG HornetWRT Gen1 (firmware dan ABI sepadan sahaja)

```sh
opkg update
opkg list-upgradable
```

Feed asal bertandatangan: https://github.com/Zairifki/HornetWRT-Gen1/tree/packages-gen1 . Jangan naik taraf semua pakej sistem/kernel secara pukal.

[Semua release](https://github.com/Zairifki/HornetWRT-Gen1/releases) · [Feed pakej](https://github.com/Zairifki/HornetWRT-Gen1/tree/packages-gen1)
