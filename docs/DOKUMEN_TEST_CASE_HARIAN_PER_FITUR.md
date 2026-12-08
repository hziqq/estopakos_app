# Dokumen Test Case Harian (Per Hari/Minggu) & Per Fitur — Estopa Kos (2026)

> **Proyek:** Sistem Informasi Manajemen Estopa Kos (Mobile Android & Web)  
> **Institusi:** D-4 Teknologi Rekayasa Perangkat Lunak — Politeknik Negeri Medan  
> **Dosen Pengampu:** Cut Try Utari, S.T., M.Kom.  
> **Periode Pengujian:** 25 November 2026 – 8 Desember 2026 (Minggu 3 – Minggu 5, Tahun 2026)  
> **File Excel Resmi (12 Tab):** `docs/Dokumen_Test_Case_Harian_Per_Fitur_Estopa_Kos.xlsx`

---

## 1. Rekap Pengujian Per Hari (Tahun 2026)

| No | Tanggal Uji | Minggu / Sprint | Fitur yang Diuji | Total TC | Passed | Bug Ditemukan (Fixed) | Retest Passed | Penguji (PIC) | Status |
|---:|---|---|---|---:|---:|---:|---:|---|---|
| 1 | 25/11/2026 | Minggu 3 | Beranda, Filter & Denah 4 Lantai | 4 | 4 | 0 | 0 | Sutanto Marpaung | **Passed** |
| 2 | 26/11/2026 | Minggu 3 | Beranda, Filter & Denah 4 Lantai; Pemesanan Kamar Online & Validasi Input | 5 | 5 | 0 | 0 | Sutanto Marpaung, Haziq Al Fareza, Andrew Choky T. S. | **Passed** |
| 3 | 27/11/2026 | Minggu 3 | Pemesanan Kamar Online & Validasi Input; Login, Sesi 90 Hari, RBAC & Keamanan Sistem | 7 | 7 | 0 | 0 | Andrew Choky T. S., David Gerard Hutagaol | **Passed** |
| 4 | 28/11/2026 | Minggu 4 | Payment Gateway Duitku QRIS & Email Otomatis; Tagihan Sewa, QR 24 Jam, Denda & Kwitansi; Pengumuman, Status Baca & Hapus Pengumuman; Manajemen Penghuni, 39 Kamar & Privasi KTP; Cloud Deployment, APK Release & Automated Tests | 14 | 14 | 0 | 0 | Andrew Choky T. S., David Gerard Hutagaol, Henri Santoso Hutasoit, Sutanto Marpaung, Haziq Al Fareza | **Passed** |
| 5 | 29/11/2026 | Minggu 4 | Beranda, Filter & Denah 4 Lantai; Login, Sesi 90 Hari, RBAC & Keamanan Sistem; Laporan Keluhan, Foto Kamera/Galeri & Hapus Keluhan | 10 | 8 | 1 | 1 | Haziq Al Fareza, David Gerard Hutagaol, Sutanto Marpaung | **Fixed & Passed** |
| 6 | 06/12/2026 | Minggu 5 | Pemesanan Kamar Online & Validasi Input; Payment Gateway Duitku QRIS & Email Otomatis; Tagihan Sewa, QR 24 Jam, Denda & Kwitansi; Laporan Keluhan, Foto Kamera/Galeri & Hapus Keluhan; Pengumuman, Status Baca & Hapus Pengumuman; Manajemen Penghuni, 39 Kamar & Privasi KTP; Cloud Deployment, APK Release & Automated Tests | 24 | 18 | 3 | 3 | Haziq Al Fareza, David Gerard Hutagaol, Henri Santoso Hutasoit, Sutanto Marpaung | **Fixed & Passed** |
| 7 | 08/12/2026 | Minggu 5 | Manajemen Penghuni, 39 Kamar & Privasi KTP | 1 | 1 | 0 | 0 | Haziq Al Fareza | **Passed** |
| | **TOTAL (2026)** | **Minggu 3–5** | **7 Hari Uji • 9 Modul Fitur** | **65** | **57** | **4** | **4** | **5 Anggota Tim** | **100% Teratasi** |

---

## 2. Rekap Pengujian Per Fitur (9 Modul)

