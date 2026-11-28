# Dokumen Pengujian & Output Minggu Ke-4 — Estopa Kos

> **Proyek:** Sistem Informasi Manajemen & Pemesanan Kamar Kos — **Estopa Kos** (Jl. Sei Padang, Medan Baru)  
> **Tahap:** Minggu Ke-4 — Implementasi dan Pengujian  
> **Website Live:** https://estopa-kos.onrender.com  
> **Backend API Live:** https://estopakos-app.onrender.com/api/health  
> **Repository GitHub:** https://github.com/hziqq/estopakos_app  
> **File Excel Resmi (siap upload Trello/Google Sheets):** `docs/Test_Case_BlackBox_Estopa_Kos_Minggu4.xlsx`  
> **File APK Android:** `app-estopakos.apk`

---

## 1. Ringkasan Hasil Pengujian

| Kategori Pengujian | Lingkup / Perintah | Total | Lulus | Gagal | Status |
|---|---|---:|---:|---:|---|
| **Black Box Testing** | 9 Modul Utama Estopa Kos (31 Test Step) | 92 | 92 | 0 | **Passed (100%)** |
| **Automated Unit & Widget Test** | `flutter test` (`test/widget_test.dart`) | 13 | 13 | 0 | **Passed (100%)** |
| **Static Code Analysis** | `dart analyze backend lib test` | 3 target | 3 | 0 | **Passed (0 issue)** |
| **Verifikasi Cloud API & DB** | Render API + Neon PostgreSQL (`neondb`, 39 kamar) + Duitku | 3 endpoint | 3 | 0 | **Passed (100%)** |
| **Build Web & Android Release** | Render Static Site (`HTTP 200 OK`) + `app-estopakos.apk` | 2 platform | 2 | 0 | **Passed (100%)** |

---

## 2. Dokumen Black Box Test Case

