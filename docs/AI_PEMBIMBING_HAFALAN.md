# Fitur 7 — AI Pembimbing Hafalan (panduan latihan)

## Akses
Tab **Hafalan → AI Pembimbing Hafalan**, lalu pilih surah dan satu ayat dari tiga rekomendasi.

## Yang dilakukan
- Mengambil **data lokal**: status hafalan, ayat yang jatuh tempo murajaah, serta rating **penilaian mandiri** pada latihan sebelumnya.
- Menyarankan maksimal tiga ayat per surah berdasarkan prioritas yang bisa dijelaskan:
  1. Ayat berstatus hafal yang murajaahnya jatuh tempo.
  2. Ayat hafal yang terakhir dinilai **perlu diulang / dengan bantuan** oleh pengguna.
  3. Ayat berstatus sedang dihafal.
  4. Ayat baru yang belum ditandai hafal.
  5. Ayat lama untuk penyegaran bila kategori lain kosong.
- Menghubungkan satu ayat pilihan dengan **Dengar & Tirukan**, **AI Koreksi Offline** (eksperimental), dan **Ujian hafalan mandiri**.
- Perubahan status hafalan tetap hanya dari tindakan eksplisit pengguna pada fitur yang sudah ada. Halaman pembimbing dan pembaca AI **tidak** menandai ayat hafal otomatis.

## Batasan keamanan dan privasi
- Ini pembimbing latihan **berbasis aturan dan data lokal**, bukan model baru yang mengerti kualitas tilawah. AI lokal yang digunakan adalah pengenal ucapan yang telah ada.
- Model pengenal ucapan **belum dikalibrasi untuk ketepatan ayat, tajwid, atau makhraj**. Transkrip tidak digunakan untuk memvonis pengucapan benar/salah, memberi skor hafalan, atau memberikan klaim kelancaran.
- Pengolahan suara mengikuti pengendali offline yang ada: rekaman sementara dihapus setelah proses/pembatalan; penyimpanan ringkasan hanya dengan persetujuan pengguna, tanpa menyimpan audio dan transkrip.
- Latihan qari bisa membutuhkan internet jika audionya belum diunduh. Pengenalan suara menggunakan model bundled offline di Android.
- Pembimbing tidak menambah izin, dependency, API eksternal, ataupun penyimpanan baru.

## Validasi
Jalankan di Android Studio:

```powershell
flutter pub get --enforce-lockfile
flutter analyze
flutter test test/memorization_coach_test.dart
flutter test test/memorization_coach_widget_test.dart
flutter test
flutter run
```

Pengecekan manual:
- Dari tab Hafalan, buka Pembimbing dan ganti surah (termasuk surah pendek dan panjang).
- Tandai ayat sedang dipelajari / hafal, lalu lihat prioritas rekomendasi berubah.
- Pastikan Dengar & Tirukan, AI Koreksi Offline, dan Ujian Mandiri bisa dibuka.
- Pada layar 320 px, dark mode, dan teks besar, scroll tombol sampai terlihat tanpa overflow.
- Tolak izin mikrofon untuk memastikan latihan manual tetap bisa diakses.
- Periksa bahwa status hafalan tidak diubah saat membuka AI atau memproses rekaman.
