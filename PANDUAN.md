# Sekolah Digital Kirana: Panduan

Isi folder: `index.html` (aplikasi), `config.js` (sambungan database), `schema.sql` (database + RLS + Storage, untuk pemasangan baru), `pembaruan2.sql` dan `pembaruan3.sql` (khusus jika schema.sql lama sudah pernah dijalankan), `jadwal_cadangan.sql`, `akun.sql` (pembuat akun guru/siswa), `manifest.json`, `sw.js`, ikon.

## 1. Menjalankan
**Mode demo:** biarkan `config.js` kosong. Akun: admin/admin123, guru1/guru123, siswa1/siswa123. Data hanya tersimpan di HP itu.
Pemasangan PWA, kamera, dan cetak butuh alamat **https**. Gunakan GitHub Pages (Settings > Pages > Deploy from a branch > main > / (root)) atau Netlify.

## 2. Memasang di Android
Buka alamat aplikasi di Chrome, menu titik tiga, **Instal aplikasi**. Izinkan kamera saat memakai Absen atau Scanner.

## 3. Menghubungkan database (Supabase)
1. Buat project di supabase.com.
2. **SQL Editor**: tempel seluruh `schema.sql`, Run. (Sudah pernah menjalankan versi lama? Jalankan `pembaruan.sql` saja.)
3. **Project Settings > API**: salin Project URL dan kunci *anon public* ke `config.js`. Jangan pakai `service_role`.
4. **Authentication > Providers > Email**: matikan "Confirm email".
5. Cara termudah: buka aplikasi, di halaman login ketuk **⚙️ Pengaturan sinkron**, tempel Project URL dan kunci anon, lalu **Simpan dan hubungkan**. (Alternatif: isi `config.js` lalu unggah ulang.) Pengaturan ini tersimpan per HP, jadi lakukan di setiap HP, atau isi `config.js` supaya berlaku untuk semua.

## 4. Akun admin pertama
1. **Authentication > Users > Add user**: email `admin@kirana.id`, password kuat, centang Auto Confirm.
2. SQL Editor: `insert into profiles select id,'admin','admin','Administrator' from auth.users where email='admin@kirana.id';`
3. Login dengan username `admin`.

## 5. Akun guru dan siswa dari dalam aplikasi
Jalankan sekali `akun.sql` di SQL Editor (tempel seluruh isinya, Run). Setelah itu admin cukup membuka **Data Guru / Data Siswa > Tambah**, mengisi nama, **username**, dan **password**. Akun login dibuat otomatis. Mengubah nama atau mengisi password baru juga memperbarui akun, dan menghapus data menghapus akunnya.
Jika akun gagal dibuat dengan pesan error, buat manual: Authentication > Users > Add user (email `username@kirana.id`, Auto Confirm), lalu jalankan `select kirana_link('username','guru','Nama Persis');`.
Catatan: jika nama siswa diubah, data lama (SPP, nilai) yang tersimpan dengan nama lama tidak ikut berubah.

## 6. Pengaturan sekolah, jenjang, dan kelas
Login admin, menu **Pengaturan**:
- **Jenjang sekolah:** SD (kelas 1 sampai 6), SLTP (kelas 7 sampai 9), atau SMA/SMK (kelas 10 sampai 12).
- **Rombel per tingkat:** dari "A saja" sampai "A sampai E". Contoh SD dengan A sampai E menghasilkan 1 A, 1 B, ... 6 E (30 kelas).
- **Kelas tambahan atau jurusan:** ketik dipisah koma, misalnya `10 TKJ 1, 11 IPA 2`.
Daftar kelas ini dipakai di Data Siswa, Pelanggaran, Absen Siswa, Akademik, dan Jadwal. Di bagian yang sama ada nama sekolah, logo, alamat, kepala sekolah, tahun ajaran, semester, jam masuk dan pulang, WhatsApp, dan komentar blog.

## 7. Fitur baru
- **Cetak:** tombol Cetak ada di detail data (slip gaji, bukti SPP, dll), Log Absen, Rekap, dan **Rapor** (Akademik > Nilai Siswa > Rapor). Di layar cetak HP pilih Simpan sebagai PDF.
- **Kartu QR:** menu Kartu QR (admin dan guru) menampilkan QR berisi username. Cetak, bagikan, lalu pindai dengan menu Scanner. Butuh internet saat pertama membuka menu ini.
- **Foto:** di mode Supabase foto diunggah ke Storage. Tautannya acak tapi bisa dibuka siapa pun yang tahu tautannya, jadi jangan unggah dokumen yang sangat rahasia.
- **Agenda:** tombol Kalender, serta banner pengingat agenda hari ini dan besok di menu utama.
- **Komentar blog:** aktifkan di Pengaturan.

