# Design Direction: PT. Dobrak Mandiri (STELLIFORM POS & Inventaris)

Visual Direction: **Retail Modern yang Lebih Lega & Tenang**  
Audience: Kasir toko, staf gudang inventaris, dan owner/manager toko bahan bangunan `PT DOBRAK MANDIRI`.  
Dial: `ENERGY 1 / RHYTHM 2 / MOTION 1`

## Core Identity & Purpose Decisions (R-31)

- **Color (`R-01`, `R-29`, `R-25`)**: Palet dibatasi pada netral batu-hangat (`#F6F6F2` latar, `#FFFFFF` kartu, `#ECECE6` panel sekunder) dipadukan dengan satu warna inti merek (`#1E5631` hijau hutan untuk aksi utama & angka transaksi kunci) dan satu aksen operasional (`#9A3412` amber-terakota hangat untuk diskon & peringatan stok menipis), ditambah warna bahaya semantik (`#B91C1C`) khusus stok habis/galat serta pasangan kontras tinggi pada mode gelap (`#111613` / `#19201C` / `#206B3E` / `#7CD8A0`). Setiap pasangan teks >= 4.5:1 dan batas kontrol >= 3.0:1 (terverifikasi via `contrast-check.py`).
- **Dark Mode (`R-21`, `R-34`)**: Mendukung tema terang dan gelap lengkap yang dapat dialihkan langsung dari header/menu profil agar nyaman dipakai di konter kasir terang maupun area gudang redup.
- **Typography (`R-06`)**: Skala tipografi terpusat di `AppTheme` dengan proporsi tenang, hierarki judul jelas, serta `FontFeature.tabularFigures()` untuk seluruh nominal Rupiah, SKU, jumlah stok, dan rincian struk agar angka sejajar lurus saat dipindai cepat.
- **Layout & Navigation (`R-05`, `C-3`, `R-03`)**: Shell peran persisten adaptif (`NavigationBar` pada layar sempit, `NavigationRail` pada layar lebar >= 720px) sehingga staf dapat berpindah antar tugas utama dengan satu ketukan, sementara halaman beranda menyorot satu keputusan utama per peran (ringkasan shift & masuk POS untuk Kasir, status stok & akses gudang untuk Inventaris, serta tren omset & kesehatan stok untuk Owner) alih-alih 4 kartu menu identik.
- **Surface Hierarchy & Radius (`R-11`, `R-12`, `R-14`)**: Kartu bertumpu pada kontras permukaan dan garis halus tanpa bayangan berlebih; elevasi hanya dipakai untuk elemen mengambang (footer keranjang, dialog, toast). Tiga token radius baku: `8` (badge/tag), `12` (tombol/input), dan `16` (kartu/dialog/sheet).
- **Assets (`R-23`)**: Layar pembuka, halaman login, splash auth, navigation rail workspace, dan ikon aplikasi seluruh platform (Android, iOS, macOS, Web, Windows) menggunakan logo bintang geometris prismatik `StelliformLogo` (referensi visual pengguna yang diekstrak bentuk bintangnya ke palet hijau hutan `#1E5631`, aksen terakota `#9A3412`, dan mint `#EAF3EC` / `#7CD8A0` pada mode gelap) bersama wordmark resmi `STELLIFORM by` / `PT DOBRAK MANDIRI`.
- **Motion (`R-19`, `R-39`)**: `MOTION 1` dengan transisi lembut berdurasi pendek (`180ms`) saat berpindah tab/filter yang otomatis dinonaktifkan ketika `MediaQuery.disableAnimationsOf(context)` aktif. Tanpa animasi berulang/pulsing.