| Kode | Fitur / Modul | Minggu Uji | Positif / Auto | Negatif / Edge | Keamanan / Regresi | Total TC | Bug Fixed | Status Akhir |
|---|---|---|---:|---:|---:|---:|---:|---|
| **F1** | Beranda, Filter & Denah 4 Lantai | Minggu 3–5 | 7 | 1 | 1 | **9** | 0 | **Passed (100%)** |
| **F2** | Pemesanan Kamar Online & Validasi Input | Minggu 3–5 | 4 | 7 | 1 | **12** | 1 | **Passed (100%)** |
| **F3** | Payment Gateway Duitku QRIS & Email Otomatis | Minggu 4–5 | 3 | 1 | 4 | **8** | 1 | **Passed (100%)** |
| **F4** | Login, Sesi 90 Hari, RBAC & Keamanan Sistem | Minggu 3–5 | 3 | 1 | 3 | **7** | 0 | **Passed (100%)** |
| **F5** | Tagihan Sewa, QR 24 Jam, Denda & Kwitansi | Minggu 4–5 | 4 | 1 | 1 | **6** | 1 | **Passed (100%)** |
| **F6** | Laporan Keluhan, Foto Kamera/Galeri & Hapus Keluhan | Minggu 4–5 | 3 | 1 | 2 | **6** | 1 | **Passed (100%)** |
| **F7** | Pengumuman, Status Baca & Hapus Pengumuman | Minggu 4–5 | 4 | 0 | 1 | **5** | 0 | **Passed (100%)** |
| **F8** | Manajemen Penghuni, 39 Kamar & Privasi KTP | Minggu 4–5 | 6 | 1 | 0 | **7** | 0 | **Passed (100%)** |
| **F9** | Cloud Deployment, APK Release & Automated Tests | Minggu 4–5 | 4 | 0 | 1 | **5** | 0 | **Passed (100%)** |
| **ALL** | **TOTAL SELURUH FITUR** | **Minggu 3–5** | **38** | **13** | **14** | **65** | **4** | **100% Passed** |

---

## 3. Detail Test Case Per Fitur (Dengan Tanggal Pengujian)

### F1 — Beranda, Filter & Denah 4 Lantai (Minggu 3–5)

| ID TC | Tanggal | Minggu | Jenis | Skenario / Test Step | Data Uji | Expected Result | Actual Result | Status | Penguji |
|---|---|---|---|---|---|---|---|---|---|
| `TC-F1-01` | 25/11/2026 | Minggu 3 | Positif | Buka beranda aplikasi (Web & Android) tanpa login | Akses URL https://estopa-kos.onrender.com | Halaman beranda tampil langsung tanpa halaman login; menampilkan 39 kamar dengan foto asli, harga, lantai, & badge status | Beranda terbuka normal menampilkan 39 kamar | **Passed** | Sutanto Marpaung |
| `TC-F1-02` | 25/11/2026 | Minggu 3 | Positif | Filter status 'Kosong' dan 'Semua' | Klik pill 'Kosong' lalu klik 'Semua' | Filter 'Kosong' hanya menampilkan kamar tersedia; filter 'Semua' menampilkan seluruh 39 kamar | Filter bekerja akurat sesuai status database | **Passed** | Sutanto Marpaung |
| `TC-F1-03` | 25/11/2026 | Minggu 3 | Positif | Pencarian berdasarkan nomor kamar & fasilitas | Ketik 'AC', 'Kamar Besar', dan '14' | Daftar kamar menyaring secara real-time sesuai kata kunci nomor kamar atau fasilitas | Hasil pencarian akurat dan instan | **Passed** | Sutanto Marpaung |
| `TC-F1-04` | 25/11/2026 | Minggu 3 | Positif | Urutkan harga 'Termurah' dan 'Tertinggi' | Klik tombol urutan harga | Daftar kamar terurut dari Rp900.000 (termurah) atau dari harga tertinggi secara benar | Pengurutan harga akurat | **Passed** | Sutanto Marpaung |
| `TC-F1-05` | 26/11/2026 | Minggu 3 | Positif | Filter lantai (Lantai 1–4) dan jenis kos (Putri/Putra) | Pilih Lantai 1–2 (Putri) & Lantai 3–4 (Putra) | Hanya kamar pada lantai dan jenis kos terpilih yang ditampilkan | Filter lantai & gender sesuai data 39 kamar | **Passed** | Sutanto Marpaung |
| `TC-F1-06` | 26/11/2026 | Minggu 3 | Positif | Buka tampilan Denah Visual 4 Lantai & ketuk kamar | Klik tombol 'Denah' lalu ketuk kotak Kamar 14 | Denah 4 lantai tampil dengan warna status (Kosong/Ditahan/Terisi); ketuk kamar membuka halaman Detail Kamar | Denah visual rapi dan navigasi ke detail kamar berhasil | **Passed** | Haziq Al Fareza |
| `TC-F1-07` | 26/11/2026 | Minggu 3 | Negatif | Pencarian kata kunci yang tidak ada | Ketik 'Kamar 999' / 'Kolam Renang' | Aplikasi tidak crash dan menampilkan pesan status kosong dengan rapi | Tampil pesan kosong tanpa error | **Passed** | Sutanto Marpaung |
| `TC-F1-08` | 29/11/2026 | Minggu 4 | UI / Regresi | Scroll daftar kamar ke bawah (uji Header Sticky & hapus 'Pesan Tanpa Login') | Scroll daftar kamar di Beranda ke bawah | Header 'Estopa Kos', kolom cari, filter, & banner kamar tetap diam (sticky); teks 'Pesan Tanpa Login' tidak ada | Header tetap diam saat daftar kamar di-scroll; teks terhapus | **Passed** | Haziq Al Fareza |
| `TC-F1-09` | 29/11/2026 | Minggu 4 | Positif | Tarik layar ke bawah (Pull-to-Refresh) di Beranda | Swipe down pada daftar kamar | Aplikasi memanggil GET /api/bootstrap dan memperbarui status kamar terbaru dari Neon DB | Status kamar langsung tersinkron dari Neon DB | **Passed** | David Gerard Hutagaol |

