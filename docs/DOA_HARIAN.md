# Doa Harian — offline + pembaruan konten tambahan (M9)

## Ruang lingkup
Fitur baru menyediakan **12 bacaan pilihan**, meliputi makan, tidur, kebersihan,
aktivitas, doa Al-Qur’an, dan keluarga. Ke-12 doa inti dibundel langsung di kode
`DailyDuaCatalog` dan bisa dibaca **tanpa internet**. Sejak M9, aplikasi
juga dapat mengunduh **tambahan doa yang telah ditinjau**, menyimpannya di
perangkat dan menampilkannya bersama doa inti. Tanpa internet, data inti dan
tambahan yang terakhir berhasil disimpan tetap tersedia.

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

Penambahan doa lain **harus** disertai pengecekan lafaz dan referensi oleh
peninjau sebelum diterbitkan. Tidak ada generator doa otomatis. Doa inti
tidak dapat ditimpa oleh hasil unduhan; hanya tambahan yang diperbarui.

## M9 — Pembaruan konten tanpa mengubah kode Flutter
1. File publik yang dipakai:
   [content/daily_dua_updates_v1.json](../content/daily_dua_updates_v1.json).
   Setelah perubahan ditinjau dan merge ke **main**, GitHub menyediakan
   isinya melalui HTTPS di:
   `https://raw.githubusercontent.com/twentzyzz/Tahfidz-qur-an/main/content/daily_dua_updates_v1.json`.
2. **Tanpa Android Studio:** buka file JSON tadi di GitHub → klik Edit
   (ikon pensil) → tambahkan konten doa yang sudah dicek → naikkan
   `revision` (1 menjadi 2, dst.) → buat **branch dan pull request**.
   Lakukan peninjauan lafaz Arab, transliterasi, makna, kategori,
   sumber kitab/nomor ayat, dan URL sebelum menggabungkannya ke main.
3. Pada aplikasi yang sudah memiliki fitur M9, buka **Beranda → Doa
   Harian**: aplikasi memeriksa berkas tambahan secara otomatis saat
   halaman dibuka. Tombol pembaruan di bagian atas dapat digunakan untuk
   pemeriksaan manual. GitHub raw mungkin mempunyai cache sementara,
   sehingga perubahan tidak selalu muncul seketika.
4. Data yang valid disimpan di `SharedPreferences` sebagai
   `daily_dua_remote_v1`. Jika jaringan gagal, JSON rusak, URL tidak
   diizinkan, ID ganda, atau revisi turun, aplikasi memakai salinan
   valid terakhir. Revisi yang sama dengan isi berbeda ditolak.
5. Nilai `schemaVersion` harus 1; `revision` naik setiap mengubah isi.
   Daftar `items` maksimal 50 doa. Setiap item membutuhkan:
   `id`, `title`, `titleEn`, `category`, `arabic`, `latin`,
   `meaning`, `meaningEn`, `source`, dan `sourceUrl`.
   ID harus baru (tidak sama dengan 12 doa bawaan); kategori sesuai
   `DailyDuaCatalog.categories`; sumber hanya tautan HTTPS ke
   `quran.com` atau `sunnah.com`.
6. Pembaruan **tidak** mencakup ayat Al-Qur’an, terjemahan utama,
   model AI, audio, maupun kode aplikasi. Fitur baru dan perbaikan bug
   tetap perlu APK baru serta pengujian.

**Batas keamanan:** pemeriksaan otomatis memastikan struktur dan domain
rujukan, bukan menjamin kebenaran agama. Sumber serta penulisan Arab perlu
ditinjau manusia. GitHub repo harus tetap dapat diakses publik supaya
pemeriksaan konten langsung bisa dilakukan oleh aplikasi.

## Tes
- `test/daily_dua_catalog_test.dart` memeriksa 12 entri, ID unik, rujukan,
  pencarian, kategori, serta penyimpanan favorit.
- `test/daily_dua_updates_test.dart` menguji sinkronisasi online, cache
  offline, versi, penolakan data salah, dan favorit tambahan.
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