| Features | User Story | Test Step | Expected Result | Result |
|---|---|---|---|---|
| **Beranda & Pencarian Kamar** | Calon penghuni melihat ketersediaan kamar Estopa Kos tanpa harus login | User membuka aplikasi Estopa Kos (Web / Android) | Halaman beranda Estopa Kos terbuka tanpa meminta login | **Passed** |
|  |  |  | Header menampilkan nama 'Estopa Kos', lokasi 'Sei Padang, Medan Baru', dan tombol 'Masuk' | **Passed** |
|  |  |  | Menampilkan banner ringkasan jumlah kamar kosong dari total 39 kamar | **Passed** |
|  |  |  | Daftar kamar menampilkan foto asli kamar, nomor kamar, tipe (Besar/Kecil, AC/Kipas), lantai, jenis kos (Putri/Putra), harga sewa per bulan, dan badge status (Kosong/Ditahan/Terisi) | **Passed** |
|  |  | User mencari dan memfilter kamar | Terdapat kolom pencarian nomor kamar atau fasilitas (AC, Kipas, Besar, dll.) | **Passed** |
|  |  |  | Filter 'Kosong' hanya menampilkan kamar berstatus tersedia | **Passed** |
|  |  |  | Filter 'Semua' menampilkan seluruh 39 kamar (kosong, ditahan, dan terisi) | **Passed** |
|  |  |  | Tombol urutan harga ('Termurah' / 'Tertinggi') mengurutkan daftar kamar dengan benar | **Passed** |
|  |  |  | Filter lantai (Lantai 1–4) dan jenis kos (Putri / Putra) menyaring daftar kamar secara akurat | **Passed** |
|  |  | User membuka tampilan Denah Visual 4 Lantai | Terdapat tombol filter 'Denah' pada halaman beranda | **Passed** |
|  |  |  | Denah menampilkan pemetaan kamar per lantai (Lantai 1–2 Putri, Lantai 3–4 Putra) | **Passed** |
|  |  |  | Indikator warna status (Kosong, Ditahan, Terisi) dan jumlah kamar kosong per lantai tampil jelas | **Passed** |
|  |  |  | Menekan salah satu kotak kamar pada denah membuka halaman Detail Kamar | **Passed** |
|  |  | User melakukan pull-to-refresh pada halaman beranda | Menarik layar ke bawah memicu sinkronisasi data terbaru dari server Render & database Neon PostgreSQL | **Passed** |
|  |  |  | Status kamar terbaru langsung diperbarui tanpa error | **Passed** |
| **Pemesanan Kamar Online** | Calon penghuni memesan kamar kosong dan mengunggah data KTP | User memilih salah satu kamar berstatus Kosong | Halaman Detail Kamar terbuka menampilkan foto kamar yang dapat diperbesar (zoom) | **Passed** |
|  |  |  | Menampilkan nomor kamar, tipe, fasilitas, dan tarif sewa bulanan | **Passed** |
|  |  |  | Menampilkan Formulir Pemesanan Online dengan tata letak 1 kolom memanjang ke bawah | **Passed** |
|  |  | User mengisi formulir biodata pemesanan | Terdapat field Nama Lengkap Sesuai KTP, Nomor HP (WhatsApp), Email Aktif, Alamat Asal, Nama Orang Tua/Wali, No. HP Orang Tua, NIK KTP (16 digit), dan Buat Password Akun | **Passed** |
|  |  |  | Terdapat validasi notifikasi apabila field wajib kosong, email tidak valid, NIK kurang dari 16 digit, atau password terlalu pendek | **Passed** |
|  |  |  | Inputan password ditampilkan tersembunyi (karakter titik/bintang) untuk keamanan | **Passed** |
|  |  | User memilih durasi sewa dan memeriksa rincian biaya | User dapat memilih durasi sewa 1, 3, 6, atau 12 bulan | **Passed** |
|  |  |  | Rincian biaya otomatis menghitung: (Tarif Kamar x Bulan) + Biaya Air (Rp35.000 x Bulan) + Biaya Transaksi (Rp4.000) | **Passed** |
|  |  |  | Total pembayaran QRIS berubah secara real-time sesuai durasi yang dipilih | **Passed** |
|  |  | User mengunggah foto KTP dan menyetujui privasi data | User dapat mengunggah foto KTP melalui Kamera maupun Galeri | **Passed** |
|  |  |  | Nama file / pratinjau foto KTP yang dipilih tampil di formulir | **Passed** |
|  |  |  | Terdapat kotak centang persetujuan penyimpanan data KTP untuk administrasi Estopa Kos | **Passed** |
|  |  |  | Sistem menolak submit jika foto KTP belum diunggah atau persetujuan belum dicentang | **Passed** |
|  |  | User menekan tombol Pesan & Buat QRIS | Status kamar otomatis berubah menjadi 'Ditahan' selama 20 menit | **Passed** |
|  |  |  | Jika ada pengguna lain mencoba memesan kamar yang sama saat berstatus 'Ditahan', sistem menolaknya (anti double-booking) | **Passed** |
|  |  |  | Aplikasi berpindah ke halaman Pembayaran QRIS Pemesanan | **Passed** |
| **Pembayaran QRIS (Duitku)** | Calon penghuni menyelesaikan pembayaran pemesanan melalui QRIS Duitku | Sistem membuat kode QRIS dan timer 20 menit | Kode QRIS tampil bersama nominal total tagihan dan Order ID / Referensi Duitku | **Passed** |
|  |  |  | Penghitung waktu mundur (countdown) 20 menit berjalan secara real-time | **Passed** |
|  |  |  | Terdapat tombol 'Buka Halaman Bayar Duitku' dan 'Cek Status Pembayaran Duitku' | **Passed** |
|  |  | User menyelesaikan pembayaran melalui Duitku | Saat pembayaran terkonfirmasi lunas oleh Duitku/webhook, status kamar berubah menjadi 'Terisi' | **Passed** |
|  |  |  | Akun penghuni otomatis aktif dan dapat digunakan untuk login | **Passed** |
|  |  |  | Riwayat pembayaran dan jadwal tagihan periode berikutnya otomatis tercatat di Neon PostgreSQL | **Passed** |
|  |  |  | Email konfirmasi otomatis terkirim melalui Gmail SMTP | **Passed** |
|  |  |  | Callback/webhook ganda dengan order ID yang sama tidak mencatat pembayaran dua kali (idempoten) | **Passed** |
|  |  | Batas waktu pembayaran 20 menit habis (kedaluwarsa) | Status kamar otomatis kembali menjadi 'Kosong' (tersedia) | **Passed** |
|  |  |  | Data pemesanan sementara dan biodata/KTP calon penghuni yang tidak membayar otomatis dibersihkan | **Passed** |
| **Login & Autentikasi (RBAC)** | Admin dan Penghuni masuk ke sistem sesuai hak akses masing-masing | User membuka halaman Login dari tombol Masuk | Halaman Login menampilkan kolom 'Username, Email, atau Nomor HP' dan kolom 'Kata Sandi' | **Passed** |
|  |  |  | Tidak terdapat tombol pintasan akun demo ataupun tombol masuk Admin 1-klik | **Passed** |
|  |  |  | Inputan kata sandi ditampilkan tersembunyi dengan ikon toggle tampilkan/sembunyikan | **Passed** |
|  |  | User menguji validasi input login yang tidak valid | Terdapat notifikasi error jika kolom username/email atau kata sandi dikosongkan | **Passed** |
|  |  |  | Terdapat notifikasi error jika email/username tidak terdaftar | **Passed** |
|  |  |  | Terdapat notifikasi error jika kata sandi yang dimasukkan salah | **Passed** |
|  |  |  | Penghuni berstatus Nonaktif (sudah keluar) ditolak login ke sistem | **Passed** |
|  |  | Admin login menggunakan username & password | Admin dapat login menggunakan username 'admin' (atau email/HP admin) beserta password yang valid | **Passed** |
|  |  |  | Setelah berhasil login, sistem mengarahkan ke halaman Dashboard Admin | **Passed** |
|  |  | Penghuni aktif login menggunakan email atau nomor HP | Penghuni aktif dapat login menggunakan email maupun nomor HP terdaftar beserta password yang sesuai (terverifikasi hash) | **Passed** |
|  |  |  | Setelah berhasil login, sistem mengarahkan ke halaman Dashboard Penghuni | **Passed** |
| **Dashboard Penghuni (Tagihan)** | Penghuni memantau tagihan sewa, denda, riwayat bayar, dan kwitansi | Penghuni melihat tagihan sewa berjalan | Menampilkan status tagihan (Belum Dibayar / Terlambat / Lunas), jatuh tempo, dan rincian biaya (kamar, air, admin, dan denda jika terlambat) | **Passed** |
|  |  |  | Penghuni dapat memilih durasi perpanjangan sewa (1, 3, 6, atau 12 bulan) dengan total biaya dihitung otomatis | **Passed** |
|  |  | Penghuni membuat kode QRIS tagihan (berlaku 24 jam) | Menekan 'Buat QR Tagihan (Berlaku 24 Jam)' menghasilkan QRIS Duitku dengan masa berlaku 24 jam | **Passed** |
|  |  |  | Terdapat tombol 'Bayar via Duitku' dan 'Cek Status' untuk verifikasi pembayaran real-time | **Passed** |
|  |  |  | Daftar tagihan dan riwayat pembayaran tetap tampil utuh saat QR dibuat | **Passed** |
|  |  | Penghuni menguji konfirmasi penambahan denda keterlambatan | Menekan tombol '+1 Hr Telat' menampilkan dialog konfirmasi 'Apakah anda ingin menambahkan 1 hari denda? (+Rp50.000/hari)' | **Passed** |
|  |  |  | Jika memilih 'Batal', denda tidak bertambah | **Passed** |
|  |  |  | Jika memilih 'Ya, Tambahkan', denda bertambah Rp50.000/hari dan total tagihan otomatis diperbarui | **Passed** |
|  |  | Penghuni melihat riwayat pembayaran dan kwitansi | Seluruh pembayaran yang pernah lunas tercatat rapi pada bagian Riwayat Pembayaran | **Passed** |
|  |  |  | User dapat membuka detail kwitansi digital berisi referensi gateway, tanggal bayar, dan rincian nominal | **Passed** |
| **Dashboard Penghuni (Keluhan & Pengumuman)** | Penghuni mengirim laporan keluhan dan membaca pengumuman kos | Penghuni mengirimkan laporan keluhan baru | User dapat memilih kategori keluhan, mengisi deskripsi masalah, dan menekan tombol Kirim | **Passed** |
|  |  |  | Keluhan baru langsung muncul di daftar keluhan dengan status awal 'Diajukan' dan tersimpan di database | **Passed** |
|  |  | Penghuni membaca pengumuman dari Admin | Daftar pengumuman tampil berurutan dari yang terbaru | **Passed** |
|  |  |  | User dapat menandai pengumuman sebagai 'Sudah Dibaca' dan status baca tercatat permanen di database | **Passed** |
| **Dashboard Admin (Tagihan & Keuangan)** | Admin memantau ringkasan okupansi, dana masuk, dan tagihan penghuni | Admin membuka tab Tagihan & Ringkasan | Menampilkan ringkasan jumlah kamar terisi dari 39 kamar, total dana masuk, dan jumlah tagihan belum lunas/terlambat | **Passed** |
|  |  |  | Menampilkan daftar tagihan aktif beserta status keterlambatan dan total denda | **Passed** |
|  |  |  | Admin dapat mengirim pengingat tagihan ke penghuni | **Passed** |
|  |  |  | Riwayat transaksi dana masuk (termasuk penghuni yang sudah keluar/alumni) tetap tersimpan utuh | **Passed** |
| **Dashboard Admin (Penghuni, KTP & Kamar)** | Admin mengelola data penghuni, dokumen KTP, status aktif/nonaktif, dan kamar | Admin mencari dan memfilter daftar penghuni | Terdapat filter pill 'Semua', 'Aktif', dan 'Nonaktif' lengkap dengan jumlah penghuni | **Passed** |
|  |  |  | Penghuni berstatus Aktif selalu tampil di bagian atas dan penghuni Nonaktif otomatis berpindah ke bagian bawah | **Passed** |
|  |  |  | Pencarian berfungsi berdasarkan nama, nomor kamar, nomor HP, atau NIK KTP | **Passed** |
|  |  | Admin menambahkan penghuni baru secara manual | Menekan tombol 'Tambah' membuka dialog formulir 1 kolom untuk memilih kamar kosong dan mengisi biodata penghuni | **Passed** |
|  |  |  | Setelah disimpan, kamar berubah menjadi 'Terisi', penghuni aktif, dan data tersinkron ke Neon PostgreSQL | **Passed** |
|  |  | Admin melihat dokumen KTP dan mengedit data penghuni | Menekan kartu penghuni atau tombol 'Edit' membuka dialog 'Data Penghuni & KTP' | **Passed** |
|  |  |  | Foto KTP yang diunggah tampil di dalam dialog dan dapat diperbesar (fullscreen zoom) | **Passed** |
|  |  |  | Admin dapat mengubah Nama Lengkap, Nomor HP, Email, NIK KTP, Alamat Asal, Nama & HP Orang Tua lalu menekan 'Simpan Perubahan' | **Passed** |
|  |  |  | Data penghuni langsung diperbarui di UI, tampil notifikasi sukses, dan tersimpan ke Neon PostgreSQL | **Passed** |
|  |  | Admin mereset kata sandi dan mengosongkan kamar penghuni | Admin dapat mereset kata sandi penghuni (minimal 4 karakter) dan kata sandi baru tersimpan ter-hash | **Passed** |
|  |  |  | Menekan 'Kosongkan Kamar' mengubah status kamar menjadi 'Kosong' dan akun penghuni menjadi 'Nonaktif' | **Passed** |
|  |  |  | Penghuni yang dinonaktifkan otomatis pindah ke bagian bawah / filter Nonaktif, namun riwayat pembayaran tetap terjaga | **Passed** |
|  |  | Admin mengelola data kamar kos | Pada tab 'Daftar Kamar', Admin melihat seluruh 39 kamar beserta status dan tarifnya | **Passed** |
|  |  |  | Admin dapat mengubah nomor kamar, lantai, jenis kos (Putri/Putra), harga sewa bulanan, dan daftar fasilitas | **Passed** |
|  |  |  | Perubahan langsung tersimpan ke Neon PostgreSQL dan tercermin di halaman Beranda publik | **Passed** |
| **Dashboard Admin (Keluhan, Pengumuman & Cloud)** | Admin menangani keluhan, menerbitkan pengumuman, dan sinkronisasi Cloud | Admin menindaklanjuti keluhan penghuni | Admin dapat melihat seluruh daftar keluhan masuk beserta kategori, kamar, dan deskripsi | **Passed** |
|  |  |  | Admin dapat memperbarui status keluhan (Diajukan -> Diproses -> Selesai) dan menambahkan catatan penanganan | **Passed** |
|  |  | Admin menerbitkan pengumuman baru | Admin dapat mengisi judul dan isi pengumuman lalu mempublikasikannya | **Passed** |
|  |  |  | Pengumuman langsung muncul di akun penghuni dan Admin dapat memantau jumlah penghuni yang sudah membaca | **Passed** |
|  |  | Verifikasi integrasi Cloud (Render Web, Render API, Neon PostgreSQL, Duitku, SMTP) | Website publik https://estopa-kos.onrender.com dapat diakses melalui browser (HTTP 200 OK) | **Passed** |
|  |  |  | Backend API https://estopakos-app.onrender.com/api/health merespons status 'ok' dengan database 'neondb' (39 kamar) | **Passed** |
|  |  |  | Aplikasi Android (app-estopakos.apk) dapat mengakses server dan database online melalui internet seluler/Wi-Fi tanpa laptop menyala | **Passed** |