### F2 — Pemesanan Kamar Online & Validasi Input (Minggu 3–5)

| ID TC | Tanggal | Minggu | Jenis | Skenario / Test Step | Data Uji | Expected Result | Actual Result | Status | Penguji |
|---|---|---|---|---|---|---|---|---|---|
| `TC-F2-01` | 26/11/2026 | Minggu 3 | Positif | Buka Detail Kamar kosong & perbesar (zoom) foto kamar | Ketuk Kamar 14 lalu ketuk gambar kamar | Tampil foto kamar fullscreen yang bisa di-zoom, spesifikasi fasilitas, & formulir pemesanan 1 kolom | Zoom foto & form 1 kolom tampil rapi | **Passed** | Andrew Choky T. S. |
| `TC-F2-02` | 26/11/2026 | Minggu 3 | Positif | Hitung otomatis rincian biaya durasi 1, 3, 6, 12 bulan | Kamar Rp900.000 pilih 1, 3, 6, lalu 12 bln | Total = (Tarif x Bulan) + (Rp35.000 x Bulan) + Rp4.000 (1 bln=Rp939.000; 12 bln=Rp11.224.000) | Perhitungan nominal akurat untuk seluruh durasi | **Passed** | Andrew Choky T. S. |
| `TC-F2-03` | 27/11/2026 | Minggu 3 | Positif | Unggah foto KTP via Kamera / Galeri & centang persetujuan | Pilih foto KTP & centang persetujuan privasi | Pratinjau foto KTP tampil di formulir dan tombol submit aktif | Pratinjau KTP tampil dengan baik | **Passed** | Andrew Choky T. S. |
| `TC-F2-04` | 27/11/2026 | Minggu 3 | Negatif | Submit pemesanan tanpa foto KTP atau tanpa centang privasi | Klik 'Pesan Kamar Ini' dengan KTP kosong | Sistem menolak submit dan menampilkan SnackBar peringatan wajib unggah KTP / centang persetujuan | Submit ditolak dengan pesan peringatan jelas | **Passed** | Andrew Choky T. S. |
| `TC-F2-05` | 27/11/2026 | Minggu 3 | Edge Case | Uji tahan kamar 20 menit & cegah pemesanan ganda (anti double-booking) | User A pesan Kamar 20; User B coba pesan Kamar 20 bersamaan | Kamar 20 berstatus 'Ditahan (20m)'; User B ditolak dengan pesan kamar sedang ditahan | Double-booking berhasil dicegah di client & DB | **Passed** | Andrew Choky T. S. |
| `TC-F2-06` | 27/11/2026 | Minggu 3 | Edge Case | Batas waktu tahan 20 menit habis (kedaluwarsa) | Biarkan timer 20 menit mencapai 00:00 | Kamar kembali berstatus 'Kosong'; data pemesanan sementara & foto KTP otomatis dihapus | Kamar otomatis kembali tersedia & data sementara terhapus | **Passed** | Andrew Choky T. S. |
| `TC-F2-07` | 06/12/2026 | Minggu 5 | Negatif | Uji error booking duplikat email/HP (Temuan awal: buka halaman QR 404) | Pesan Kamar 20 pakai email yang sudah dipakai akun aktif | Form seharusnya menunggu respons DB dan menampilkan error langsung di form tanpa membuka halaman QR | Awal: halaman QR terbuka & gagal 404 (Diperbaiki di commit 00a1c88) | **Failed (Fixed)** | Haziq Al Fareza |
| `TC-F2-08` | 06/12/2026 | Minggu 5 | Regresi | Retest booking duplikat email/HP setelah perbaikan createBookingHoldAsync | Pesan Kamar 20 pakai email akun aktif | Tombol tampil loading lalu SnackBar merah: 'Email atau No. HP sudah terdaftar pada akun lain.' tanpa buka QR | Error tampil langsung di form; tidak masuk halaman QR | **Retest Passed** | Haziq Al Fareza |
| `TC-F2-09` | 06/12/2026 | Minggu 5 | Negatif | Validasi No. HP & HP Orang Tua < 11 digit, > 13 digit, huruf, & angka sama | Input '08123', '08123456789012', '000000000000' | Input ditolak di form (max 13 digit angka) & backend menolak dengan HTTP 400 (wajib 11–13 digit valid) | Frontend & Backend menolak semua input HP tidak valid | **Passed** | Haziq Al Fareza |
| `TC-F2-10` | 06/12/2026 | Minggu 5 | Negatif | Validasi Email tanpa '@', tanpa domain, atau domain tidak valid (.xyz) | Input 'haziq', 'haziq@', 'haziq@gmail', 'haziq@gmail.xyz' | Form & backend menolak dengan pesan wajib memuat '@' dan domain valid (.com/.co.id/.ac.id/.id/.net/.org) | Semua format email asal ditolak (HTTP 400) | **Passed** | Haziq Al Fareza |
| `TC-F2-11` | 06/12/2026 | Minggu 5 | Negatif | Validasi NIK KTP kurang/lebih dari 16 digit atau angka sama semua | Input '12345678', 15 digit, 17 digit, '1111111111111111' | Input dibatasi tepat 16 digit angka; form & backend menolak NIK != 16 digit atau angka sama semua | Validasi NIK tepat 16 digit berjalan di client & server | **Passed** | Haziq Al Fareza |
| `TC-F2-12` | 06/12/2026 | Minggu 5 | Positif | Submit pemesanan dengan seluruh data valid (HP 12 digit, .com, NIK 16 digit) | HP '081208120812', Email 'haziqalfareza22@gmail.com', NIK 16 digit | Hold tersimpan di Neon PostgreSQL dan halaman QRIS Duitku terbuka dengan timer 20 menit | Pemesanan tersimpan di Neon DB & halaman QRIS terbuka | **Passed** | Haziq Al Fareza |

