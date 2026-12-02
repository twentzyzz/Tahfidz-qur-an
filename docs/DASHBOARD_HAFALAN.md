# Dashboard Hafalan Terpadu

Fitur ke-6 dalam kelanjutan roadmap setelah Tajwid Berwarna (PR #31).

## Lokasi

Buka aplikasi → tab **Progres** → tombol **Dashboard Hafalan**.

Dashboard menyatukan metrik dari penyimpanan lokal:
- Ayat berstatus `done` dan `learning`, berdasarkan referensi ayat valid.
- Murajaah jatuh tempo hanya dari ayat yang **masih** berstatus `done`.
- Jumlah surah yang seluruh ayatnya berstatus `done`.
- Target penandaan hafalan harian, dengan tombol membuka rencana hafalan.
- Aktivitas tujuh hari terakhir (jumlah referensi ayat unik yang pernah ditandai `done` pada tanggal itu).
- Tiga surah yang sedang atau pernah dipelajari, dengan tautan ke pembaca hafalan.

Persentase global menggunakan jumlah ayat dari metadata 114 surah yang dibundel.
Grafik aktivitas historis **tetap mencatat** penandaan setelah status direset;
angka itu tidak sama dengan ayat hafal saat ini. Penilaian latihan tetap manual,
**bukan** validasi bacaan atau tajwid otomatis.

Tidak ada API baru, penyimpanan baru, atau migrasi. Halaman mendengarkan perubahan
AppStore, supaya ringkasan diperbarui saat status lokal diubah.

## Verifikasi sebelum merge

Jalankan di root repo:

```powershell
flutter pub get --enforce-lockfile
flutter analyze
flutter test test/memorization_dashboard_test.dart
flutter test test/memorization_dashboard_widget_test.dart
flutter test
flutter build apk --debug
```

Cek juga **GitHub Actions PR #32** (Analyze, Tests, Build debug dan release APK).

## Uji Android Studio / emulator

1. Buka tab **Progres** → **Dashboard Hafalan** dan periksa data kosong (0 ayat, target sesuai pengaturan).
2. Di menu Hafalan tandai satu ayat `Sudah hafal`, lalu kembali ke dashboard. Metrik dan daftar surah harus berubah.
3. Tandai ayat lain `Sedang dihafal`. Metrik learning harus naik, tetapi memorized tidak.
4. Ubah target harian lewat tab Progres. Kembali ke dashboard, periksa target dan sisa ayat.
5. Tekan **Lihat rencana hafalan**, buka rencana harian; tekan salah satu surah di daftar untuk membukanya.
6. Reset satu status `Sudah hafal` ke `Belum hafal`: total hafalan turun, tetapi riwayat aktivitas pada tanggalnya tetap ada.
7. Uji mode gelap, bahasa Inggris, layar sempit dan font lebih besar. Periksa overflow dan akses tombol.

**Jangan merge** sebelum CI lolos dan uji manual UI selesai.