---

## 3. Daftar Perbaikan Sistem (Bug Fix & Penyempurnaan)

| ID | Modul | Masalah / Bug Ditemukan | Perbaikan Dilakukan | Status |
|---|---|---|---|---|
| `FIX-01` | **Beranda & Scroll** | Banner atas pada halaman Beranda tidak ikut ter-scroll dan daftar kamar terpotong saat digulir | Mengubah tata letak beranda menjadi CustomScrollView dengan Sliver dan menambahkan RefreshIndicator (pull-to-refresh) | **Fixed & Verified** |
| `FIX-02` | **Kamar & Media** | Kartu kamar masih memakai ikon placeholder, belum menampilkan foto asli kamar Estopa Kos | Menambahkan foto asli kamar besar AC dan kamar kecil (kamar_besar_ac.jpg & kamar_kecil.jpg) serta fitur perbesar foto | **Fixed & Verified** |
| `FIX-03` | **Admin — Foto KTP** | Dialog pratinjau KTP di Admin memicu error layout (RenderBox width.isFinite) saat menampilkan Image.memory | Membungkus konten dialog dengan SizedBox lebar terukur (320px) dan ukuran pratinjau KTP terikat (280x170) plus zoom layar penuh | **Fixed & Verified** |
| `FIX-04` | **Admin — Nomor Kamar** | RangeError saat membaca substring(0, 3) pada nomor kamar 1–2 digit (contoh: '1', '2', '11') | Mengubah pemotongan label nomor kamar menggunakan split(' ').first sehingga aman untuk semua panjang nomor kamar | **Fixed & Verified** |
| `FIX-05` | **Formulir Pemesanan** | Inputan formulir pemesanan berdampingan 2 kolom sehingga teks terpotong di layar HP | Mengubah seluruh formulir pemesanan dan dialog admin menjadi memanjang ke bawah (1 kotak penuh per baris) | **Fixed & Verified** |
| `FIX-06` | **Keamanan Login Admin** | Masuk halaman Admin sebelumnya hanya 1 klik tombol dan terdapat pintasan akun demo di layar Login | Menghapus pintasan akun demo & tombol 1-klik Admin; mewajibkan login Admin menggunakan username ('admin') + password terverifikasi | **Fixed & Verified** |
| `FIX-07` | **Admin — Penghuni** | Penghuni nonaktif bercampur dengan penghuni aktif dan tombol Edit data penghuni kurang terlihat jelas | Menambahkan filter pill Semua/Aktif/Nonaktif, mengurutkan penghuni nonaktif otomatis ke bawah, dan menambahkan tombol Edit eksplisit + validasi & notifikasi simpan | **Fixed & Verified** |
| `FIX-08` | **Pembersihan UI** | Masih terdapat teks spesifikasi teknis ('FR-xx' / 'NFR-xx'), tombol 'Isi Data Uji', kamar uji Rp1, dan panel Simulator Sandbox | Menghapus seluruh teks FR/NFR dari UI & email, menghapus tombol Isi Data Uji, menghapus kamar uji & Simulator Sandbox, serta menghapus ikon awan debugging dari beranda publik | **Fixed & Verified** |
| `FIX-09` | **Database & Seed Awal** | Aplikasi berisi data penghuni/transaksi dummy dan sebelumnya hanya berjalan di PostgreSQL lokal laptop | Migrasi database ke Neon Cloud PostgreSQL (Singapore) dengan SSL Pool, membersihkan seluruh data dummy agar 39 kamar kosong siap pakai seperti aplikasi baru | **Fixed & Verified** |
| `FIX-10` | **Backend & Deploy Cloud** | Build Docker backend di Render gagal karena direktori /app/bin belum dibuat sebelum dart compile exe | Memperbaiki backend/Dockerfile (mkdir -p /app/bin) dan berhasil deploy live di https://estopakos-app.onrender.com | **Fixed & Verified** |
| `FIX-11` | **Flutter Web & Hashing** | Kompilasi Flutter Web gagal karena import dart:io di ApiClient dan literal integer 64-bit di PasswordSecurity (dart2js) | Mengganti ApiClient ke package:http lintas platform, mengganti hashing ke 32-bit presisi penuh identik dengan backend, memperbaiki 2 overflow teks di layar sempit, dan deploy Web live di https://estopa-kos.onrender.com | **Fixed & Verified** |
| `FIX-12` | **Store ID Unik** | Penambahan dua penghuni berturut-turut dalam 1 milidetik berpotensi menghasilkan ID lokal yang sama pada Windows | Menambahkan counter sequence monotonik (_localIdSeq) pada generator ID penghuni dan tagihan lokal di EstopaStore | **Fixed & Verified** |
| `FIX-13` | **Payment Gateway Duitku** | Integrasi QRIS Duitku sebelumnya memakai URL callback dummy dan belum terhubung ke server HTTPS publik | Menghubungkan callback ke https://estopakos-app.onrender.com/api/payment/duitku/callback dan verifikasi inquiry QRIS Duitku berhasil (statusCode: 00) | **Fixed & Verified** |
| `FIX-14` | **Branding & Rilis APK** | Ikon aplikasi masih logo default Flutter dan nama file APK masih app-release.apk | Memasang logo resmi Estopa Kos (EK) ke seluruh ikon Android & Favicon Web serta merilis file app-estopakos.apk | **Fixed & Verified** |