### F3 — Payment Gateway Duitku QRIS & Email Otomatis (Minggu 4–5)

| ID TC | Tanggal | Minggu | Jenis | Skenario / Test Step | Data Uji | Expected Result | Actual Result | Status | Penguji |
|---|---|---|---|---|---|---|---|---|---|
| `TC-F3-01` | 28/11/2026 | Minggu 4 | Positif | Cek koneksi konfigurasi Duitku Sandbox di Render | GET /api/payment/duitku/config | Mengembalikan HTTP 200 dengan configured=true, environment='sandbox', merchantCode='DS38707' | HTTP 200 Sandbox DS38707 aktif | **Passed** | Andrew Choky T. S. |
| `TC-F3-02` | 28/11/2026 | Minggu 4 | Positif | Inquiry transaksi QRIS pemesanan ke Duitku API v2 | POST /api/payment/duitku/inquiry untuk hold valid | Berhasil membuat QRIS, Order ID (ESB-...), Reference, & paymentUrl checkout Duitku Sandbox | QRIS & tombol 'Buka Halaman Bayar Duitku' tampil normal | **Passed** | Andrew Choky T. S. |
| `TC-F3-03` | 28/11/2026 | Minggu 4 | Keamanan | Uji anti-manipulasi nominal transaksi pada Duitku Inquiry | POST /api/payment/duitku/inquiry dengan amount=1 untuk hold palsu/diubah | Server mengabaikan nominal client, mengambil nominal resmi dari DB, dan menolak hold tidak ada (HTTP 404) | Hold palsu ditolak HTTP 404; nominal selalu dari DB | **Passed** | David Gerard Hutagaol |
| `TC-F3-04` | 28/11/2026 | Minggu 4 | Keamanan | Kirim callback webhook Duitku dengan signature MD5 palsu | POST /api/payment/duitku/callback signature='0000...' | Server menolak callback palsu dengan HTTP 400 'Invalid Duitku signature' | Callback palsu ditolak HTTP 400 | **Passed** | David Gerard Hutagaol |
| `TC-F3-05` | 06/12/2026 | Minggu 5 | Positif | Uji tombol 'Simulasi Webhook Lunas (Sandbox)' untuk aktivasi akun calon penghuni | Klik 'Simulasi Webhook Lunas (Sandbox)' pada halaman QRIS | Server membuat signature MD5 valid -> aktivasi akun, kamar Terisi, buat tagihan berikutnya, tampil pop-up sukses & auto-login | Akun langsung aktif, kamar terisi, & masuk Dashboard Penghuni | **Passed** | Haziq Al Fareza |
| `TC-F3-06` | 06/12/2026 | Minggu 5 | Keamanan | Uji idempotensi webhook ganda & pengaman Sandbox Webhook saat Production | Panggil webhook 2x untuk order yang sama; uji validasi hold palsu & invoice tanpa auth | Pembayaran hanya tercatat 1x (tabel webhook_terproses); hold palsu 404; invoice tanpa auth 401; di Production otomatis 403 | 4/4 cek keamanan sandbox webhook lulus | **Passed** | David Gerard Hutagaol |
| `TC-F3-07` | 06/12/2026 | Minggu 5 | Negatif | Pengiriman email konfirmasi via SMTP Gmail port 587 di Render Free (Temuan awal) | Selesaikan pembayaran pemesanan di Render Free | Email bukti pembayaran & info akun seharusnya terkirim ke inbox Gmail penghuni | Awal: SocketException Connection timed out :587 (port SMTP diblokir Render Free — diperbaiki di commit 78d63e2) | **Failed (Fixed)** | Haziq Al Fareza |
| `TC-F3-08` | 06/12/2026 | Minggu 5 | Regresi | Retest kirim email konfirmasi otomatis via Google Apps Script HTTPS (:443) | POST /api/email/welcome & pembayaran baru ke haziqalfareza22@gmail.com | HTTP 200 sentViaSmtp=true; email masuk ke inbox Gmail dengan rincian lunas & info login; pop-up status hijau | Email berhasil masuk ke inbox haziqalfareza22@gmail.com (via Gmail HTTPS) | **Retest Passed** | Haziq Al Fareza |

