# HornetWRT-Gen1

Firmware Arcadyan AW1000 Gen1. Stable release belum tersedia; [Beta 1 (Build #9)](https://github.com/H-Rifki/HornetWRT-Gen1/releases/tag/v25.12-gen1-beta.1) untuk ujian terkawal. NSS 12.5, kernel 6.12.112, feed OPKG sendiri.

## Kemas kini selepas Beta 1 (calon, belum dikompilasi)

- Animasi boot panel AW1000, warna 5G SA/NSA/LTE, kualiti signal, aktiviti Wi-Fi, penunjuk internet berasaskan ping dan modem/telefon.
- SSID lalai `HornetWrt_5GHz` dan `HornetWrt_2.4GHz`, WPA2-PSK `password`. Tukar kata laluan selepas pemasangan. Konfigurasi Wi-Fi tersuai sedia ada dikekalkan.
- Dashboard SSH HornetWRT Gen1 25.12 tanpa menu asing; arahan shell biasa seperti `reboot` dikekalkan.
- Semua perubahan masih memerlukan kompilasi dan ujian AW1000 sebenar. Build Gen1 hanya dimulakan selepas build firmware Pro-GEN1 berjaya.

## Status ujian perkakasan — 17 Disember 2026

**Ujian boot awal lulus pada satu Arcadyan AW1000 sebenar (laporan pemilik projek).** Pemilik mengesahkan imej Gen1 Beta 1 Build #9 telah diflash; diagnostik SSH menunjukkan revision dan komponen yang sepadan. Ini bukan pengesahan bebas checksum imej yang pernah diflash atau kelulusan untuk penggunaan produksi.

| Ujian | Keputusan |
| --- | --- |
| Boot dan SSH | Lulus berdasarkan laporan pemilik dan diagnostik |
| Board / target | `arcadyan,aw1000` / `qualcommax/ipq807x` |
| Firmware / kernel | 25.12-SNAPSHOT r0-84b665b / 6.12.112 |
| QModem | 2.8.9-r1 dipasang; fungsi modem belum diuji sepenuhnya |
| NSS | qca_nss_dp, qca_nss_drv dan qca_ssdk dimuatkan; versi firmware NSS dan offload trafik sebenar belum disahkan melalui diagnostik |
| Flow offloading | Software dan hardware diaktifkan dalam UCI; bukan bukti acceleration sebenar |
| Internet / HTTPS | Google, GitHub melalui CURL dan GitHub Raw berjaya |
| OPKG feed | `opkg update` dan pengesahan tandatangan lulus; jumlah indeks pakej yang boleh dibaca belum disahkan |
| Hornet Theme r4 | SHA256 IPK lulus; upgrade r3 ke r4 berjaya, paparan LuCI belum diuji sepenuhnya |
| Uptime | 4 jam 28 minit pada masa diagnostik; bukan ujian ketahanan jangka panjang |
| Isu diketahui | WGET/uclient-fetch timeout ke github.com; CURL berjaya memuat turun IPK. Punca dalaman belum dikenal pasti. |

**Masih perlu diuji sebelum keluaran stabil:** cold boot/reboot, pemulihan, kestabilan 24–72 jam, Wi-Fi dan LAN, 5G SA/NSA, band/cell lock, LED, modem, throughput dan kaunter NSS sebenar, serta keserasian pakej/kernel ABI. Kekalkan status Beta 1; jangan flash pada model lain atau paksa sysupgrade. Ujian satu peranti tidak menjamin semua unit serasi.

## SSH: Muat turun dan semak firmware AW1000 Gen1

**Beta: ujian boot awal lulus pada satu AW1000, tetapi pengesahan penuh perkakasan dan recovery belum selesai.** Arahan ini hanya memuat turun, menyediakan sandaran dan menjalankan ujian keserasian; ia tidak menjalankan flash. Pastikan model AW1000 Gen1, bekalan kuasa stabil, sambungan LAN, recovery yang diketahui dan ruang /tmp mencukupi (sekurang-kurangnya 80 MiB). Jangan gunakan untuk pemasangan factory atau model lain.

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
  download "$d/$f" "https://github.com/H-Rifki/HornetWRT-Gen1/releases/download/v25.12-gen1-beta.1/$f" 900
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

Panduan SSH memilih CURL dahulu (retry, timeout dan redirect HTTPS), kemudian WGET jika CURL tiada atau gagal. Fail sementara dibuang jika download atau ujian gagal. Pada satu AW1000, CURL berjaya memuat turun aset Hornet Theme walaupun WGET/uclient-fetch timeout. Muat turun imej firmware melalui panduan CURL ini belum diuji secara khusus pada router tersebut; pemilik mengesahkan Beta 1 sudah berjalan. Ini bukan pembaikan downloader OPKG atau konfigurasi Passwall2.

### OPKG HornetWRT Gen1 (firmware dan ABI sepadan sahaja)

```sh
opkg update
opkg list-upgradable
```

Feed asal bertandatangan: https://github.com/H-Rifki/HornetWRT-Gen1/tree/packages-gen1 . Jangan naik taraf semua pakej sistem/kernel secara pukal.

[Semua release](https://github.com/H-Rifki/HornetWRT-Gen1/releases) · [Feed pakej](https://github.com/H-Rifki/HornetWRT-Gen1/tree/packages-gen1)
