# Pengulangan ayat kustom & batas memori

## Pengulangan yang dapat dipilih
- Jumlah: 1–20 kali, dengan input angka dan preset 1/3/5/10.
- **Tiap ayat**: misalnya 3× pada ayat 1–3 => 1,1,1,2,2,2,3,3,3.
- **Seluruh rentang**: 3× pada ayat 1–3 => 1,2,3,1,2,3,1,2,3.
- Pengaturan tersimpan dengan kunci `audioRepeatCount` dan
  `audioRepeatMode` di AppStore; instalasi lama otomatis mendapat 1×
  seluruh rentang (tidak mengubah hafalan atau riwayat pengguna).
- Di Al-Qur'an utama: tombol ikon ulangi di sebelah tombol Putar Ayat.
  Di Hafalan dan 30 Juz: tombol **Ulangi** dekat tombol Putar.
  Di pemutar audio: tombol Ulangi mengganti dropdown tetap 1/3/5/10.
- Saat mengganti qari, mode dan nomor antrian saat ini tetap dipertahankan.
  Saat mengganti pengulangan dari player, ayat aktif tetap sama.
- Batas 20 kali menghindari antrean yang terus membesar karena input tanpa
  batas. Untuk rentang panjang seperti satu juz, pilih jumlah secukupnya.

## Penghematan RAM
- Cache `QuranRepository` memakai **LRU maksimal 8 surah**;
  ketika surah ke-9 dimuat, data surah yang paling lama tidak dipakai
  dilepaskan dari cache. Pembaca yang sedang terbuka tetap memegang data
  yang dipakainya.
- Anotasi Tajwid Berwarna dibaca **hanya** ketika diperlukan.
  Saat halaman Tajwid ditutup, referensi cache bersama dilepas sehingga
  anotasi dapat diambil kembali oleh garbage collector. Sumber teks Arab
  Utsmani yang ringan **tidak** dihapus atau dimodifikasi.
- `PlayerController` menentukan urutan dari **indeks** saat membangun
  playlist, bukan membuat salinan `List<Verse>` yang diperluas.
- Data EQuran.id tidak dihapus, karena masih dipakai untuk terjemahan
  Indonesia dan lokasi audio dari enam qari.
- Perubahan ini mengurangi objek yang ditahan aplikasi; **tidak**
  ada klaim pengurangan MB yang pasti tanpa profiler di perangkat fisik.

## Cara uji di Android Studio
1. Pilih branch PR, `flutter pub get`, lalu `flutter run`.
2. Al-Qur'an: pilih Al-Fatihah → ikon ulangi → 7× & Tiap ayat.
   Putar surah; harus terdengar setiap ayat selesai 7 kali sebelum lanjut.
3. Hafalan: pilih rentang ayat 1–3 → Ulangi 3× seluruh rentang →
   Putar rentang; urutan harus 1,2,3 tiga putaran.
4. Ubah qari saat audio diputar; cek mode ulangi dan ayat aktif.
5. Tutup-buka aplikasi; setelan jumlah dan mode harus tetap muncul.
6. Di Android Studio **Profiler → Memory**, bandingkan alokasi/memori
   ketika membuka 9+ surah dan membuka-tutup Tajwid Berwarna.
7. Cek layar kecil, dark mode, izin audio, serta AI offline.
8. Merge `main` hanya setelah tes CI lulus dan review emulator selesai.

## Tes otomatis
`flutter analyze`; `flutter test`. Fitur pengulangan memiliki tes
`test/audio_repeat_test.dart` dan `test/audio_repeat_ui_test.dart`.
Tes `catalog_test.dart` tetap memverifikasi 6.236 ayat Rasm Utsmani Hafs,
30 juz, qari, dan terjemahan.