### F4 — Login, Sesi 90 Hari, RBAC & Keamanan Sistem (Minggu 3–5)

| ID TC | Tanggal | Minggu | Jenis | Skenario / Test Step | Data Uji | Expected Result | Actual Result | Status | Penguji |
|---|---|---|---|---|---|---|---|---|---|
| `TC-F4-01` | 27/11/2026 | Minggu 3 | Positif | Login Admin menggunakan username & password valid | Identifier='admin', password valid (tanpa tombol pintasan demo) | Berhasil login, terbit token HMAC-SHA256, dan diarahkan ke Dashboard Admin | Masuk Dashboard Admin normal | **Passed** | David Gerard Hutagaol |
| `TC-F4-02` | 27/11/2026 | Minggu 3 | Positif | Login Penghuni Aktif menggunakan Email dan Nomor HP | Login pakai email terdaftar, logout, lalu login ulang pakai No. HP | Keduanya berhasil login dan mengarah ke Dashboard Penghuni dengan data miliknya sendiri | Login via Email maupun No. HP berhasil | **Passed** | David Gerard Hutagaol |
| `TC-F4-03` | 27/11/2026 | Minggu 3 | Negatif | Login dengan field kosong, email tidak dikenal, password salah, atau akun Nonaktif | Password 'wrongpassword' / akun yang sudah keluar | Server menolak dengan HTTP 401 dan pesan error yang jelas; akun nonaktif tidak dapat masuk | Semua percobaan login tidak sah ditolak HTTP 401 | **Passed** | David Gerard Hutagaol |
| `TC-F4-04` | 29/11/2026 | Minggu 4 | Positif | Sesi login persisten 90 hari saat aplikasi ditutup & dibuka kembali | Login penghuni -> tutup penuh aplikasi -> buka kembali | Token dipulihkan dari SharedPreferences, diverifikasi via GET /api/auth/me, pengguna tetap login tanpa login ulang | Sesi tetap aktif setelah tutup & buka aplikasi | **Passed** | Haziq Al Fareza |
| `TC-F4-05` | 29/11/2026 | Minggu 4 | Keamanan | Akses publik GET /api/bootstrap tanpa token login | GET /api/bootstrap tanpa header Authorization | Mengembalikan scope='public', 39 kamar tanpa currentTenantId, 0 tenants, 0 holds, 0 KTP, 0 password | 0 kebocoran data pribadi/KTP/password pada endpoint publik | **Passed** | David Gerard Hutagaol |
| `TC-F4-06` | 29/11/2026 | Minggu 4 | Keamanan | Akses 8 endpoint mutasi sensitif & token Bearer palsu tanpa otorisasi | POST /rooms/vacate, PUT /rooms, /bookings/pay, /invoices/pay, /tenants/reset-password, /email/welcome, /complaints + Bearer palsu | Seluruh 8 endpoint dan token HMAC palsu wajib ditolak dengan HTTP 401 | Semua ditolak HTTP 401 (100% terlindungi RBAC) | **Passed** | David Gerard Hutagaol |
| `TC-F4-07` | 29/11/2026 | Minggu 4 | Keamanan | Pemeriksaan Security Headers HTTP respons backend | Inspeksi header GET /api/health | Terdapat tepat 1 header X-Content-Type-Options: nosniff dan X-Frame-Options: DENY (tanpa duplikasi) | Header nosniff & DENY bersih (diperbaiki via headers.set di commit 58ccc43) | **Passed** | David Gerard Hutagaol |

### F5 — Tagihan Sewa, QR 24 Jam, Denda & Kwitansi (Minggu 4–5)

