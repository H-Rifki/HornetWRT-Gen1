# HornetWRT Gen1 package feed

Signed IPKs from HornetWRT Gen1 build 9 (NSS 12.5, kernel 6.12.112, AW1000 Gen1).
Source/build configuration: https://github.com/Zairifki/HornetWRT-Gen1/tree/e8fc02df2ce5dd0873b95584b1e707a97928d48c
Build logs and artifacts: https://github.com/Zairifki/HornetWRT-Gen1/actions/runs/49989556128

This is the original signed package artifact, without changes to its index or signing key.
Packages retain their respective upstream licenses and copyrights; refer to the build source configuration and package metadata for upstream source references.
Use only with the matching firmware and its installed public key. Kernel and libc files are not indexed; do not manually upgrade them.

## Pasang pakej melalui SSH

Gunakan firmware HornetWRT Gen1 yang sepadan dengan kernel dan ABI feed ini serta kunci awam asal. Semak indeks dan tandatangan sebelum memasang.

```sh
opkg update && opkg list
```

Contoh memasang tema Hornet versi dalam feed (bukan versi beta r4):

```sh
opkg update && opkg install luci-theme-hornet
```

Semak versi lebih baharu tanpa mengubah sistem:

```sh
opkg list-upgradable
```

[Release firmware dan panduan SSH](https://github.com/Zairifki/HornetWRT-Gen1/releases/tag/v25.12-gen1-beta.1). Jangan jalankan naik taraf pukal pakej sistem atau kmod.
