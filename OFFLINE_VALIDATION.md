# Bukti validasi AI offline

## M4 — cakupan pengujian

M4 berbasis `main` `f6c37c3`. Validasi historis di bawah berasal dari versi sebelumnya. M4 menambah pengujian unit dan widget untuk WAV tidak valid, hening, saturasi, keluaran kosong/non-Arab, kegagalan penghapusan, kegagalan menghentikan pemutar, dan penghapusan rekaman saat aplikasi masuk latar.

Whisper Tiny dan parameter pengenalannya tetap sama. Filter WAV dan aksara menangani input atau keluaran yang jelas tidak dapat digunakan. Akurasi lintas penutur dan perangkat, tajwid, serta makhraj masih memerlukan pengujian dengan anotasi guru.

### Benchmark Windows x64, 1 Desember 2026

| Masukan | `main` WER / CER | M4 WER / CER | Hasil M4 |
| --- | --- | --- | --- |
| Tilawah Al-Baqarah 2:156, satu penutur | 90,0% / 33,3% | 90,0% / 33,3% | Belum dapat dinilai |
| Hening satu detik | — | — | `silence` |
| Berkas hilang | — | — | `invalidAudio` |

Sampel tilawah adalah rekaman Aaqib Azeez (Atcovi), [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/), dari [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Al-Baqarah_verse_156.mp3). SHA-256 MP3 `72d26803da40af47bf6b9d8eed5a90fa044e56167097ddd30ca0796d5622ce9e`. Referensi mengikuti [takarir Arab](https://commons.wikimedia.org/wiki/TimedText:Al-Baqarah_verse_156.mp3.ar.srt). Konversi lokal: `ffmpeg -i input.mp3 -ac 1 -ar 16000 -c:a pcm_s16le output.wav`. Audio dan transkrip tidak dimasukkan ke Git. Kontrol sintetis dipisahkan dari angka tilawah pada tabel.

Kedua versi memakai model dan rekaman yang sama, evaluator dikompilasi dengan Dart 3.14.0, dan DLL sherpa/ONNX 1.28.2 dari paket `sherpa_onnx_windows` 2.0.1 diletakkan di samping executable evaluator. Ini juga menghindari konflik dengan ONNX 1.17.1 di System32 pada mesin uji. Gunakan `dart compile exe tool/evaluate_offline_recognizer.dart -o <folder-uji>/evaluate.exe`, salin seluruh DLL x64 paket tersebut ke folder uji, lalu jalankan executable dengan direktori model dan manifest JSONL sebagai argumen.

Satu proses M4 membutuhkan 6,67 detik untuk sampel tilawah, termasuk pemuatan model. Pengukuran ini tidak mendukung klaim perubahan performa atau akurasi umum dan tidak mengukur mikrofon atau perangkat Android. Evaluator mengembalikan false-positive rate `null`.

### Uji dan sinkronisasi Android Studio

Untuk meninjau draf di Windows, buat checkout terpisah agar perubahan Android Studio yang masih lokal tetap tersedia:

```powershell
git clone --branch feature/m4-offline-recitation-reliability https://github.com/twentzyzz/Tahfidz-qur-an.git Tahfidz-qur-an-m4
cd Tahfidz-qur-an-m4
flutter --version
flutter doctor -v
python tool/prepare_offline_model.py
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter build apk --debug
flutter build apk --release
flutter devices
flutter run -d <device-id>
```

Gunakan Flutter 3.47.9 agar cocok dengan lockfile dan konfigurasi AGP di CI. Flutter 3.50.0 meminta resolusi dependensi berbeda dan AGP minimal 9.1.1. Setelah membuka checkout di Android Studio, ikuti langkah uji mode pesawat dalam [panduan offline](docs/OFFLINE_RECITATION.md), termasuk masuk latar setelah menekan Hentikan rekaman dan memeriksa bahwa layar kembali ke Mulai rekam tanpa berkas WAV sisa. Untuk integrasi atau pemasangan APK, gunakan AVD khusus uji agar data instalasi yang sudah ada tidak tersentuh.

## Validasi historis sebelum M4

Fitur utama sudah digabung melalui PR #5 pada main `5d96a3e`. Perbaikan dan validasi lanjutan berada di branch `fix/offline-recitation-android-validation`, berbasis main tersebut. Tanggal laporan: 14 November 2026 (Asia/Bangkok).

## Sudah terbukti

- Flutter 3.47.9 / Dart 3.13.7; `flutter analyze --no-pub` bersih.
- `flutter build apk --debug`: **lulus**, termasuk build ulang setelah perbaikan header. APK dengan aset model bundel berukuran sekitar 302 MiB. JDK 17, SDK 34/35/36, build-tools 35/36, NDK 28.2.13676358, dan CMake 3.22.1 terpasang. Konfigurasi Gradle proyek tidak diubah.
- `flutter build apk --release`: **lulus**, ukuran yang dilaporkan Flutter 201,4 MB. Masih menggunakan debug signing bawaan proyek untuk pengujian, bukan signing distribusi.
- APK release terakhir lolos `apksigner verify`. Application ID tetap `id.tahfidz.tahfidz_quran`, min SDK 24, target/compile SDK 36, dan ABI `arm64-v8a`, `armeabi-v7a`, serta `x86_64` tersedia. Build diuji di Linux cloud; panduan Android Studio Windows tersedia, tetapi host Windows tidak diuji langsung.
- APK release terakhir juga berhasil dipasang dan dibuka melalui `am start -W` dengan status `ok`. Pada emulator software sempat muncul dialog launcher sistem **Quickstep isn't responding** di atas beranda; ini dicatat sebagai keterbatasan lingkungan emulator, bukan bukti stabilitas/performa HP.
- **41 tes unit/widget lulus**, mencakup regresi fitur lama, P0, normalisasi, alignment, quality gate, izin ditolak, pembersihan audio, pembatalan inferensi/izin yang masih menunggu, checksum model, pembatasan ukuran input, serta penyimpanan ringkasan tanpa transkrip/audio. Tes perangkat memakai fake adapter dan tidak dianggap sebagai pengujian mikrofon Android.
- `flutter build web --no-pub --no-web-resources-cdn`: lulus untuk menjaga target Web lama; ini tidak memvalidasi plugin ASR Android.
- Arsip dan tiga berkas model resmi diverifikasi checksum. Persiapan model diulang dan mengenali aset yang sudah valid tanpa mengunduh lagi.
- Inferensi native Linux memakai worker yang sama dengan implementasi Android berhasil menghasilkan keluaran model nyata. Sampel Inggris bawaan arsip sherpa dipakai sebagai negative control dengan bahasa `ar`; keluarannya keliru, sehingga tidak menjadi bukti akurasi Quran. Tidak mendistribusikan ulang sampel tersebut.
- Pada smoke test native: sekitar 1,6–2,2 detik untuk satu sampel, maximum child RSS 465.684 KiB. Angka ini tidak memprediksi performa HP.
- Trace syscall `connect/sendto` pada smoke test tidak berisi koneksi IP. Audio hening dan saturasi sintetis menghasilkan alasan `silence` dan `clipped`.
- **Tes integrasi native Android lulus** pada emulator API 35 x86_64, software emulation tanpa KVM, RAM AVD 2 GB. Mode pesawat aktif, Wi-Fi mati, dan `dumpsys connectivity` menunjukkan `Active default network: none`. Model nyata memproses sinyal sintetis, berkas sementara dihapus, layar AI dibuka dari Hafalan/Al-Fatihah, dan navigasi kembali berhasil tanpa exception.
- Pada percobaan emulator tersebut, verifikasi model sekitar 19,8 detik dan decode sintetis sekitar 195,5 detik; total tes sekitar 5 menit 29 detik. Ini bukti fungsi, bukan klaim performa HP atau akurasi tilawah.
- **Tes perekam Android lulus** dalam mode pesawat: plugin Android merekam WAV, menghentikan dan memutar rekaman, memprosesnya lokal, lalu menghapus berkas. Total tes sekitar 1 menit 2 detik. Izin diberikan lewat ADB sebelum tes dan diperiksa tanpa membuka dialog. Emulator dijalankan tanpa audio host; hasil ini membuktikan jalur plugin, bukan kualitas mikrofon fisik atau pengenalan bacaan manusia.
- Percobaan Android pertama menemukan kegagalan decode logo dan overflow header beranda. Logo tetap dipertahankan, ukuran decode dibatasi sesuai layar, dan ikon cadangan ditampilkan bila decoder gagal. Setelah perbaikan, 41 tes unit/widget dan pengulangan integrasi native lulus.
- Model produksi tidak mengaktifkan `qualityValidated`. Tidak ada hasil AI palsu, skor acak, atau penanda kata pasti salah. Status hasil tetap **Belum dapat dinilai** hingga ada kalibrasi dan dataset Quran yang memadai.

## Batas validasi dan tindak lanjut

- Tidak ada HP fisik terhubung. Mikrofon fisik, performa HP, noise dunia nyata, dan pengujian tekanan memori belum dilakukan. Mode pesawat sudah diuji pada emulator.
- Dataset Quran berizin dan anotasi pengajar belum tersedia. WER/CER, false-positive rate, dan ambang confidence untuk Quran belum diukur. Evaluator lokal tersedia; nilai yang tidak memiliki denominator atau verdict valid ditampilkan `null`, bukan 0%.
- Perubahan lanjutan sudah di-push ke `fix/offline-recitation-android-validation`. PR lanjutan belum dibuat; PR #5 untuk fitur utama sudah digabung.
- Percobaan `gh pr create --draft` untuk branch lanjutan gagal dengan `Post "https://api.github.com/graphql": Forbidden`. Penambahan `api.github.com` tersimpan dalam draf pengaturan, tetapi belum ada pada kebijakan jaringan aktif. Isi PR sudah disiapkan; PR lanjutan belum tercipta.

## Melanjutkan validasi

1. Pastikan toolchain pada `docs/OFFLINE_RECITATION.md`, termasuk **CMake 3.22.1**, tersedia di SDK Manager Android Studio.
2. Jalankan `python tool/prepare_offline_model.py`, `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test`, `flutter build apk --debug`, dan `flutter build apk --release`.
3. Jalankan tes native dan mikrofon di emulator dalam mode pesawat menggunakan perintah pada `docs/OFFLINE_RECITATION.md`. Uji navigasi normal dengan `flutter run` secara terpisah.
4. Uji di HP fisik dan mode pesawat mengikuti `docs/OFFLINE_RECITATION.md`. Lakukan evaluasi dataset sebelum mengubah quality gate.

Gunakan perintah build standar saat berpindah debug/release: `--no-pub` dapat meninggalkan registrasi plugin tes yang tidak disertakan dalam release. Gunakan `--no-uninstall` pada tes integrasi agar paket masih tersedia saat izin mikrofon diberikan. Percobaan awal tanpa langkah tersebut mengalami timeout karena dialog izin; setelah penyiapan diperbaiki, tes perekam lulus. Tidak ada edit manual pada registrant atau perubahan Gradle aplikasi.

Hambatan unduhan CMake sudah teratasi. Cache Gradle khusus cloud memakai `systemProp.org.gradle.internal.http.idleConnectionTimeout=1` untuk menghindari kegagalan penggunaan ulang koneksi proxy. TLS/sertifikat/checksum tetap aktif; pengaturan ini tidak masuk konfigurasi Gradle proyek.

Konfigurasi cache khusus mesin cloud memakai `PUB_CACHE`, `XDG_CONFIG_HOME`, dan `ANALYZER_STATE_LOCATION_OVERRIDE` di `/workspace/tools`; Java menggunakan truststore CA sistem. Tidak diperlukan perubahan tersebut pada Windows dengan home directory yang dapat ditulis dan sertifikat jaringan normal. Skrip setup lingkungan lama tidak diubah/dipublikasikan ulang.