| ID TC | Tanggal | Minggu | Jenis | Skenario / Test Step | Data Uji | Expected Result | Actual Result | Status | Penguji |
|---|---|---|---|---|---|---|---|---|---|
| `TC-F5-01` | 28/11/2026 | Minggu 4 | Positif | Lihat tagihan sewa otomatis & ubah durasi bayar (1, 3, 6, 12 bulan) | Login penghuni -> Tab Tagihan -> pilih 1, 3, 6, 12 bln | Uang kamar & uang air (Rp35.000 x bln) berubah otomatis; uang admin tetap Rp4.000; tersimpan di DB | Rincian biaya akurat untuk 1/3/6/12 bulan | **Passed** | Henri Santoso Hutasoit |
| `TC-F5-02` | 28/11/2026 | Minggu 4 | Positif | Buat QR Tagihan (berlaku 24 jam) & bayar via Duitku Sandbox | Klik 'Buat QR Tagihan (Berlaku 24 Jam)' -> cek status / sandbox webhook | QR 24 jam tampil, tagihan tetap terlihat, setelah lunas status menjadi Lunas & tagihan periode berikutnya otomatis dibuat | QR 24 jam, pelunasan, & jadwal tagihan berikutnya berjalan normal | **Passed** | Henri Santoso Hutasoit |
| `TC-F5-03` | 28/11/2026 | Minggu 4 | Positif | Dialog konfirmasi '+1 Hr Telat' (pilih Batal vs Ya, Tambahkan) | Klik '+1 Hr Telat' -> klik Batal; ulangi -> klik Ya, Tambahkan | Saat Batal denda tidak berubah; saat Ya, Tambahkan lateDays +1 dan denda bertambah Rp50.000 | Konfirmasi bekerja dengan benar | **Passed** | Henri Santoso Hutasoit |
| `TC-F5-04` | 06/12/2026 | Minggu 5 | Negatif | Evaluasi logika denda ketika memilih durasi 12 bulan (setahun) lalu klik '+1 Hr Telat' | Pilih durasi 12 bln -> klik '+1 Hr Telat' | Penambahan 1 hari telat seharusnya hanya +Rp50.000 (bukan 12 x Rp50.000 = +Rp600.000) | Awal sempat dikali 12 bulan (+Rp600.000/hari); diperbaiki di commit fd362ee | **Failed (Fixed)** | Haziq Al Fareza |
| `TC-F5-05` | 06/12/2026 | Minggu 5 | Regresi | Retest denda per hari (+Rp50.000/hari) pada durasi 12 bln & uji telat 365 hari (1 tahun) | Pilih 12 bln +1 hr telat; uji rumus CostConstants.calculateLateFee(lateDays: 365) | 12 bln +1 hr telat menambah tepat +Rp50.000; telat 365 hari (1 tahun) = 365 x Rp50.000 = Rp18.250.000 | Rumus denda harian konsisten di Frontend, Backend & Unit Test | **Retest Passed** | Henri Santoso Hutasoit |
| `TC-F5-06` | 28/11/2026 | Minggu 4 | Positif | Admin mengirim pengingat tagihan & Penghuni membuka Kwitansi Digital | Admin klik 'Kirim Pengingat'; Penghuni klik riwayat pembayaran lunas | Notifikasi pengingat masuk ke penghuni; kwitansi digital menampilkan referensi gateway, tanggal, & rincian nominal | Pengingat & kwitansi digital berfungsi normal | **Passed** | Henri Santoso Hutasoit |

### F6 — Laporan Keluhan, Foto Kamera/Galeri & Hapus Keluhan (Minggu 4–5)

| ID TC | Tanggal | Minggu | Jenis | Skenario / Test Step | Data Uji | Expected Result | Actual Result | Status | Penguji |
|---|---|---|---|---|---|---|---|---|---|
| `TC-F6-01` | 29/11/2026 | Minggu 4 | Positif | Penghuni melampirkan foto keluhan melalui pilihan Kamera & Galeri | Tab Keluhan -> pilih kategori -> ketuk Ambil Foto (Kamera / Galeri) -> Kirim | Muncul 2 pilihan (Kamera & Galeri), foto tampil sebagai pratinjau, tersimpan di kolom keluhan.foto_data Neon DB | Pilihan Kamera & Galeri berfungsi dan foto tersimpan ke Neon DB | **Passed** | Sutanto Marpaung |
| `TC-F6-02` | 29/11/2026 | Minggu 4 | Positif | Admin melihat foto keluhan penghuni dalam mode Fullscreen Zoom | Login Admin -> Tab Keluhan -> ketuk foto keluhan | Foto keluhan dari penghuni tampil jelas dan bisa diperbesar penuh di dialog tindak lanjut Admin | Foto keluhan tampil sempurna di sisi Admin | **Passed** | Sutanto Marpaung |
| `TC-F6-03` | 29/11/2026 | Minggu 4 | Negatif | Admin ubah status keluhan ke 'Diproses' + catatan lalu tutup & buka ulang app (Temuan awal) | Ubah status 'Air / Kamar Mandi' ke Diproses + catatan -> close & reopen app | Perubahan seharusnya tersimpan permanen di Neon DB dan notifikasi masuk ke penghuni | Awal: PATCH /api/complaints/status HTTP 500 (cast parameter SQL @note/@st); diperbaiki di commit 60be79a | **Failed (Fixed)** | Haziq Al Fareza |
| `TC-F6-04` | 29/11/2026 | Minggu 4 | Regresi | Retest PATCH status & catatan keluhan (non-null & null note) + cek notifikasi penghuni | PATCH status='inProgress' + catatan -> restart app -> refresh akun penghuni | HTTP 200 OK; status & catatan tersimpan permanen setelah restart; notifikasi masuk ke penghuni | Terverifikasi permanen di Neon DB & masuk ke sisi penghuni | **Retest Passed** | Haziq Al Fareza |
| `TC-F6-05` | 06/12/2026 | Minggu 5 | Positif | Penghuni menghapus keluhannya sendiri dari Tab Keluhan | Klik tombol 'Hapus' pada kartu keluhan -> konfirmasi 'Hapus' | POST /api/complaints/delete menghapus baris keluhan & foto_data permanen dari Neon DB | Keluhan terhapus dari tampilan & database Neon | **Passed** | Sutanto Marpaung |
| `TC-F6-06` | 06/12/2026 | Minggu 5 | Keamanan | Penghuni mencoba menghapus keluhan milik penghuni lain atau tanpa login | POST /api/complaints/delete tanpa token / memakai ID keluhan akun lain | Tanpa token ditolak HTTP 401; ID milik penghuni lain ditolak HTTP 404 (cegah IDOR) | Proteksi kepemilikan keluhan lolos uji live & unit test | **Passed** | David Gerard Hutagaol |