## Batasan
- Pemindaian QR hanya di browser yang mendukung BarcodeDetector (Chrome Android terbaru). Ada input kode manual.
- Pengingat agenda berupa banner saat aplikasi dibuka, bukan notifikasi di luar aplikasi.
- Perubahan pengguna lain terlihat setelah halaman diperbarui.

## 8. Versi 01: fitur baru
- **Layar pembuka dan logo:** logo muncul saat aplikasi dibuka, dan menjadi ikon di layar utama HP. Untuk mengganti, timpa `logo.jpg`, `icon-192.png`, dan `icon-512.png`.
- **Tentang:** menampilkan "Dibuat oleh KIRANA CANTIK" dan nomor versi, serta tombol Kritik dan saran via WhatsApp. Setiap pembaruan, nomor versi dinaikkan.
- **Info Sekolah:** NPSN, akreditasi, alamat, kontak, visi, misi. Admin mengisinya di Pengaturan.
- **Tautan Web:** admin menambah link seperti Dinas Pendidikan. Semua pengguna bisa membukanya.
- **Grup WhatsApp:** admin menambah tautan undangan grup guru, grup murid, dan lainnya.
- **Tulisan berjalan:** dua teks yang bisa diedit admin di Pengaturan, satu untuk halaman login dan satu untuk setelah login.
- **Kelas (chat):** grup obrolan per kelas. Siswa hanya masuk ke kelasnya sendiri, guru dan admin bisa masuk ke semua kelas.

Pembaruan database: jika `schema.sql` lama sudah pernah dijalankan, jalankan `pembaruan2.sql` satu kali di SQL Editor.
Catatan: teks halaman login (nama sekolah, alamat, tulisan berjalan) bisa dibaca tanpa login. Jangan menulis hal rahasia di sana.

## 9. Versi 02: lokasi absen, notifikasi, cadangan
- **Lokasi Absen (admin):** menu Lokasi Absen. Berdiri di sekolah, ketuk "Pakai lokasi saya sekarang", atur radius, pilih Ya, Simpan. Absen masuk dan pulang lalu hanya bisa dalam radius itu. Izin dan sakit tidak butuh lokasi. Scanner QR tidak memeriksa lokasi. Aplikasi pemalsu GPS masih bisa mengelabui pemeriksaan ini; jarak saat absen masuk dicatat di Log Absen untuk ditinjau.
- **Notifikasi:** ikon lonceng di pojok kanan atas menampilkan berita, informasi, agenda, tagihan SPP, catatan pelanggaran, dan pesan kelas yang baru. Ketuk "Aktifkan notifikasi HP" agar muncul sebagai pemberitahuan di HP. Pemberitahuan hanya muncul saat aplikasi masih berjalan di latar belakang. Jika aplikasi ditutup penuh, info baru tampil saat aplikasi dibuka lagi. Pemberitahuan penuh saat aplikasi tertutup butuh server push terpisah.
- **Cadangan (admin):** menu Cadangan. (1) Unduh file cadangan tiap minggu dan simpan di Google Drive. (2) Salinan otomatis di server tiap tengah malam, disimpan 14 hari, bisa dipulihkan dari menu yang sama. Akun login (guru dan siswa) tidak ikut di cadangan data; jika project hilang total, buat ulang akun lewat Data Guru atau Data Siswa.
- **Pasang cadangan server:** jalankan `pembaruan3.sql`, lalu `jadwal_cadangan.sql` di SQL Editor Supabase. Jika `jadwal_cadangan.sql` gagal, aktifkan dulu ekstensi pg_cron di Database > Extensions.
- **Perbaikan data besar:** aplikasi kini membaca data per 1.000 baris, sehingga data yang lebih banyak tidak lagi terpotong.

