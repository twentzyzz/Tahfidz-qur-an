# M11 — Pengecekan versi dan rilis APK resmi Mushaf

## Fitur dalam aplikasi

**Pengaturan → Tentang aplikasi → Cek pembaruan aplikasi.**
Mushaf membaca versi Android yang *benar-benar terpasang* dari PackageManager
melalui platform channel, lalu memeriksa GitHub Releases resmi:

- API baca saja: `https://api.github.com/repos/twentzyzz/Tahfidz-qur-an/releases/latest`.
- Tanpa perlu login, tanpa akun pengguna, tanpa server berbayar.
- Jika belum ada rilis APK, tampilkan **Belum ada rilis resmi dengan APK**.
- Jika tersedia rilis yang lebih baru dengan APK, tampilkan versi baru dan
  tombol menuju GitHub Releases resmi, hanya atas tindakan pengguna.
- Jika rilis sama/lama atau terjadi gangguan jaringan, tampilkan status yang
  sesuai. Rilis `draft`, `prerelease`, sumber saja, atau versi rusak
  tidak dianggap sebagai pembaruan Android.
- APK **tidak pernah diunduh atau dipasang otomatis** oleh Mushaf.
- Tombol pembaruan konten Doa Harian (M9) tetap terpisah dari versi APK (M11).
- Pengaturan menampilkan versi APK yang terpasang, tidak lagi label statis.

## Status publikasi saat M11 dibuat

Pada saat implementasi M11, repository **belum memiliki GitHub Release resmi**.
File APK dalam **GitHub Actions → Artifacts** adalah hasil pengujian
dengan **debug signing**, BUKAN APK yang siap dipublikasikan secara permanen.

Pembaruan Android hanya dapat dipasang di atas instalasi lama bila:
1. `applicationId` sama: `id.tahfidz.tahfidz_quran`.
2. Sertifikat penandatanganan APK sama dengan instalasi sebelumnya.
3. `versionCode` APK baru lebih tinggi dari yang terpasang.
4. Arsitektur paket kompatibel. APK split-per-ABI bisa memiliki
   `versionCode` berbeda dari APK universal; gunakan jenis yang konsisten.

Untuk membandingkan tag rilis, Mushaf memakai nomor build dasar dari
`flutter.versionCode` sebelum penambahan kode arsitektur. Misalnya,
`v1.2.0+4` terdeteksi lebih baru dari `1.2.0+3` pada APK universal maupun
APK per arsitektur. Nomor yang tampil di Pengaturan tetap `versionCode`
Android dari APK terpasang.

**Penting:** Instalasi Mushaf dari APK GitHub Actions terdahulu yang memakai
debug key mungkin **tidak bisa** diperbarui langsung dengan APK publik
yang ditandatangani kunci produksi baru. Sebelum beralih, buat
**Backup & pulihkan hafalan → Simpan cadangan** dan pastikan file
cadangan berhasil disimpan. Bila Android menolak pemasangan dengan
kesalahan tanda tangan, jangan hapus aplikasi tanpa mencadangkan data.
Peralihan dari debug ke produksi bisa memerlukan uninstall dan
instalasi ulang, lalu restore cadangan.

## Menyiapkan tanda tangan produksi permanen (sekali saja)

**Jangan pernah memberikan kunci atau kata sandi kepada ChatGPT, commit
ke GitHub, melampirkan ke PR, atau mengunggahnya ke tempat publik.**
Simpan salinan kunci terenkripsi dengan cadangan yang aman. Jika hilang,
versi berikutnya tidak bisa memperbarui APK yang sudah terpasang
menggunakan kunci lama.

1. Dengan JDK 17+ terinstal, buat keystore pribadi di luar folder repo.
   Contoh pada PowerShell di direktori pribadi yang aman:
   `keytool -genkeypair -v -keystore mushaf-release.jks -storetype PKCS12 -keyalg RSA -keysize 3072 -validity 10000 -alias mushaf`.
   Jawab pertanyaan dan tentukan kata sandi di prompt perangkat (bukan chat).
2. Login ke GitHub dan buka
   `twentzyzz/Tahfidz-qur-an → Settings → Secrets and variables → Actions`.
   Tambahkan **empat repository secrets**:
   - `MUSHAF_RELEASE_KEYSTORE_BASE64`: isi berkas keystore dalam Base64.
     Konversi di PowerShell dengan
     `[Convert]::ToBase64String([IO.File]::ReadAllBytes("mushaf-release.jks")) | Set-Clipboard`
     lalu tempel langsung ke field GitHub Secret.
   - `MUSHAF_RELEASE_STORE_PASSWORD`: kata sandi penyimpanan kunci.
   - `MUSHAF_RELEASE_KEY_ALIAS`: alias yang dipilih (contoh `mushaf`).
   - `MUSHAF_RELEASE_KEY_PASSWORD`: kata sandi kunci.
3. Simpan kunci privat di lokasi aman yang terpisah dari GitHub. Jangan
   masukkan `.jks`, `.keystore`, atau `key.properties` ke repository.
4. Pastikan perubahan versi dan fitur telah diuji. Untuk rilis baru,
   naikkan nomor `version:` pada `pubspec.yaml`, contoh dari
   `1.1.0+2` menjadi `1.2.0+3`. Selalu naikkan nomor build untuk
   satu jalur APK yang sama.
5. Setelah perubahan rilis di-merge dan CI berhasil di `main`,
   buka **Actions → Publish signed Mushaf release → Run workflow**.
   Pilih branch `main`. Isi `tag` persis `v1.2.0+3` (sesuai
   `pubspec.yaml`) dan `confirmation` persis `RELEASE`.
6. Workflow akan menolak jalan bila kunci kosong, tag tidak cocok, atau
   pemeriksaan gagal. Workflow menguji aplikasi dan mem-build APK dengan
   kunci produksi, memverifikasi tanda tangan, membuat SHA256SUMS.txt,
   kemudian menerbitkan aset APK ke **GitHub Releases**.
7. Setelah terbit, pengguna aplikasi yang telah memiliki M11 dapat
   memilih **Cek pembaruan** dan membuka GitHub Releases bila ada versi
   baru. Instalasi APK tetap dilakukan oleh pengguna melalui Android.

**Tidak ada rilis otomatis hanya karena push atau PR.** Publikasi memerlukan
konfirmasi manual pemilik lewat workflow. Agar APK pengguna dapat
memperbarui pemasangan sebelumnya, gunakan **keystore yang sama** pada
setiap rilis mendatang.

## Penjelasan untuk proposal Bahasa Indonesia / AIKA
M11 mengurangi kebutuhan membuka Android Studio setiap kali menerbitkan
versi baru yang sudah diuji: proses build dan distribusi APK dapat
dijalankan dari GitHub setelah penandatanganan dikonfigurasi.
**M11 tidak menciptakan fitur baru atau memperbaiki bug secara otomatis**.
Perubahan kode tetap memerlukan pengembangan, pengujian dan persetujuan.
Konten tambahan Doa Harian dapat diperbarui lewat M9/M10 tanpa APK baru.

## Pengujian
- `flutter analyze`, `flutter test`, dan build debug/release artefak
  pengujian di PR.
- Unit test memeriksa versi, metadata rilis, penanganan tanpa rilis,
  sumber saja, dan gangguan jaringan.
- Widget test memastikan status informasi terlihat tanpa memasang APK.
- Uji manual di perangkat Android: cek versi terpasang, ketiadaan
  rilis awal, rilis APK baru, dan pemulihan data.
- Workflow `publish-release.yml` **belum bisa diuji sampai tahap
  publikasi sesungguhnya** tanpa keystore & secrets produksi.