### F7 — Pengumuman, Status Baca & Hapus Pengumuman (Minggu 4–5)

| ID TC | Tanggal | Minggu | Jenis | Skenario / Test Step | Data Uji | Expected Result | Actual Result | Status | Penguji |
|---|---|---|---|---|---|---|---|---|---|
| `TC-F7-01` | 28/11/2026 | Minggu 4 | Positif | Admin menerbitkan pengumuman baru ke seluruh penghuni aktif | Isi judul & isi pengumuman -> klik 'Kirim ke Seluruh Penghuni' | Pengumuman tersimpan di tabel pengumuman dan notifikasi dikirim ke semua penghuni aktif | Pengumuman langsung muncul di semua akun penghuni aktif | **Passed** | Sutanto Marpaung |
| `TC-F7-02` | 28/11/2026 | Minggu 4 | Positif | Penghuni membaca pengumuman & menandai 'Sudah Dibaca' | Login penghuni -> Tab Pengumuman -> klik 'Tandai Sudah Dibaca' | Badge berubah dari 'Baru' ke 'Dibaca'; angka pembaca (x/y dibaca) di Admin otomatis bertambah | Status baca tersimpan permanen di tabel pengumuman_dibaca | **Passed** | Sutanto Marpaung |
| `TC-F7-03` | 06/12/2026 | Minggu 5 | Positif | Penghuni menghapus pengumuman dari daftarnya sendiri | Penghuni A klik 'Hapus' pada pengumuman -> konfirmasi | Pengumuman hilang permanen dari daftar Penghuni A (tabel pengumuman_dihapus), tetapi tetap ada untuk Penghuni B & Admin | Isolasi penghapusan per user bekerja akurat di DB & UI | **Passed** | Sutanto Marpaung |
| `TC-F7-04` | 06/12/2026 | Minggu 5 | Positif | Admin menghapus pengumuman secara permanen (global) | Admin klik 'Hapus' pada kartu 'Pengumuman Terkirim' -> konfirmasi | DELETE FROM pengumuman menghapus pengumuman beserta relasi baca/hapus (CASCADE) untuk semua pengguna | Pengumuman terhapus permanen di Neon DB untuk semua sisi | **Passed** | Sutanto Marpaung |
| `TC-F7-05` | 06/12/2026 | Minggu 5 | Keamanan | Akses endpoint hapus pengumuman tanpa login / ID palsu | POST /api/announcements/delete tanpa token & dengan ID palsu | Tanpa token ditolak HTTP 401; ID tidak ditemukan mengembalikan HTTP 404 | Validasi autentikasi & error handling bekerja akurat | **Passed** | David Gerard Hutagaol |

### F8 — Manajemen Penghuni, 39 Kamar & Privasi KTP (Minggu 4–5)

