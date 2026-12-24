# M10 — Panel Admin Mushaf dari browser

## Tujuan
Panel ini membantu pengelola Mushaf menambah, menyunting, meninjau, mencari,
dan menghapus **doa tambahan** tanpa Android Studio. Tidak memerlukan akun
server baru, basis data berbayar, atau kunci API yang dimasukkan ke halaman.

Berkas aplikasi admin:
- `admin/index.html` — tampilan panel untuk Chrome/Edge/Firefox.
- `admin/editor.js` — impor dari GitHub atau JSON, penyuntingan dan ekspor.
- `admin/validation.js` — aturan validasi agar JSON sesuai pembaca M9.
- `admin/validation.test.cjs` — pengujian Node.js dalam CI.

**Cara membuka panel:**
1. Masuk ke <https://github.com/twentzyzz/Tahfidz-qur-an>.
2. Pilih **Code → Download ZIP**, kemudian ekstrak. Ini hanya dilakukan
   ketika ingin memakai versi terbaru panel; tidak perlu membuka IDE.
3. Buka `admin/index.html` dengan browser. Ketiga berkas panel harus tetap
   di folder `admin` yang sama.
4. Tekan **Muat konten dari GitHub**. Jika koneksi gagal atau browser membatasi
   permintaan, tekan **Buka berkas JSON** dan pilih
   `content/daily_duas.json` dari folder hasil ekstraksi.

## Menambah doa
1. Pilih **+ Tambah doa**.
2. Isi ID unik (misalnya `doa-kebaikan`), kategori, nama Indonesia/Inggris,
   lafaz Arab, bacaan Latin, arti Indonesia/Inggris, nama rujukan, dan tautannya.
3. Tekan **Simpan doa ke draf**. Data tidak langsung tampil pada ponsel.
4. Lihat **Pratinjau doa**, periksa kembali teks dan sumber. Penyalinan dan
   pengunduhan baru bisa dipakai setelah kotak pernyataan pemeriksaan dicentang.
5. Klik **Salin JSON** atau **Unduh daily_duas.json**.

## Menerbitkan konten ke pengguna, dari browser saja
1. Klik **Buka penyunting GitHub** dari panel setelah menyalin JSON.
2. Login dengan akun GitHub yang punya hak mengajukan perubahan.
3. Ganti isi `content/daily_duas.json` dengan JSON dari panel.
4. Saat menyimpan, **buat branch baru lalu Pull Request**, jangan commit langsung
   ke `main`. Bila opsi tidak tersedia, buat branch dahulu lewat menu branch
   GitHub, lalu buka penyunting pada branch itu.
5. CI menjalankan validasi format konten dan tes aplikasi. Manusia harus tetap
   memeriksa ketepatan Arab, arti dan rujukannya sebelum menyetujui PR.
6. Setelah PR di-merge ke `main`, pengguna **APK M9 atau lebih baru** bisa
   mendapat konten terbaru lewat **Beranda → Doa Harian → ikon Perbarui**.

## Keamanan dan keterbatasan
- Panel ini **bukan login admin khusus** dan **tidak memiliki akses langsung**
  menulis ke GitHub. Kontrol publikasi menggunakan hak akses GitHub dan
  persetujuan PR. Tidak perlu memberikan token/kata sandi GitHub ke panel.
- Ekspor memerlukan kotak konfirmasi peninjauan; centang itu adalah
  pernyataan pengelola, **bukan pemeriksaan keabsahan hadis/ayat secara otomatis**.
- Setelah draf diubah, kotak pemeriksaan otomatis dihapus.
- Pratinjau menampilkan konten sebagai teks, bukan HTML yang dieksekusi.
- Hanya `quran.com` dan `sunnah.com` dalam HTTPS diterima sebagai tautan
  rujukan. Sumber harus diperiksa secara manual.
- Hanya **doa tambahan** yang bisa berubah. Sebanyak 12 doa bawaan dan teks
  Al-Qur'an aplikasi tidak bisa ditimpa lewat mekanisme ini.
- ID yang sudah diterbitkan tidak disarankan diganti karena favorit pengguna
  menggunakan ID tersebut. Panel mengunci ID saat menyunting entri yang ada.
- Draf disimpan di penyimpanan lokal browser jika tersedia; salin atau ekspor
  agar pekerjaan tidak hilang. Jangan mengandalkan mode privat/incognito.
- **Belum ada situs hosting Panel Admin resmi**, halaman dibuka dari
  berkas HTML yang diekstrak. Hosting dapat ditambahkan setelah diatur oleh
  pemilik repositori; kode panel tidak perlu diubah.
- **M11** (sistem versi, kunci tanda tangan permanen, dan pembaruan APK) masih
  merupakan tahap selanjutnya. Panel ini tidak otomatis memperbarui kode Flutter.

## Pengujian
- `node --test admin/validation.test.cjs`
- `flutter analyze`
- `flutter test`
- Build APK otomatis pada GitHub Actions.
- Uji manual layar lebar/kecil, impor JSON, tambah/sunting/hapus, ekspor,
  sumber tidak valid, duplikasi ID dan pemulihan draf.