---

## 4. Panduan Lampiran Output Minggu Ke-4 di Trello

Lampirkan 4 kartu / attachment berikut di board Trello **Minggu Ke-4 — Implementasi dan Pengujian**:

1. **Aplikasi Versi Fungsional**
   - Lampirkan link Website Live: `https://estopa-kos.onrender.com`
   - Lampirkan link Backend API Health: `https://estopakos-app.onrender.com/api/health`
   - Lampirkan link GitHub Repository: `https://github.com/hziqq/estopakos_app`
   - Upload file APK Android: `app-estopakos.apk` (atau link Google Drive APK-nya)
   - Lampirkan 3–5 screenshot aplikasi berjalan di HP/Web (Beranda, Detail & Pemesanan, Login, Dashboard Admin).
2. **Dokumen Test Case**
   - Upload file Excel: `docs/Test_Case_BlackBox_Estopa_Kos_Minggu4.xlsx` (Sheet 1: *Test Case Black Box*, format tabel identik contoh).
3. **Hasil Pengujian**
   - Sudah terangkum di Sheet 2 Excel (*Hasil Pengujian*) & Bagian 1 dokumen ini, plus bisa lampirkan screenshot output terminal `flutter test` (**13/13 All tests passed!**) dan `dart analyze` (**No issues found!**).
4. **Daftar Perbaikan Sistem**
   - Sudah terangkum lengkap di Sheet 3 Excel (*Daftar Perbaikan Sistem*) & Bagian 3 dokumen ini (14 item perbaikan nyata `FIX-01` s.d. `FIX-14`), plus link riwayat commit GitHub (`https://github.com/hziqq/estopakos_app/commits/main`).
