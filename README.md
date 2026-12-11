# Mushaf

Aplikasi Flutter/Dart untuk membaca Al-Qur'an, mengulang audio hafalan, mencatat progres, dan mengikuti jadwal salat Indonesia. Android dan Web tersedia. Versi **1.1.0+2**, application ID tetap `id.tahfidz.tahfidz_quran`.

## Fitur

- **114 surah / 6.236 ayat**, teks Arab berharakat, nama Arab/Latin, terjemahan Indonesia, pencarian nama/nomor, dan pembacaan **30 juz**.
- **Teks Arab utama seluruh 6.236 ayat menggunakan Rasm Utsmani Hafs dari Quran.ws** (edisi `uthmani-hafs`, bersumber dan diverifikasi seperti pada bagian Tajwid Berwarna). Terjemahan Indonesia dan URL audio berasal dari data EQuran.id API v2 (1 November 2026); keduanya tetap tersedia offline/online sesuai fungsi masing-masing. Dataset dan edisi Arab disertakan sebagai aset sehingga teks dapat dibaca offline. Untuk startup cepat, pembaca utama memakai berkas turunan Arab-only \`assets/uthmani/uthmani_hafs_text_0_4_2.json\` yang diverifikasi terhadap SHA-256 sumber yang sama; anotasi Tajwid lengkap dimuat hanya saat fitur dibuka. Batas juz berasal dari metadata AlQuran Cloud. Tidak ada ayat atau terjemahan buatan. Pembaruan dataset dilakukan melalui pembaruan aplikasi; versi ini belum menyinkronkan teks Quran otomatis dari server.
- **Tab Al-Qur'an:** pembaca bergaya mushaf dengan teks Arab mengalir dan penanda nomor ayat, beberapa ayat dalam satu lembar yang menyesuaikan ukuran layar serta ukuran tulisan, transisi geser antarlembar yang halus, indikator progres lembar, dan tombol **Ukuran teks Arab** langsung dari pembaca. Ayat panjang tetap utuh dan dapat digulir di dalam lembarnya. Ketuk ayat atau tombol **Detail ayat** untuk membuka terjemahan, bookmark, audio ayat, salin, dan status hafalan; audio surah dan pilihan qari tetap tersedia. Pembagian lembar adalah tata letak aplikasi berdasarkan panjang teks, **bukan** nomor halaman maupun susunan baris mushaf cetak standar; teks Arab setiap ayat memakai Utsmani Hafs tanpa modifikasi; terjemahan tetap dari EQuran.id. **Tab 30 Juz:** tetap **scroll vertikal berkesinambungan** per ayat dengan teks Arab terbuka tanpa kotak besar, penanda nomor ayat bernuansa emas, pemisah tipis, terjemahan langsung di bawah ayat, dan kontrol hafalan ringkas dalam menu; tersedia tombol pilih qari, putar satu juz, audio per ayat, bookmark, salin, dan penanda bacaan terakhir. Ayat dibangun seperlunya agar ringan. Pembaca hafalan juga tetap scroll vertikal dengan latihan rentang dan AI offline. **Lanjutkan Bacaan di Beranda** sekarang mengingat mode terakhir (mushaf Al-Qur'an atau 30 Juz) serta surah dan nomor ayatnya secara atomik; ketika masuk kembali ke Juz, aplikasi langsung menempatkan ayat itu pada posisi awal yang sesuai, termasuk ketika ayatnya berada pada surah kedua dalam juz tersebut. Backup lama yang hanya menyimpan surah/ayat tetap dapat dilanjutkan pada mode Al-Qur'an. Posisi baca, bookmark, ukuran Arab dan terjemahan tetap tersimpan secara lokal; tombol lanjut hafalan menyimpan posisi terpisah.
- **Enam qari**: Abdullah Al-Juhany, Abdul Muhsin Al-Qasim, Abdurrahman As-Sudais, Ibrahim Al-Dossari, Mishary Rashid Alafasy, Yasser Al-Dosari. Semua URL audio berasal dari respons EQuran.id. Tidak ada URL audio hasil tebakan.
- Audio streaming per ayat, play/pause/stop, sebelumnya/berikutnya, seluruh surah atau juz, pengulangan rentang **1/3/5/10 kali**, serta mini player.
- **Slide otomatis mengikuti qari:** pada pembaca mushaf Al-Qur'an, tombol **Putar seluruh surah** otomatis mengaktifkan tampilan **satu ayat per slide** selama antrean seluruh surah berlangsung. Ketika qari berpindah dari ayat 1 ke ayat 2, slide berpindah ke ayat 2 tanpa menekan panah. Perpindahan mengikuti indeks audio nyata, termasuk seek, pengulangan, serta pergantian qari, bukan perkiraan durasi. Saat audio dihentikan, tampilan kembali ke mushaf biasa yang dapat memuat beberapa ayat per lembar. Pemutaran ayat tunggal atau antrean parsial tidak mengaktifkan mode slide otomatis. Pilihan qari terakhir disimpan; mengganti qari saat audio aktif memulai ulang rentang dengan suara baru. **Audio murottal offline** bisa diunduh atas tindakan pengguna untuk surah dan qari tertentu; file lengkap diputar otomatis dari penyimpanan privat perangkat, sementara ayat yang belum diunduh tetap streaming. Background audio kini mendukung kontrol media di notifikasi dan layar terkunci Android selama murottal diputar.
- Mode hafalan: pilih surah, ayat awal/akhir, sembunyikan/tampilkan teks Arab, ulangi rentang, tandai **Sedang dihafal / Sudah hafal / Reset**. Target harian, progres per surah, persentase dan riwayat disimpan lokal.
- **Achievement & Badge Hafalan:** buka tab **Progres → Achievement & Badge Hafalan** untuk melihat **8 badge**: 1, 10, 50, 100 ayat berstatus Sudah hafal; 1 atau 3 surah dengan seluruh ayat berstatus Sudah hafal; serta riwayat aktivitas hafalan selama 3 atau 7 hari berturut-turut. Pencapaian ayat dan surah dihitung dari **status saat ini** sehingga badge dapat terkunci kembali bila hafalan di-reset. Pencapaian konsistensi mengikuti rangkaian hari aktif terpanjang yang tercatat (termasuk riwayat lama) dan tetap terbuka meski ada jeda; mengganti target harian saja **tidak dihitung** sebagai aktivitas. Badge hanya berdasarkan penandaan manual, **bukan penilaian bacaan atau tajwid**, tidak menambah data pengguna atau API baru.
- Pengingat murajaah dapat diaktifkan terpisah dari notifikasi salat. **Jam pengingat bisa dipilih sendiri** melalui Pengaturan → Pengingat ibadah → Jam pengingat murajaah; default **08.00 waktu lokal perangkat**. Saat jam diganti, notifikasi murajaah terjadwal akan diperbarui tanpa mengubah notifikasi salat. Jam pilihan ikut tersimpan dalam backup. Notifikasi hanya dijadwalkan jika ada ayat yang jatuh tempo; Android dapat menunda notifikasi demi penghematan baterai.
- Navigasi bawah: **Beranda, Al-Qur'an, 30 Juz, Hafalan, Progres**. Jadwal salat dan pengaturan dapat dibuka dari ikon bagian atas.
- Bahasa Indonesia (default) dan English melalui sistem `LocalizationsDelegate` resmi Flutter beserta `flutter_localizations`. Bahasa antarmuka berubah; terjemahan Quran tetap bahasa Indonesia dari sumbernya. Tema terang/gelap dan ukuran teks dapat diubah.
- Jadwal MyQuran API sesuai kota, tanggal, serta WIB/WITA/WIT, salat berikutnya, hitung mundur, checklist harian dan riwayat. Checklist hanya berubah melalui tindakan pengguna, menggunakan kunci tanggal setempat; hari baru tidak mewarisi centang kemarin.
- Pilihan kota manual tetap tersedia tanpa izin lokasi. GPS meminta izin saat tombol ditekan, menggunakan reverse geocoding sistem operasi, kemudian menampilkan pencarian kota untuk dikonfirmasi pengguna. Koordinat GPS tidak disimpan.
- Notifikasi salat dan pengingat 5/10/15 menit sebelumnya. Izin Android diminta saat diaktifkan. Jadwal valid dicache, dan mode cache ditandai jika server tidak dapat dihubungi.
- Identitas **Mushaf** (konsep B): inisial M krem di atas kitab emas berlatar emerald, ikon launcher Android termasuk adaptive icon, ikon header di dalam aplikasi, dan splash screen konsisten. Nama launcher **Mushaf**; application ID tetap sama untuk mempertahankan data pengguna lama.

## Unduhan audio offline (Android / perangkat dengan filesystem)

Buka **Pengaturan → Qari & audio → Kelola audio offline**, lalu pilih qari dan tekan ikon unduh pada surah yang diinginkan. Progres unduh dihitung per ayat. Bisa dibatalkan; ayat yang selesai tetap tersimpan dan proses berikutnya melanjutkan dari file yang belum ada. Ikon hapus menghapus hanya audio surah dan qari terkait setelah konfirmasi. Audio tidak otomatis diunduh atau dimasukkan ke APK; lokasi file adalah direktori privat aplikasi. Uninstall/menghapus data aplikasi menghilangkan cache ini.

Unduh saat terhubung Wi-Fi dan pastikan ruang perangkat mencukupi. Saat audio diputar, file lokal yang lengkap diprioritaskan; sisanya perlu Internet. Perubahan unduhan saat pemutaran sedang aktif berlaku setelah pemutaran dimulai ulang. Sumber tetap EQuran.id dan hak penggunaannya mengikuti ketentuan penyedia; implementasi ini tidak memberikan izin redistribusi audio. Web belum menyediakan penyimpanan audio offline.

## Batasan yang perlu diketahui

Hanya **6 dari 20 qari yang diminta** diaktifkan. Katalog tambahan MP3Quran diperiksa, tetapi akses API saja tidak membuktikan izin redistribusi atau ketersediaan audio per ayat yang cocok untuk fitur ini. Empat belas qari lainnya belum diintegrasikan; tidak ditampilkan sebagai pilihan aktif.

Notifikasi dijadwalkan untuk **7 hari ke depan** dan diperbarui saat aplikasi dibuka/dilanjutkan, atau kota/bahasa/pengaturan pengingat berubah. Buka aplikasi secara berkala agar jadwal terus terisi. Android dapat menunda alarm karena Doze, penghemat baterai, atau pembatasan vendor. Penjadwalan menggunakan `inexactAllowWhileIdle`, bukan janji alarm presisi. Receiver boot memulihkan notifikasi yang sudah dijadwalkan setelah reboot; force-stop dapat menghentikannya sampai aplikasi dibuka kembali. Notifikasi native ditargetkan untuk Android; Web tetap menyediakan bacaan, audio, pengaturan, dan pilihan kota manual.

Cache jadwal dipisahkan berdasarkan kota dan tanggal. Jadwal dari tanggal lain tidak digunakan sebagai pengganti. Jika jadwal besok gagal dimuat, jadwal hari ini tetap ditampilkan; setelah salat terakhir, hitung mundur berikutnya memerlukan jadwal besok.

Penyimpanan memakai SharedPreferences untuk data kecil pengguna. Tidak ada akun/sinkronisasi cloud. Uninstall atau menghapus data aplikasi dapat menghapus progres. Riwayat hafalan ditampilkan hingga 100 entri terbaru; seluruh entri tetap disimpan lokal.

## Sumber dan verifikasi

- Data Quran dan URL audio: https://equran.id/apidev dan https://equran.id/api/v2/surat
- Batas juz: https://api.alquran.cloud/v1/meta dan dokumentasi https://alquran.cloud/api
- Kota/jadwal: https://api.myquran.com/v2/sholat/kota/semua dan https://api.myquran.com
- Zona waktu: IANA `Asia/Jakarta`, `Asia/Makassar`, `Asia/Jayapura`; pengelompokan kota menurut provinsi dari ID MyQuran dan pembagian waktu Indonesia. Tidak memakai zona waktu mesin sebagai pengganti zona kota.

`assets/data/provenance.json` mencatat sumber, hash berkas, dan sampel audio yang benar-benar diverifikasi. Seluruh 114 surah, 6.236 ayat, enam pemetaan audio per ayat, serta batas 30 juz diperiksa otomatis. Sebanyak 18 sampel HTTP audio dari surah 1, 55, dan 114 diperiksa (enam qari per surah); ini bukan klaim bahwa seluruh 37.416 URL telah diunduh atau didengarkan. Audio tetap mengikuti hak penyedia masing-masing; tidak ada berkas audio yang disalin ke repository.

## Struktur

```text
lib/app/                   aplikasi, tema, dan dependensi sesi
lib/l10n/                  lokalisasi Indonesia/English
lib/features/home/         beranda dan navigasi bawah
lib/features/surah/        katalog, juz, pembaca
lib/features/tahfidz/      pemilihan surah hafalan
lib/features/progress/     progres dan riwayat
lib/features/prayer/       jadwal, countdown, checklist
lib/features/settings/     bahasa, tampilan, kota, GPS, notifikasi
lib/services/              repository Quran, player, storage, jadwal
lib/widgets/               komponen bersama dan mini player
assets/data/               data sumber asli dan provenance
assets/branding/           logo mushaf
android/                   konfigurasi platform, ikon, splash, izin
web/                       target browser
 test/                     pengujian data, UI, audio, jadwal, notifikasi
