# M8 — Optimasi ukuran APK Mushaf (tanpa kehilangan fitur)

## Masalah yang terukur
Build release universal pada GitHub Actions `main`, run [47584595180](https://github.com/twentzyzz/Tahfidz-qur-an/actions/runs/47584595180), menghasilkan APK **205,6 MB**. Aset pengenal suara Whisper Tiny int8 yang diverifikasi berukuran **103.609.903 byte** sebelum kompresi; ini komponen penting untuk fitur AI offline, jadi **tidak dihapus**.

Universal APK menyertakan Flutter native runtime dan native plugin untuk sejumlah arsitektur. HP Android hanya membutuhkan satu arsitektur. Panduan Flutter resmi menyarankan `flutter build apk --split-per-abi` untuk distribusi APK dan AAB untuk Google Play.

## Perubahan di branch M8
- Build universal APK release (debug signing) **tetap dibuat** untuk kompatibilitas/baseline.
- Build `flutter build apk --release --split-per-abi` untuk `armeabi-v7a`, `arm64-v8a`, dan `x86_64`.
- Upload **empat artifact terpisah** dengan nama jelas, agar pengguna HP Android tidak mengunduh seluruh arsitektur.
- `tool/check_apk_sizes.py` memeriksa isi setiap APK:
  - tiga berkas model Whisper Tiny tersedia lengkap dan ukuran aslinya sesuai aset yang diverifikasi,
  - `libflutter.so` dan `libapp.so` tersedia untuk ABI yang tepat,
  - APK split tidak ikut membawa Flutter runtime untuk ABI lain,
  - setiap APK split benar-benar lebih kecil daripada APK universal.
- Tabel ukuran nyata, penghematan byte dan persentase muncul pada GitHub Actions **Job Summary**.
- Tes Python fixture menjalankan skenario valid, model hilang, ABI tidak terpisah, ukuran model salah, dan APK hilang.

## Mengambil APK
1. GitHub → Actions → **Build Mushaf APK** → run terbaru yang hijau → Artifacts.
2. Gunakan **Mushaf-APK-arm64** untuk HP ARM64, **Mushaf-APK-arm32** untuk ARM 32-bit, atau **Mushaf-APK-x86_64** untuk emulator Intel 64-bit. Gunakan **Mushaf-APK-universal** bila perlu kompatibilitas.
3. Alternatif di komputer sendiri: `flutter build apk --release --split-per-abi` setelah `flutter pub get` dan `python tool/prepare_offline_model.py` (membutuhkan koneksi saat menyiapkan model pertama kali).
4. Cek arsitektur dari perangkat terhubung: `adb shell getprop ro.product.cpu.abi`.

## QA aplikasi — dilakukan di Android Studio/perangkat
- `flutter analyze`, `flutter test` dan `python -m unittest discover -s tool -p test_apk_sizes.py`.
- Install APK yang cocok dengan ABI pada perangkat uji **tanpa menghapus aplikasi/data pengguna penting**. Debug key dari CI bisa berbeda dari key instalasi sebelumnya.
- Buka Al-Qur'an 114 surah, pilih surah, dengarkan murottal dan cek pemutaran background/audio offline.
- Jalankan **Latihan dengan AI Offline** setelah memberikan izin mikrofon. Pastikan model benar-benar diload dan transkrip dapat diproses; tes otomatis hanya memvalidasi keberadaan file, bukan hasil inferensi di HP fisik.
- Cek progres, bookmark, pengingat, dan pemulihan backup.
- Bandingkan angka rilis universal dengan split **dari run yang sama**; angka kompresi ZIP artifact GitHub bukan ukuran file APK.

## Batasan dan rilis
- Ini **optimasi paket download**, bukan percepatan inferensi Whisper atau pengurangan ukuran data model yang sudah diverifikasi.
- Jangan mengurangi resolusi/isi Mushaf Al-Qur'an, model AI, atau dukungan arsitektur agar angka ukuran terlihat kecil.
- Model AI masih eksperimental, tidak dinyatakan dapat menilai tajwid/makhraj secara pasti.
- `applicationId` dan penyimpanan lokal tetap, tanpa perubahan database/migrasi.
- Split APK dapat menggunakan versionCode berbeda per arsitektur (offset yang disediakan Flutter), sehingga jangan beralih antarvariant tanpa mengecek versi & signing.
- APK release dari CI masih memakai **debug signing**. Untuk Play Store butuh **AAB**, signing release stabil, kebijakan privasi, dan QA produksi pada tahap berikutnya.

Referensi: [Flutter — Build and release Android app](https://docs.flutter.dev/deployment/android) dan [Flutter — Measuring app size](https://docs.flutter.dev/perf/app-size).