| ID TC | Tanggal | Minggu | Jenis | Skenario / Test Step | Data Uji | Expected Result | Actual Result | Status | Penguji |
|---|---|---|---|---|---|---|---|---|---|
| `TC-F8-01` | 28/11/2026 | Minggu 4 | Positif | Filter penghuni 'Semua', 'Aktif', 'Nonaktif' & urutan nonaktif di bawah | Buka Tab Penghuni Admin -> uji semua filter pill | Jumlah filter akurat; pada 'Semua' penghuni aktif selalu di atas dan nonaktif di bawah | Filter & pengurutan tampil sesuai spesifikasi | **Passed** | Haziq Al Fareza |
| `TC-F8-02` | 28/11/2026 | Minggu 4 | Positif | Admin melihat/zoom KTP, edit data penghuni aktif, & reset kata sandi | Buka detail penghuni aktif -> zoom KTP -> edit nama -> reset sandi | Foto KTP dapat di-zoom; perubahan biodata & hash password baru tersimpan di Neon DB | Edit biodata & reset sandi berhasil tersinkron | **Passed** | Haziq Al Fareza |
| `TC-F8-03` | 06/12/2026 | Minggu 5 | Negatif | Validasi ketat form Tambah & Edit Penghuni Admin (HP, Email, NIK) | Input HP < 11 digit / email invalid / NIK < 16 digit di dialog Admin | Dialog menampilkan SnackBar merah & backend menolak dengan HTTP 400 | Validasi Admin sama ketatnya dengan form pemesanan | **Passed** | Haziq Al Fareza |
| `TC-F8-04` | 28/11/2026 | Minggu 4 | Positif | Admin mengelola tarif, lantai, tipe, & fasilitas 39 kamar | Tab Daftar Kamar -> edit tarif/fasilitas -> simpan | Perubahan tersimpan ke Neon DB dan langsung tampil di halaman Beranda publik | Manajemen 39 kamar berjalan akurat | **Passed** | Henri Santoso Hutasoit |
| `TC-F8-05` | 06/12/2026 | Minggu 5 | Positif | Kosongkan Kamar -> Anonimisasi PII, Hapus Foto KTP, & Jaga Riwayat Keuangan | Klik 'Kosongkan Kamar' pada penghuni aktif -> cek DB & tampilan detail nonaktif | Kamar kembali Kosong; ktp_data=NULL; NIK/email/HP/alamat/ortu dihapus ('-'); nama, kamar lama, & riwayat pembayaran tetap utuh | 3 akun nonaktif di Neon DB terverifikasi ktpImg=False & PII terhapus (commit 483920a) | **Passed** | Haziq Al Fareza |
| `TC-F8-06` | 06/12/2026 | Minggu 5 | Positif | Mantan penghuni (Nonaktif) mendaftar ulang pakai Email & No. HP yang sama | Daftar kamar baru pakai email/HP akun yang sudah dikosongkan (haziqalfareza11@gmail.com) | Pendaftaran ulang berhasil tanpa konflik Primary Key UUID maupun UNIQUE email/HP | Pendaftaran ulang sukses & dapat login dengan password baru | **Passed** | Haziq Al Fareza |
| `TC-F8-07` | 08/12/2026 | Minggu 5 | Positif | Pembersihan total Kamar Uji (UJI-1) & seluruh data terkaitnya di Neon DB | Hapus kamar UJI-1, 1 akun/penghuni, 2 tagihan, 2 pembayaran, 1 keluhan, & 17 notifikasi UJI-1 | Database bersih total dari UJI-1 (0 sisa); 39 kamar asli (1–39) & penghuni lain tetap utuh | Terverifikasi lewat API live: 0 data UJI-1 tersisa, 39 kamar utuh | **Passed** | Haziq Al Fareza |

### F9 — Cloud Deployment, APK Release & Automated Tests (Minggu 4–5)

| ID TC | Tanggal | Minggu | Jenis | Skenario / Test Step | Data Uji | Expected Result | Actual Result | Status | Penguji |
|---|---|---|---|---|---|---|---|---|---|
| `TC-F9-01` | 28/11/2026 | Minggu 4 | Positif | Verifikasi live Render Static Web & Render Docker API + Neon DB | Akses https://estopa-kos.onrender.com & GET /api/health | Web merespons HTTP 200 OK; API merespons status='ok', database='neondb', 39 kamar | Web & API live 24 jam di Render + Neon Singapore | **Passed** | David Gerard Hutagaol |
| `TC-F9-02` | 06/12/2026 | Minggu 5 | Automated | Static Code Analysis seluruh source code backend, Flutter, & test | Jalankan: dart analyze backend lib test | 0 error, 0 warning, 0 info ('No issues found!') | No issues found! (0 issue) | **Passed** | David Gerard Hutagaol |
| `TC-F9-03` | 06/12/2026 | Minggu 5 | Automated | Automated Unit & Widget Testing (18 kasus uji otomatis) | Jalankan: flutter test (test/widget_test.dart) | Seluruh 18 unit & widget tests lulus 100% (rumus denda, hash, hold 20m, sticky header, kamera/galeri, sesi 90 hari, validasi, hapus, anonimisasi) | 18/18 All tests passed! | **Passed** | David Gerard Hutagaol |
| `TC-F9-04` | 06/12/2026 | Minggu 5 | Positif | Build & Rilis Final Aplikasi Android (app-estopakos.apk) & Web (web_dist) | flutter build web --release & flutter build apk --release | Web build sukses & sinkron ke Render; app-estopakos.apk (52,6 MB) dengan ikon EK ter-build tanpa error | Web live & app-estopakos.apk (52,6 MB) siap install | **Passed** | Haziq Al Fareza |
| `TC-F9-05` | 06/12/2026 | Minggu 5 | Keamanan | Suite Pengujian Live Akhir di Render (Keamanan + Sandbox + Validasi + Email) | Jalankan 4 skrip verifikasi otomatis terhadap https://estopakos-app.onrender.com | 9/9 cek keamanan + 4/4 cek Duitku Sandbox + 6/6 cek validasi/delete + cek Email HTTPS semua PASS | 19/19 uji live + Email HTTPS lulus 100% | **Passed** | David Gerard Hutagaol |
