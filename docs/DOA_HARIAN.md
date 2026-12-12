# Doa Harian — fitur offline Mushaf

## Ruang lingkup
Fitur baru menyediakan **12 bacaan pilihan**, meliputi makan, tidur, kebersihan,
aktivitas, doa Al-Qur’an, dan keluarga. Semuanya dibundel langsung di kode
`DailyDuaCatalog` dan bisa dibaca **tanpa internet**.

Setiap bacaan menyertakan:
- Judul Indonesia dan Inggris,
- Teks Arab,
- Latin untuk membantu pembaca pemula,
- Arti ringkas (bahasa Indonesia dan Inggris),
- Referensi yang bisa diverifikasi (kitab/hadits atau nomor surah/ayat)
  dan URL sumber untuk disalin.

Fungsi pengguna:
1. Buka **Beranda → Doa Harian**; tab navigasi Al-Qur’an/30 Juz/Hafalan/
   Progres tidak diubah.
2. Cari berdasarkan judul, Arab (dengan/tanpa harakat), Latin termasuk
   macron, atau arti; saring berdasarkan kategori.
3. Simpan favorit dengan tombol bookmark dan tampilkan hanya favorit.
4. Buka detail, salin doa atau tautan sumber.
5. Favorit disimpan secara lokal di AppStore (kunci
   `dailyDuaFavorites`), mengikuti mekanisme backup pengguna yang sudah ada.

## Catatan akurasi & sumber
Teks hadits adalah kutipan kalimat doa **bukan** seluruh matan hadits.
Petikan Al-Qur’an ditandai **(petikan ayat)**, bukan diklaim satu ayat penuh.
Arti dalam aplikasi merupakan parafrasa ringkas Indonesia/Inggris;
transliterasi hanyalah panduan bantu dan **tidak** menggantikan pelafalan Arab.

| Bacaan | Sumber primer |
|---|---|
| Sebelum makan & lupa bismillah | [Jami’ at-Tirmidhi 1858](https://sunnah.com/tirmidhi/25/75) |
| Sebelum tidur & bangun tidur | [Sahih al-Bukhari 6324](https://sunnah.com/bukhari/80/21) |
| Sebelum masuk kamar mandi | [Sahih al-Bukhari 142](https://sunnah.com/bukhari/4/8) |
| Keluar kamar mandi | [Sunan Abi Dawud 30](https://sunnah.com/abudawud/1/30) |
| Keluar rumah | [Sunan Abi Dawud 5095](https://sunnah.com/abudawud:5095) |
| Mohon tambahan ilmu | [QS. Taha 20:114](https://quran.com/20/114) |
| Rahmat untuk orang tua | [QS. Al-Isra 17:24](https://quran.com/17/24) |
| Kebaikan dunia & akhirat | [QS. Al-Baqarah 2:201](https://quran.com/2/201) |
| Memohon ampun | [QS. Al-A’raf 7:23](https://quran.com/7/23) |
| Keluarga | [QS. Al-Furqan 25:74](https://quran.com/25/74) |

Penambahan doa lain harus disertai pengecekan lafaz dan referensi terlebih
dahulu. Tidak ada generator doa otomatis atau unduhan dari layanan eksternal.

## Tes
- `test/daily_dua_catalog_test.dart` memeriksa 12 entri, ID unik, rujukan,
  pencarian, kategori, serta penyimpanan favorit.
- `test/daily_dua_widget_test.dart` memeriksa halaman daftar/detail,
  pencarian, favorit, penyalinan, dan layar kecil dengan ukuran huruf besar.
- `flutter analyze`, `flutter test`, build debug/release dan audit AI
  offline pada GitHub Actions.

## Verifikasi Android Studio
1. `git fetch origin`, pindah ke branch fitur, `flutter pub get`.
2. `flutter run` pada emulator; buka Beranda → Doa Harian.
3. Coba kategori Makan/Tidur, cari `bismillah` atau `غفرانك`.
4. Favoritkan doa; pindah halaman lalu kembali (favorit harus tersimpan).
5. Salin teks dan link rujukan; cek dark mode, teks besar, layar kecil,
   dan koneksi internet dimatikan.
6. **Jangan merge ke main** sebelum GitHub Actions hijau dan review selesai.
