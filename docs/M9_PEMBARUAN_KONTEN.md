# M9 — Pembaruan konten Doa Harian tanpa APK baru

## Ringkasan
Aplikasi selalu menyediakan **12 doa bawaan** tanpa internet. Ketika pengguna
membuka Doa Harian, aplikasi mencoba mengunduh **doa tambahan yang sudah
ditinjau** dari:
`https://raw.githubusercontent.com/twentzyzz/Tahfidz-qur-an/main/content/daily_duas.json`.

- Pembaruan otomatis saat halaman dibuka dan tombol **Perbarui** untuk
  memeriksa secara manual.
- Hanya tambahan doa, **bukan penggantian** 12 bacaan yang sudah ada.
- Hasil berhasil disimpan ke `AppStore`; tetap muncul offline setelah
  aplikasi ditutup atau dibuka ulang.
- Jika gagal internet, respons salah, atau format tidak aman, aplikasi
  menggunakan salinan valid sebelumnya atau doa bawaan.
- Tanpa paket baru, izin Android baru, atau langganan server berbayar.
- Pencarian, kategori, favorit, dan salin doa tetap digunakan untuk tambahan.

## Cara menerbitkan konten berikutnya tanpa Android Studio
1. Buka `content/daily_duas.json` di GitHub (browser).
2. Buat branch dan PR untuk menambahkan entri pada `items`; ID harus baru dan
   tidak boleh sama dengan ID dalam 12 doa bawaan.
3. Isi semua bidang: `id`, `title`, `titleEn`, `category`,
   `arabic`, `latin`, `meaning`, `meaningEn`, `source`,
   `sourceUrl`.
4. Periksa akurasi lafaz Arab, arti dan rujukan ayat/hadis secara manual
   sebelum disetujui. Hanya `quran.com` dan `sunnah.com` untuk
   tautan sumber yang diterima. `reviewed: true` adalah **penanda proses
   editorial**, bukan bukti bahwa peninjauan sudah dilakukan oleh aplikasi.
5. Jalankan CI untuk PR, lakukan review, baru merge ke `main`.
6. Perangkat dengan aplikasi M9 yang sudah terpasang bisa mengambil data baru
   pada pembukaan halaman berikutnya dengan internet, tanpa APK baru.

## Batasan dan keamanan
- **Panel admin M10 tersedia di `admin/index.html`** untuk membuat dan memeriksa draf lewat browser. Publikasi tetap dilakukan dengan PR melalui GitHub, bukan langsung dari panel.
- **Belum ada pembaruan kode atau APK otomatis (M11)**. Tambahan fitur Flutter
  tetap memerlukan rilis baru.
- Perubahan isi 12 doa bawaan, teks Al-Qur'an, atau tajwid tidak dibenarkan
  lewat kanal pembaruan ini.
- Katalog eksternal dibatasi maksimal 100 entri / 128 KiB dan diverifikasi
  format, kategori, duplikasi, serta asal tautan sumber sebelum disimpan.
- Sumber JSON melalui HTTPS dan repositori tepercaya. Mengendalikan siapa
  yang dapat menggabungkan perubahan ke main adalah langkah penting sebelum
  publikasi, karena aplikasi belum melakukan verifikasi tanda tangan digital
  yang terpisah untuk setiap dokumen konten.
- Untuk pengguna yang belum memakai APK versi M9, perubahan JSON tidak
  otomatis bekerja. M9 harus dikirim **sekali melalui pembaruan APK**.

## QA
Jalankan `flutter analyze`, `flutter test` dan CI build APK.
Uji halaman **Beranda → Doa Harian** dengan internet dan tanpa internet;
pastikan 12 doa bawaan tetap muncul ketika offline, favorit stabil dan doa
baru yang sudah pernah diunduh tidak hilang.

Dokumentasi M10/M11 akan dibuat saat fitur tersebut diimplementasikan.
