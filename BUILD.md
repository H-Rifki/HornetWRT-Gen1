# HornetWRT AW1000 Gen1

Projek ujian peribadi Zairifki. Sasaran qualcommax/ipq807x untuk Gen1 sahaja. Tidak sesuai untuk AW1000 Ultra. Tiada penerbitan automatik.

GitHub Actions bermula apabila fail .github/workflows/gen1.yml dihantar ke main atau melalui Run workflow. Ia memasang keperluan binaan, menyemak pakej, menyediakan sumber dan menghentikan binaan jika pilihan tidak sepadan. Laporan gen1-checks disimpan selama tujuh hari. Binaan mengguna minit GitHub Actions peribadi. Had masa 330 minit.

Senarai 396 pakej ialah sasaran. Padanan sumber, ABI, konfigurasi kernel, NSS, FXS dan sokongan peranti perlu disemak. Skrip hanya menyimpan calon imej peribadi jika semakan berjaya. Calon itu belum diuji. Perlu audit sumber, rootfs dan ujian peranti sebelum flash atau penerbitan.

Hornet ialah tema utama. Carbon menggunakan versi IPK berasingan. Fungsi khas Carbon Stable-5 dan penetapan port manual dalam Modem Info belum dipulihkan. Seperti V4, konfigurasi perkakasan, Wi-Fi dan rangkaian belum disahkan setara.