.github/workflows/blank.yml pipeline APK yang dipertahankan
```

## Rasm Utsmani Hafs pada pembaca utama & Tajwid Berwarna

Pada halaman **Al-Qur'an → pilih surah**, tekan ikon **palet / Tajwid Berwarna** di bilah atas. Halaman Tajwid Berwarna menampilkan **edisi teks Arab Utsmani Hafs yang sama dengan pembaca utama** dengan warna anotasi sumber, terjemahan Indonesia dari EQuran.id, tombol aktif/nonaktif warna, legenda, dan penjelasan kelompok hukum yang bisa diketuk. Pada halaman Hafalan untuk satu surah tombol yang sama juga tersedia. Semua pembaca (Al-Qur'an, 30 Juz, dan Hafalan), pencarian ayat, serta teks yang disalin menggunakan satu sumber Arab Utsmani Hafs. Tata letak per slide, terjemahan, audio qari, dan progres tetap dipertahankan. Mode Tajwid ini bersifat offline setelah aplikasi terpasang, tanpa API key atau paket Flutter tambahan.

**Sumber dan atribusi:** [quran-ws/quran-tajweed](https://github.com/quran-ws/quran-tajweed), repository commit `b8e45f4e0a10fc72ffb31568db0e0309d5195c05` (23 November 2026), edisi `editions/uthmani-hafs.json` dan anotasi `packages/annotations/uthmani-hafs.json` korpus `0.4.2`, **CC BY 4.0** ([lisensi](https://creativecommons.org/licenses/by/4.0/)). Hak cipta dan atribusi tetap pada kontributor sumber; materi teks/anotasi dihimpun dengan mencantumkan sumber. Detail teknis: [docs/TAJWID_DATA.md](docs/TAJWID_DATA.md).

**Batasan penting:** penanda warna adalah pengelompokan visual tujuh kategori (iqlab, ikhfa, idgham, ghunnah, qalqalah, mad, izhar) dari posisi aturan yang ada pada korpus; **bukan** anotasi lengkap semua hukum atau koreksi bacaan. Beberapa aturan dan kondisi waqaf belum tercakup atau masih memiliki catatan audit pada sumber. Guru/pengajar tetap diperlukan. Posisi warna hanya diaplikasikan pada string Arab edisi sumber Utsmani Hafs yang sama dengan pembaca utama; teks EQuran.id tidak dicampur karena urutan karakter/harakat dapat berbeda. Dataset edisi diperiksa SHA-256 saat dimuat, bukan sekadar dipercaya dari metadata. Jika sumber gagal diverifikasi, tampilkan pesan gagal alih-alih warna tebakan.

## Mode Dengar & Tirukan (latihan manual)

Masuk **Hafalan → pilih surah → Dengar & Tirukan**, dengan rentang ayat mengikuti pilihan di pembaca hafalan. Pilih qari, lalu tekan **Dengarkan qari** untuk satu ayat. Setelah audio berakhir, halaman otomatis menampilkan **Giliran kamu membaca**; tombol **Giliran saya** tersedia jika pengguna ingin langsung mengambil giliran atau audio gagal dimuat. Tekan **Mulai rekam**, baca ayat, lalu **Hentikan rekaman**. Pengguna bisa memutar rekaman sendiri atau merekam ulang, kemudian menekan **Ayat berikutnya** untuk mendengar qari pada ayat selanjutnya secara otomatis.

Rekaman WAV dibuat dalam direktori sementara perangkat dan dihapus saat pindah ayat, rekam ulang, aplikasi masuk latar belakang, atau keluar. Izin mikrofon baru diminta saat mulai rekaman. Contoh qari memakai audio streaming atau cache offline yang sudah tersedia; **tidak perlu model AI tambahan dan tidak ada API berbayar**. Fitur ini **bukan** penilaian tajwid maupun skor otomatis, tidak menyimpan rekaman/teks ke backup, dan tidak mengubah progres hafalan. Batas perekaman satu giliran adalah **30 detik**. Web tidak mendukung perekaman pada mode ini.

## Latihan AI offline (eksperimental)

Halaman Hafalan menyediakan **Latihan dengan AI Offline** untuk rentang ayat yang dipilih. Rekaman diproses oleh Whisper Tiny multilingual int8 melalui sherpa-onnx di perangkat Android, tanpa API AI atau backend. Rekaman dihapus setelah proses; ringkasan lokal hanya disimpan atas persetujuan pengguna.

**Kualitas tilawah belum tervalidasi.** Versi ini menampilkan transkrip nyata dengan status **Belum dapat dinilai**, bukan skor atau koreksi tajwid yang pasti. Lihat [panduan model, privasi, dan Android Studio Windows](docs/OFFLINE_RECITATION.md) serta [hasil validasi dan keterbatasan](OFFLINE_VALIDATION.md).

Sebelum build, siapkan aset model terverifikasi (Python 3.10+; sekitar 100 MB aset dibundel ke APK):

```sh
python tool/prepare_offline_model.py
```

GitHub Actions menjalankan persiapan ini secara otomatis. Bobot tidak disimpan dalam Git. Target harian, kalender, murajaah 1/3/7 hari, dan ujian manual tetap tersedia tanpa AI; detailnya ada di [P0_VALIDATION.md](P0_VALIDATION.md).

## Mengembangkan dan menguji

Di Codex Cloud gunakan checkout yang tersedia; tiap tugas sudah terisolasi, tidak perlu Git worktree baru. Flutter stable yang dipatok workflow: **3.47.9**, Dart **3.13.7**, Java **17** untuk Android. SDK pada sesi pengembangan tersedia di `/workspace/tools/flutter/bin`; lokasi ini tidak dijamin ada di mesin baru.

```sh
export PATH="/workspace/tools/flutter/bin:$PATH"
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter build web
# Jika tersedia Chrome atau perangkat Android:
flutter run -d chrome
flutter run
# Memerlukan Android SDK:
flutter build apk --release
```

`python3 tool/verify_data.py` memeriksa aset dan 18 sampel audio secara online, lalu memperbarui provenance. Periksa perubahan sebelum commit. Tes unit menggunakan mock jaringan/native agar tidak bergantung pada Internet; pemeriksaan HTTP nyata dilakukan secara terpisah.

## APK melalui GitHub Actions

Tidak perlu Android Studio di laptop untuk mengambil APK pengujian. Workflow **Build Mushaf APK** di `.github/workflows/blank.yml` tetap terpicu saat push `main`, pull request ke `main`, dan `workflow_dispatch` manual. Tahap 8 menambahkan **APK per arsitektur CPU Android** agar perangkat tidak perlu mengunduh library mesin lain. Tidak ada fitur atau model AI yang dihapus.

| Artifact GitHub Actions | File di dalam ZIP | Penggunaan |
|---|---|---|
| **Mushaf-APK-arm64** | `app-arm64-v8a-release.apk` | HP Android ARM 64-bit (umumnya perangkat modern) |
| **Mushaf-APK-arm32** | `app-armeabi-v7a-release.apk` | HP ARM 32-bit yang masih kompatibel |
| **Mushaf-APK-x86_64** | `app-x86_64-release.apk` | Emulator/perangkat Intel 64-bit |
| **Mushaf-APK-universal** | `app-release.apk` | APK lama yang mendukung beberapa arsitektur; lebih besar |

1. Buka **Actions → Build Mushaf APK → run terbaru yang hijau → Artifacts**.
2. Pilih **Mushaf-APK-arm64** untuk mayoritas HP Android. Di Android Studio, cek CPU perangkat melalui `adb shell getprop ro.product.cpu.abi` bila perlu.
3. Download artifact yang sesuai, ekstrak ZIP, dan gunakan APK tersebut untuk uji instalasi.
4. Lihat tabel **Mushaf APK size comparison** pada ringkasan GitHub Actions untuk membandingkan ukuran **sebenarnya**, bukan angka perkiraan.

Seluruh APK mengikutsertakan model Whisper Tiny offline yang diverifikasi checksum serta data Al-Qur'an; script `tool/check_apk_sizes.py` memastikan model lengkap, library CPU sesuai, dan setiap split APK benar-benar lebih kecil daripada APK universal. Besarnya aset model sekitar **103,6 MB sebelum dikompresi**, jadi APK tidak akan menjadi beberapa MB.

**Penting untuk data pengguna:** Semua APK dari GitHub Actions masih ditandatangani dengan **debug key sementara**, sehingga bisa gagal meng-upgrade instalasi lokal yang ditandatangani dengan key berbeda. Jangan menghapus aplikasi berisi progres hanya demi mencoba APK; lakukan backup terlebih dahulu. APK yang di-split juga memiliki penyesuaian `versionCode` sesuai ABI; pindah ke universal build dengan kode versi lebih rendah tidak menjamin upgrade. Untuk penggunaan Android Studio, tetap gunakan `flutter run` seperti biasa; optimasi ini khusus distribusi APK release.

Artifact disimpan **14 hari**. Nama package aplikasi (`id.tahfidz.tahfidz_quran`) dan struktur data pengguna tidak berubah. Rilis resmi Play Store nantinya sebaiknya memakai AAB dan signing produksi yang stabil; **belum termasuk tahap ini**. Baca `docs/M8_APK_OPTIMIZATION.md` untuk langkah QA dan pengukuran.