## 10. Versi 03: kalender, QR, pengelola, bendera, pentas seni
- **Mengubah tulisan berjalan:** Pengaturan, gulir ke bawah. Kolom "Tulisan berjalan di halaman login" tampil sebelum login, dan kolom "Tulisan berjalan info penting setelah login" tampil di halaman utama. Kosongkan kolom untuk mematikan, lalu Simpan.
- **Kalender Sekolah:** dua bulan per halaman, dengan gambar di atasnya. Admin menekan "Ganti gambar halaman ini". Libur dan kegiatan diambil dari menu Agenda: pilih Jenis "Libur" agar tanggal berwarna merah, dan isi "Sampai tanggal" untuk libur beberapa hari. Tombol Cetak menyimpan halaman sebagai PDF.
- **Kartu QR:** tampil satu kartu per layar. Pilih orangnya, lalu "Bagikan" (membuka daftar aplikasi, pilih WhatsApp) atau "Simpan gambar". Siswa melihat kartu miliknya sendiri lewat menu Kartu QR Saya.
- **Pengelola Aplikasi:** biodata lengkap orang yang menjalankan aplikasi. Hanya admin yang bisa mengisi, semua pengguna bisa melihat dan menghubungi lewat WhatsApp.
- **Bendera Merah Putih:** di halaman utama. Atur hari (Senin saja, Senin sampai Jumat, atau Setiap hari) dan jam pengibaran di Pengaturan. Bendera naik pada jam itu dan turun pada jam pulang sekolah. Waktunya mengikuti jam di HP.
- **Pentas Seni:** kategori diatur admin di Pengaturan (contoh: Menggambar, Menyanyi, Menari). Siswa menambah karya sendiri dengan foto dan tautan video. Guru dan admin mengisi juara.
- **Pembaruan database:** jalankan `pembaruan4.sql` satu kali agar Kalender, Pengelola, dan Pentas Seni bisa dipakai oleh semua peran.

## 11. Versi 04: kantin, klinik UKS, dan unduh APK
- **Kantin:** menu Kantin berisi Daftar Menu (nama, harga, stok, foto) dan Pesanan. Siswa atau guru membuka satu menu lalu mengetuk "Pesan menu ini". Petugas (admin atau guru) mengubah status pesanan: Menunggu, Diproses, Siap diambil, Selesai, Batal. Tombol Rekap menampilkan jumlah terjual. Stok tidak berkurang otomatis, jadi petugas mengubah stok di Daftar Menu. Jam buka dan pengelola diisi di Pengaturan.
- **Klinik UKS:** menu Klinik UKS berisi Kunjungan UKS, Data Kesehatan Siswa, dan Stok Obat (stok obat hanya untuk admin dan guru). Siswa hanya melihat riwayat dan data kesehatan miliknya sendiri. Di detail kunjungan ada tombol untuk mengabari orang tua lewat WhatsApp (memakai nomor HP orang tua di Data Siswa). Petugas, nomor WhatsApp, dan jam layanan UKS diisi di Pengaturan. Data kesehatan bersifat sensitif: batasi akun guru hanya untuk orang yang berhak.
- **Tombol unduh APK:** tombol muncul di halaman login dan menu Tentang. Aplikasi ini belum menyertakan file APK, jadi tombolnya baru bekerja setelah Anda membuat APK dan mengisi tautannya:
  1. Pastikan aplikasi sudah tayang di alamat https (misalnya GitHub Pages).
  2. Buka pwabuilder.com di browser, tempel alamat aplikasi, lalu ikuti langkah sampai opsi paket Android. Pilih paket untuk dipasang langsung (APK), lalu unduh hasilnya. Tampilan situs itu bisa berubah.
  3. Simpan file kunci (keystore) yang ikut terunduh di tempat aman. Kunci itu dibutuhkan untuk memperbarui APK nanti.
  4. Di GitHub buka repo Anda, pilih Releases, Draft a new release, lampirkan file APK, lalu Publish.
  5. Salin tautan file APK di halaman release itu, buka Pengaturan di aplikasi, tempel di kolom "Tautan unduh APK", lalu Simpan.
  APK dari PWABuilder membungkus situs yang sama, jadi pembaruan aplikasi tetap lewat GitHub Pages. HP yang memasang APK perlu mengizinkan "instal dari sumber tidak dikenal".

## 12. Catatan keamanan hak akses
Versi ini mencabut hak bawaan Supabase yang tidak diperlukan (misalnya hak hapus lewat daftar orang `people_public`, dan akses pengguna anonim ke tabel profil). Jika Anda sudah punya project lama, jalankan `pembaruan_semua.sql` sekali lagi agar pengamanan ini ikut terpasang.
