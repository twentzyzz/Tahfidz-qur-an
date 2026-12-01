# M5 — QA regresi, privasi, dan demo Tahfidz Quran

Checklist ini melengkapi pengujian otomatis. Lulus CI bukan bukti bahwa aplikasi sudah aman di semua HP Android. Semua langkah manual di bawah masih harus dicatat hasilnya pada perangkat nyata sebelum milestone M5 dinyatakan selesai.

## Sebelum pengujian

- Pastikan branch yang diuji dan SHA commit dicatat.
- Simpan backup data pengguna melalui Pengaturan sebelum menguji pemulihan data.
- Jangan uninstall aplikasi yang masih menyimpan hafalan tanpa backup terverifikasi.
- Jangan menggunakan bacaan Al-Qur'an buatan AI sebagai data referensi.

## Gerbang otomatis

Jalankan dari checkout bersih dengan Flutter dan Android SDK yang sesuai pipeline CI. Model AI memerlukan persiapan aset sesuai panduan di `docs/OFFLINE_RECITATION.md`.

```sh
python tool/prepare_offline_model.py
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter build apk --debug
```

Jika Flutter lokal lebih baru dari yang dikunci di CI, jangan diam-diam meng-commit perubahan `pubspec.lock`; pakai versi Flutter yang sama dengan workflow atau audit selisih dependency secara terpisah.

## Uji manual perangkat Android (status awal: belum diverifikasi)

| Area | Skenario wajib | Hasil / bukti |
| --- | --- | --- |
| Al-Qur'an dan 30 Juz | Buka surah dan juz awal/akhir, scroll, geser mushaf, ubah ukuran font, lanjutkan bacaan dan bookmark | Belum diuji di HP |
| Hafalan | Ubah status satu ayat, pastikan target, progres, riwayat dan murajaah sinkron setelah aplikasi dibuka kembali | Belum diuji di HP |
| Kuis dan flashcard | Mainkan latihan, simpan hasil, cek riwayat dan statistik, tutup dan buka lagi aplikasi | Belum diuji di HP |
| Audio streaming dan M2 | Putar ayat online, unduh Al-Fatihah, aktifkan mode pesawat, putar dari cache, hentikan/ulang unduhan, hapus cache | Belum diuji di HP |
| AI offline M4 | Tolak izin mikrofon, izinkan dan rekam, cancel saat proses, tes input hening, verifikasi rekaman sementara dibersihkan | Belum diuji di HP |
| Backup/restore | Ekspor backup, ubah satu status hafalan, preview dan restore, cek hasil setelah restart, tolak file backup rusak | Belum diuji di HP |
| Layar kecil & rotasi | Uji perangkat kecil, teks terbesar, mode gelap/terang, cek overflow dan kontrol yang terpotong | Belum diuji di HP |
| Performa | Catat startup, lag saat pindah tab/juz, ukuran APK, RAM saat AI memproses dan ruang cache audio | Belum diuji di HP |
| Privasi | Mikrofon hanya aktif saat digunakan, rekaman tidak diunggah, backup diekspor atas permintaan, tidak ada izin penyimpanan luas | Belum diuji di HP |

## Demo cadangan 3–5 menit

1. Tampilkan Beranda, 114 surah, dan 30 Juz.
2. Buka bacaan, bookmark satu ayat, lalu gunakan Lanjutkan Bacaan.
3. Peragakan hafalan, murajaah, kuis atau flashcard dan hasilnya.
4. Putar Al-Fatihah yang sudah diunduh dengan mode pesawat.
5. Tampilkan AI offline sebagai transkripsi **eksperimental**, bukan penilaian tajwid/makhraj definitif.
6. Tunjukkan pilihan backup/restore tanpa menimpa data demo sembarangan.

## Kriteria penutupan M5

- Tidak ada crash/kehilangan progres dalam alur utama pada emulator dan setidaknya satu HP fisik yang dilaporkan.
- Semua pengujian otomatis lulus pada commit yang sama dengan kandidat rilis.
- Batasan akurasi AI, sumber Quran/audio, izin, serta penandatanganan APK uji dinyatakan jelas.
- Catatan hasil dan bukti langkah manual dilampirkan ke PR sebelum merge.
