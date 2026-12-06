# LAPORAN AKHIR PROJECT

## SISTEM INFORMASI MANAJEMEN ESTOPA KOS BERBASIS MOBILE DAN WEB DENGAN INTEGRASI PAYMENT GATEWAY QRIS

**Diajukan untuk Memenuhi Tugas Akhir Mata Kuliah Rekayasa Perangkat Lunak**

---

**Program Studi:** D-4 Teknologi Rekayasa Perangkat Lunak (TRPL)  
**Jurusan:** Teknik Komputer dan Informatika  
**Institusi:** Politeknik Negeri Medan  
**Dosen Pengampu:** Cut Try Utari, S.T., M.Kom.  
**Tanggal:** Desember 2026

### Disusun Oleh (Tim Scrum Estopa Kos):

| No | Nama Mahasiswa | NIM | Peran Scrum |
|---:|---|---|---|
| 1 | David Gerard Hutagaol | 2405181047 | Scrum Master (Ketua) |
| 2 | Haziq Al Fareza | 2405181057 | Product Owner |
| 3 | Henri Santoso Hutasoit | 2405181072 | Developer (Tagihan, Keuangan & Scheduler) |
| 4 | Andrew Choky Tuani Simanjuntak | *(isi NIM)* | Developer (Pemesanan & Pembayaran) |
| 5 | Sutanto Marpaung | 2405181117 | Developer (Kamar, Penghuni, Keluhan & Pengumuman) |

---

## KATA PENGANTAR

Puji syukur ke hadirat Tuhan Yang Maha Esa atas rahmat dan karunia-Nya sehingga laporan akhir project mata kuliah Rekayasa Perangkat Lunak dengan judul **"Sistem Informasi Manajemen Estopa Kos Berbasis Mobile dan Web dengan Integrasi Payment Gateway QRIS"** dapat diselesaikan tepat waktu.

Laporan ini mendokumentasikan seluruh proses analisis kebutuhan, perancangan arsitektur dan basis data, implementasi aplikasi lintas platform (*Android* dan *Web*), integrasi *cloud database*, *payment gateway* QRIS, pengiriman email otomatis, pengujian (*Black Box Testing*, *Automated Testing*, dan *Security Testing*), hingga perbaikan berdasarkan masukan dosen pengampu.

Kami mengucapkan terima kasih sebesar-besarnya kepada Ibu **Cut Try Utari, S.T., M.Kom.** selaku dosen pengampu mata kuliah Rekayasa Perangkat Lunak atas bimbingan, arahan, serta masukan konstruktif sepanjang 5 minggu pelaksanaan project, serta kepada pemilik dan penghuni **Estopa Kos** (Jl. Sei Padang, Medan Baru) yang telah bersedia menjadi narasumber dan objek studi kasus.

Kami menyadari laporan dan aplikasi ini masih memiliki ruang untuk pengembangan lebih lanjut. Kritik dan saran yang membangun sangat kami harapkan demi penyempurnaan sistem di masa mendatang.

Medan, 6 Desember 2026  
**Tim Estopa Kos**

---

## DAFTAR ISI

- **KATA PENGANTAR**
- **BAB I — PENDAHULUAN**
  - 1.1 Latar Belakang
  - 1.2 Rumusan Masalah
  - 1.3 Tujuan dan Manfaat Project
  - 1.4 Ruang Lingkup dan Batasan Sistem
- **BAB II — ANALISIS DAN PERANCANGAN SISTEM**
  - 2.1 Arsitektur dan Teknologi yang Digunakan
  - 2.2 Analisis Kebutuhan Sistem
  - 2.3 Perancangan UML
  - 2.4 Perancangan Basis Data (ERD dan Skema 14 Tabel UUID/RBAC)
  - 2.5 Perancangan Antarmuka (UI/UX) dan Endpoint REST API
  - 2.6 Timeline Pelaksanaan dan Pembagian Tugas Tim
- **BAB III — IMPLEMENTASI DAN PENGUJIAN SISTEM**
  - 3.1 Lingkungan Pengembangan dan Deployment Cloud
  - 3.2 Implementasi Fitur dan Antarmuka Aplikasi
  - 3.3 Implementasi Keamanan dan Perlindungan Data Pribadi
  - 3.4 Pengujian Sistem
    - 3.4.1 Black Box Testing
    - 3.4.2 Automated Testing dan Pengujian Keamanan Live
  - 3.5 Daftar Perbaikan dan Revisi Sistem
- **BAB IV — PENUTUP**
  - 4.1 Kesimpulan
  - 4.2 Saran dan Pengembangan Selanjutnya
- **DAFTAR PUSTAKA**
- **LAMPIRAN A — PANDUAN PENGGUNA (USER MANUAL)**
- **LAMPIRAN B — DOKUMENTASI TEKNIS DAN KONFIGURASI**
- **LAMPIRAN C — TAUTAN ARTEFAK DAN BUKTI PENDUKUNG**

---

# BAB I — PENDAHULUAN

## 1.1 Latar Belakang

**Estopa Kos** merupakan usaha penyediaan kamar kos yang berlokasi di Jl. Sei Padang, Kecamatan Medan Baru, Kota Medan, dengan kapasitas **39 kamar** yang tersebar pada **4 lantai** (Lantai 1–2 untuk Putri dan Lantai 3–4 untuk Putra). Berdasarkan hasil wawancara langsung dengan pemilik kos dan tiga orang penghuni pada **7 November 2026**, seluruh operasional kos sebelumnya masih dijalankan secara manual melalui aplikasi percakapan (*chat*) dan pencatatan kertas.

Pengelolaan manual tersebut menimbulkan sejumlah permasalahan operasional yang berulang setiap bulan, sebagaimana dirangkum pada Tabel 1.1.

**Tabel 1.1 Permasalahan Pengelolaan Manual Estopa Kos**

| No | Permasalahan | Dampak Operasional |
|---:|---|---|
| 1 | Penagihan sewa sering terlambat dan bergantung pada pengingat manual | Pemasukan tidak tepat waktu; pemilik harus menagih berulang kali |
| 2 | Penghuni berulang kali menanyakan nomor rekening saat akan membayar | Proses pembayaran tidak efisien dan rawan salah transfer |
| 3 | Bukti transfer dan catatan pemasukan tersebar di riwayat percakapan | Rekapitulasi keuangan sulit diaudit dan rawan terlewat |
| 4 | Data identitas penghuni dan fotokopi KTP disimpan di kertas serta pernah hilang | Risiko kebocoran dan kehilangan dokumen identitas penting |
| 5 | Informasi kamar kosong tidak terbuka (~10 calon penghuni bertanya per minggu) | Pemilik harus menjawab pertanyaan berulang; calon penghuni sulit membandingkan kamar |
| 6 | Laporan keluhan kerusakan fasilitas tidak memiliki alur status | Penghuni tidak mengetahui apakah keluhannya sudah diproses atau selesai |
| 7 | Pengumuman kos dikirim lewat chat dan sering tenggelam | Informasi penting tidak terbaca oleh seluruh penghuni |
| 8 | Tagihan biaya air bulanan (Rp35.000/bulan) tidak selalu ikut dibayarkan | Pengelola kos harus menanggung selisih biaya air |

Untuk menjawab permasalahan tersebut, dibangunlah **Sistem Informasi Manajemen Estopa Kos** berbasis **Mobile (Android)** dan **Web** yang terintegrasi dengan basis data *cloud* **PostgreSQL (Neon)**, *payment gateway* **QRIS (Duitku)**, serta layanan notifikasi dan email otomatis.

## 1.2 Rumusan Masalah

Berdasarkan latar belakang di atas, rumusan masalah pada project ini adalah:

1. Bagaimana merancang dan membangun sistem manajemen kos lintas platform (*Android* dan *Web*) yang menyediakan informasi ketersediaan kamar secara terbuka, pemesanan kamar daring (*online*) dengan mekanisme tahan kamar (*hold*) 20 menit, dan aktivasi akun penghuni otomatis?
2. Bagaimana mengintegrasikan pembayaran sewa awal maupun tagihan bulanan secara otomatis melalui *payment gateway* QRIS beserta perhitungan biaya air, biaya transaksi, dan denda keterlambatan Rp50.000/hari?
3. Bagaimana menyediakan pengelolaan keluhan berbasis foto (kamera/galeri), pengumuman dengan pelacakan status baca, serta perlindungan keamanan dan privasi data pribadi (termasuk penghapusan foto KTP otomatis saat penghuni keluar)?

## 1.3 Tujuan dan Manfaat Project

**Tujuan project** ini adalah menghasilkan aplikasi fungsional Estopa Kos yang aktif secara *online* (*cloud*) dan terverifikasi melalui pengujian terstruktur, dengan indikator keberhasilan pada Tabel 1.2.

**Tabel 1.2 Tujuan dan Indikator Keberhasilan Sistem**

| No | Tujuan | Indikator Keberhasilan |
|---:|---|---|
| 1 | Penagihan sewa tertib dan transparan | Tagihan terbit otomatis untuk seluruh penghuni aktif lengkap dengan rincian kamar, air (Rp35.000/bln), admin (Rp4.000), dan denda (Rp50.000/hari) |
| 2 | Pembayaran tercatat otomatis | Seluruh transaksi melalui *payment gateway* tercatat otomatis pada riwayat pembayaran dan kwitansi digital tanpa input manual |
| 3 | Ketersediaan kamar transparan | Pengunjung dapat melihat 39 kamar, memfilter berdasarkan lantai/tipe/harga, melihat denah visual 4 lantai, dan memesan tanpa harus bertanya ke pemilik |
| 4 | Data identitas terpusat, aman, dan patuh privasi | Data KTP hanya dapat diakses Admin saat penghuni aktif; otomatis terhapus/teranonimisasi saat kamar dikosongkan agar email & No. HP dapat digunakan kembali |
| 5 | Komunikasi keluhan dan pengumuman terpantau | Setiap keluhan memiliki bukti foto, status progres (*Masuk → Diproses → Selesai*), dan catatan Admin; setiap pengumuman memiliki status baca |

**Manfaat project:**
- **Bagi Pemilik/Admin Kos:** Mempermudah pemantauan okupansi 39 kamar, penagihan, pencatatan pemasukan, penanganan keluhan, serta menjaga keamanan arsip penghuni.
- **Bagi Penghuni Kos:** Memperoleh kejelasan nominal tagihan, kemudahan pembayaran QRIS, bukti kwitansi digital, pelaporan kerusakan berfoto, serta notifikasi pengumuman real-time.
- **Bagi Calon Penghuni:** Dapat mengecek kamar kosong, melihat foto asli dan fasilitas kamar, serta memesan langsung dari mana saja tanpa harus datang ke lokasi terlebih dahulu.

## 1.4 Ruang Lingkup dan Batasan Sistem

**Ruang Lingkup (Fitur yang Dikerjakan):**
1. Pengelolaan 1 properti kos (**Estopa Kos**, 39 kamar, 4 lantai).
2. Tiga peran pengguna berbasis *Role-Based Access Control* (RBAC): **Calon Penghuni (Publik)**, **Penghuni Aktif**, dan **Admin (Pemilik/Pengelola)**.
3. Enam modul fungsional utama (FR-01 s.d. FR-29): Info Kamar & Pemesanan Online, Pembayaran QRIS & Pencatatan Keuangan, Tagihan & Pengingat, Manajemen Penghuni & Kamar, Laporan Keluhan Berfoto, serta Pengumuman & Notifikasi.
4. Aplikasi lintas platform (**Android APK `app-estopakos.apk`** dan **Website Publik `https://estopa-kos.onrender.com`**) yang terhubung ke satu *backend API* dan satu basis data *cloud* PostgreSQL.
5. Pengiriman email bukti pembayaran lunas & info login otomatis melalui HTTPS (*Google Apps Script Gmail*).

**Batasan Sistem (Tidak Dikerjakan pada Versi Ini):**
1. Integrasi *payment gateway* Duitku berjalan pada mode **Sandbox (`DS38707`)** sambil menunggu proses persetujuan verifikasi KYC *Production* dari pihak Duitku dan bank penyelenggara QRIS. Arsitektur kode sudah siap berpindah ke *Production* cukup melalui perubahan *environment variable* tanpa membongkar kode program.
2. Tidak menangani pembayaran tunai otomatis, *refund* otomatis, pembayaran cicilan, multi-kos, pengelolaan karyawan, maupun integrasi perangkat IoT/kunci pintar fisik.
3. Penghuni tidak memiliki fitur lupa kata sandi mandiri; pemulihan kata sandi dilakukan melalui fitur *Reset Kata Sandi* oleh Admin untuk keamanan operasional.

---

# BAB II — ANALISIS DAN PERANCANGAN SISTEM

## 2.1 Arsitektur dan Teknologi yang Digunakan

Sistem Estopa Kos menerapkan arsitektur **Client-Server 3-Tier** dengan komunikasi **REST API (JSON over HTTPS)** sehingga aplikasi Android dan Website berbagi satu sumber data (*single source of truth*) secara *real-time*.

```
[Aplikasi Flutter Android / Web]
        │  HTTPS REST API + Bearer Token (HMAC-SHA256)
        ▼
[Backend Dart HTTP Server — Render Cloud (Docker)]
   ├──► [Neon Cloud PostgreSQL (Singapore, SSL)]  (14 Tabel UUID & RBAC)
   ├──► [Duitku Payment Gateway API v2 (Sandbox)] (Inquiry, Status, Callback MD5)
   └──► [Google Apps Script HTTPS Webhook :443]   (Email Konfirmasi Gmail Asli)
```

**Tabel 2.1 Daftar Teknologi yang Digunakan**

| Lapisan | Teknologi | Peran dalam Sistem |
|---|---|---|
| Frontend Mobile & Web | **Flutter (Dart)** | Satu basis kode untuk membangun aplikasi Android (`.apk`) dan Web SPA (*Cream Mocha UI*) |
| State & Storage Lokal | `ChangeNotifier`, `shared_preferences`, `image_picker` | Manajemen state reaktif, penyimpanan sesi login persisten 90 hari, dan pengambilan foto Kamera/Galeri |
| Backend REST API | **Dart (`dart:io` `HttpServer`)** | Server HTTP ringan dikompilasi *native* di dalam container **Docker** |
| Basis Data Cloud | **PostgreSQL (Neon Lakebase — Region Singapore)** | Penyimpanan relasional 14 tabel dengan kunci utama **UUID**, constraint integritas, dan koneksi SSL |
| Cloud Hosting | **Render.com** | Hosting Backend API (`estopakos-app.onrender.com`) dan Static Web (`estopa-kos.onrender.com`) terhubung *auto-deploy* ke GitHub |
| Payment Gateway | **Duitku.com API v2** | Pembuatan transaksi QRIS, pengecekan status pembayaran, dan verifikasi callback webhook MD5 |
| Layanan Email | **Google Apps Script Web App (HTTPS :443)** + *fallback* Brevo/SMTP | Mengirim email bukti pembayaran dan info akun langsung dari Gmail pengelola melewati pembatasan port SMTP 587 pada hosting gratis |

## 2.2 Analisis Kebutuhan Sistem

### A. Kebutuhan Fungsional (FR-01 s.d. FR-29 & Penyempurnaan)

**Tabel 2.2 Ringkasan Kebutuhan Fungsional Sistem**

| Kode | Modul | Deskripsi Kebutuhan Fungsional |
|---|---|---|
| FR-01 – FR-07 | Tagihan & Pengingat | Penerbitan tagihan otomatis di akhir masa sewa, pilihan durasi bayar (1, 3, 6, 12 bulan), pembuatan QR tagihan berlaku 24 jam, perhitungan denda keterlambatan **Rp50.000/hari**, serta pengingat terjadwal (H-3, H-2, H-1, jatuh tempo, terlambat). |
| FR-08 – FR-11 | Pembayaran & Keuangan | Pelunasan otomatis melalui callback/status *payment gateway* (idempoten terhadap webhook ganda), pencatatan riwayat pembayaran, tampilan kwitansi digital, dan rekap dana masuk bagi Admin. |
| FR-12 – FR-17 | Info Kamar & Pemesanan | Daftar 39 kamar & denah visual 4 lantai tanpa login, filter lantai/tipe/status/harga, header beranda tetap (*sticky*), formulir pemesanan dengan validasi ketat (HP 11–13 digit, Email `@` + domain valid, NIK tepat 16 digit), unggah foto KTP + persetujuan privasi, tahan kamar (*hold*) 20 menit anti *double-booking*, penghapusan otomatis bila kedaluwarsa, aktivasi akun otomatis + email + notifikasi Admin saat lunas. |
| FR-18 – FR-22 | Penghuni & Kamar | Manajemen 39 kamar oleh Admin, filter penghuni *Aktif/Nonaktif*, lihat/perbesar foto KTP, tambah & edit data penghuni, reset kata sandi, serta pengosongan kamar yang menonaktifkan akun sekaligus **menghapus foto KTP & data pribadi sensitif** sambil menjaga riwayat keuangan dan membebaskan email/No. HP untuk pendaftaran ulang. |
| FR-23 – FR-25 | Laporan Keluhan | Penghuni membuat keluhan dengan foto bukti dari **Kamera** atau **Galeri**, menghapus keluhannya sendiri, memantau progres (*Masuk → Diproses → Selesai*) beserta tanggapan Admin; Admin melihat foto *fullscreen* dan memperbarui status/catatan keluhan. |
| FR-26 – FR-28 | Pengumuman | Admin menerbitkan dan **menghapus pengumuman** secara permanen serta memantau rasio baca; penghuni menerima notifikasi, menandai *Sudah Dibaca*, dan dapat **menghapus pengumuman** dari daftarnya sendiri. |
| FR-29 | Autentikasi & RBAC | Login menggunakan username/email/No. HP dan kata sandi ter-hash, sesi persisten 90 hari menggunakan token bertanda tangan HMAC-SHA256, dan pembatasan akses sesuai peran. |

### B. Kebutuhan Non-Fungsional (NFR)

1. **NFR-01 (Ketersediaan & Aksesibilitas):** Dapat diakses melalui Android maupun browser Web selama 24 jam melalui *cloud* Render dan Neon tanpa ketergantungan server lokal.
2. **NFR-02 (Keamanan Kredensial):** Kata sandi disimpan dalam bentuk *hash* (`sha256$...`), tidak pernah dikirim balik dalam respons API, dan autentikasi sesi menggunakan token bertanda tangan **HMAC-SHA256**.
3. **NFR-03 (Pembatasan Akses Data Sensitif):** Endpoint publik `/api/bootstrap` hanya mengembalikan data kamar (0 data penghuni, 0 KTP, 0 transaksi). Seluruh mutasi sensitif dikunci dengan pemeriksaan peran (`401 Unauthorized` / `403 Forbidden`).
4. **NFR-04 (Privasi & Minimalisasi Data — UU PDP):** Dokumen KTP memerlukan persetujuan eksplisit saat pendaftaran, terhapus otomatis jika pembayaran melewati 20 menit, dan terhapus/teranonimisasi permanen saat penghuni keluar (*Kosongkan Kamar*).
5. **NFR-05 (Integritas Transaksi):** Nominal transaksi Duitku selalu diambil dari basis data server (*server-authoritative*), bukan dari input *client*, serta tahan terhadap webhook ganda melalui tabel `webhook_terproses`.
6. **NFR-06 (Keamanan HTTP & Anti-Brute-Force):** Penerapan *rate limiting* pada login dan inquiry pembayaran, batas ukuran payload, serta *security headers* (`X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer`, `Cache-Control: no-store`).
7. **NFR-07 (Integritas Riwayat Keuangan):** Riwayat tagihan lunas dan pembayaran dipertahankan melalui relasi `ON DELETE RESTRICT` meskipun penghuni telah keluar.

## 2.3 Perancangan UML

### A. Use Case Diagram

```mermaid
flowchart LR
    Guest([Calon Penghuni / Publik])
    Tenant([Penghuni Aktif])
    Admin([Admin / Pemilik Kos])
    PG([Duitku Payment Gateway])

    Guest --> UC1[Lihat & Filter 39 Kamar + Denah]
    Guest --> UC2[Pesan Kamar & Unggah KTP]
    Guest --> UC3[Bayar QRIS Hold 20 Menit]
    UC3 <--> PG

    Tenant --> UC4[Login & Sesi Persisten 90 Hari]
    Tenant --> UC5[Lihat Tagihan, Pilih Durasi & Bayar QRIS 24 Jam]
    Tenant --> UC6[Kirim & Hapus Keluhan Berfoto]
    Tenant --> UC7[Baca & Hapus Pengumuman]
    UC5 <--> PG

    Admin --> UC4
    Admin --> UC8[Kelola 39 Kamar & Tarif]
    Admin --> UC9[Kelola Penghuni, Lihat KTP, Reset Sandi & Kosongkan Kamar]
    Admin --> UC10[Pantau Tagihan, Rekap Keuangan & Kirim Pengingat]
    Admin --> UC11[Tindak Lanjuti Keluhan & Beri Catatan]
    Admin --> UC12[Buat & Hapus Pengumuman Global]
```

### B. Activity Diagram Alur Pemesanan dan Aktivasi Akun

```mermaid
flowchart TD
    A([Mulai]) --> B[Calon Penghuni Pilih Kamar Kosong]
    B --> C[Isi Form Biodata + Validasi HP/Email/NIK + Foto KTP + Centang Privasi]
    C --> D{Valid & Kamar Tersedia di DB?}
    D -- Tidak --> E[Tampilkan Pesan Error di Form]
    E --> C
    D -- Ya --> F[Tahan Kamar 20 Menit & Buat QRIS Duitku]
    F --> G{Pembayaran Lunas <= 20 Menit?}
    G -- Kedaluwarsa --> H[Kamar Kembali Kosong & Hapus Data Sementara/KTP]
    H --> Z([Selesai])
    G -- Lunas via Webhook/Status --> I[Verifikasi Signature MD5 & Cek Idempotensi]
    I --> J[Kamar Terisi, Akun Aktif, Catat Pembayaran, Buat Tagihan Berikutnya]
    J --> K[Kirim Email Bukti & Info Login via HTTPS + Notif Admin]
    K --> L[Penghuni Langsung Auto-Login ke Dashboard]
    L --> Z
```

### C. Sequence Diagram Pembayaran dan Callback Webhook Duitku

```mermaid
sequenceDiagram
    actor User as Calon Penghuni
    participant App as Flutter App/Web
    participant API as Backend Dart API
    participant DB as Neon PostgreSQL
    participant PG as Duitku Gateway
    participant Mail as Gmail HTTPS Webhook

    User->>App: Submit Form Pemesanan
    App->>API: POST /api/bookings
    API->>DB: Validasi HP/Email/NIK, Lock Kamar (ditahan 20m)
    DB-->>API: Hold UUID Tersimpan
    API-->>App: 200 OK (holdId)
    App->>API: POST /api/payment/duitku/inquiry
    API->>DB: Ambil Nominal Resmi (Server-Authoritative)
    API->>PG: POST /v2/inquiry (MD5 Signature)
    PG-->>API: paymentUrl, qrString, reference
    API-->>App: Tampilkan QRIS & Countdown 20 Menit
    PG->>API: POST /api/payment/duitku/callback (resultCode=00, signature)
    API->>API: Verifikasi MD5 Signature
    API->>DB: Transaksi Idempoten (aktif=TRUE, kamar=terisi, tagihan baru)
    API->>Mail: POST Email Konfirmasi & Info Login (:443)
    Mail-->>User: Email Masuk ke Inbox Gmail
    API-->>App: Status Lunas + Email Delivery OK -> Auto-Login
```

## 2.4 Perancangan Basis Data (ERD dan Skema 14 Tabel UUID/RBAC)

Seluruh skema basis data pada Neon PostgreSQL menggunakan tipe kunci utama **`UUID`** dengan pemisahan identitas autentikasi (`akun` + `peran_akun`) dari profil penghuni (`penghuni`) sesuai prinsip normalisasi dan RBAC.

```mermaid
erDiagram
    AKUN ||--o{ PERAN_AKUN : "memiliki peran"
    AKUN ||--o| PENGHUNI : "profil penghuni"
    AKUN ||--o{ NOTIFIKASI : "menerima"
    AKUN ||--o{ RIWAYAT_RESET_SANDI : "audit reset"
    KAMAR ||--o{ PEMESANAN : "ditahan sementara"
    KAMAR ||--o| PENGHUNI : "ditempati"
    PENGHUNI ||--o{ PEMESANAN : "memesan"
    PENGHUNI ||--o{ TAGIHAN : "ditagih"
    PENGHUNI ||--o{ PEMBAYARAN : "membayar"
    PENGHUNI ||--o{ KELUHAN : "melaporkan"
    PENGHUNI ||--o{ PENGUMUMAN_DIBACA : "membaca"
    PENGHUNI ||--o{ PENGUMUMAN_DIHAPUS : "menghapus tampilan"
    PENGUMUMAN ||--o{ PENGUMUMAN_DIBACA : "dibaca oleh"
    PENGUMUMAN ||--o{ PENGUMUMAN_DIHAPUS : "disembunyikan oleh"
    TAGIHAN ||--o{ PEMBAYARAN : "dilunasi oleh"
    PEMESANAN ||--o{ PEMBAYARAN : "dilunasi oleh"
```

**Tabel 2.3 Daftar 14 Tabel Basis Data Neon PostgreSQL (`backend/db.dart`)**

| No | Nama Tabel | Primary Key | Fungsi Utama |
|---:|---|---|---|
| 1 | `akun` | `id (UUID)` | Menyimpan email unik, no. HP unik, `password_hash`, dan status `aktif` (dianonimkan saat keluar) |
| 2 | `peran_akun` | `id (UUID)` | Pemetaan RBAC peran `admin` / `penghuni` per akun |
| 3 | `riwayat_reset_sandi` | `id (UUID)` | Jejak audit setiap kali Admin mereset kata sandi penghuni |
| 4 | `kamar` | `id (UUID)` | Data 39 kamar (nomor, lantai 1–4, tipe putra/putri, tarif, fasilitas JSONB, foto, status, `ditahan_sampai`) |
| 5 | `penghuni` | `id (UUID)` | Profil penghuni, alamat, kontak orang tua, NIK, `ktp_data` (dihapus saat keluar), periode sewa, status |
| 6 | `pemesanan` | `id (UUID)` | Catatan *booking hold* 20 menit dengan indeks unik anti *double-booking* per kamar |
| 7 | `tagihan` | `id (UUID)` | Tagihan sewa rutin lengkap dengan `CHECK` integritas total = kamar + air + admin + denda |
| 8 | `pembayaran` | `id (UUID)` | Pencatatan transaksi masuk, kode order gateway, dan `qr_code_url` (`ON DELETE RESTRICT`) |
| 9 | `keluhan` | `id (UUID)` | Laporan keluhan penghuni, `foto_data` base64, status (`diajukan`/`diproses`/`selesai`), dan `catatan_admin` |
| 10 | `pengumuman` | `id (UUID)` | Pengumuman resmi dari Admin kepada seluruh penghuni aktif |
| 11 | `pengumuman_dibaca` | `id (UUID)` | Pelacakan unik (`pengumuman_id`, `penghuni_id`) status sudah dibaca |
| 12 | `pengumuman_dihapus` | `id (UUID)` | Penanda pengumuman yang dihapus pada tampilan masing-masing penghuni tanpa mengganggu penghuni lain |
| 13 | `notifikasi` | `id (UUID)` | Notifikasi sistem dan email per akun |
| 14 | `webhook_terproses` | `kunci_webhook` | Kunci idempotensi agar callback payment gateway ganda tidak pernah memproses transaksi dua kali |

## 2.5 Perancangan Antarmuka (UI/UX) dan Endpoint REST API

### A. Konsep Antarmuka (UI/UX)
Antarmuka dirancang dengan palet **Cream Mocha** (latar krem hangat `#F8F4EE`, aksen cokelat mocha `#8D5836`, teks gelap kontras tinggi, dan *badge* status semantik hijau/kuning/merah) agar bersih, modern, dan nyaman dipakai di layar ponsel maupun desktop. Pada halaman Beranda publik, bagian header (logo/judul, pencarian, filter status/urutan/denah, dan banner info kamar kosong) dibuat **tetap (*sticky*)** sehingga hanya daftar kartu kamar yang menggulir.

### B. Ringkasan Kontrak Endpoint REST API

**Tabel 2.4 Daftar Endpoint REST API Utama (`backend/server.dart`)**

| Metode | Endpoint | Akses | Fungsi |
|---|---|---|---|
| `GET` | `/api/health` | Publik | Cek kesehatan server, koneksi database, dan jumlah kamar |
| `GET` | `/api/bootstrap` | Publik / Auth | Muat data ter-scope: publik (hanya kamar), penghuni (data miliknya), atau admin (semua data tanpa password hash) |
| `POST` | `/api/auth/login` | Publik (Rate-Limited) | Autentikasi & penerbitan token sesi HMAC-SHA256 berlaku 90 hari |
| `GET` | `/api/auth/me` | Auth | Validasi & perpanjangan otomatis sesi token 90 hari |
| `POST` | `/api/bookings` | Publik | Validasi biodata & tahan kamar 20 menit |
| `POST` | `/api/bookings/expire` | Publik / Admin | Lepas kamar & bersihkan data bila lewat 20 menit |
| `POST` | `/api/payment/duitku/inquiry` | Publik / Auth | Buat transaksi QRIS Duitku dengan nominal resmi dari DB |
| `POST` | `/api/payment/duitku/status` | Publik | Cek status pembayaran ke API Duitku & pelunasan otomatis |
| `POST` | `/api/payment/duitku/callback` | Duitku Server | Terima callback webhook resmi dengan verifikasi signature MD5 |
| `POST` | `/api/payment/duitku/sandbox-webhook` | Khusus Sandbox | Simulasi callback bertanda tangan MD5 resmi (otomatis `403` saat Production) |
| `POST` | `/api/invoices/months`, `/qr`, `/simulate-late` | Auth (Owner/Admin) | Ubah durasi tagihan, buat QR 24 jam, simulasi keterlambatan (+Rp50.000/hari) |
| `POST` | `/api/invoices/pay`, `/bookings/pay`, `/reminders/trigger` | Admin Only | Konfirmasi lunas manual & kirim pengingat tagihan terjadwal |
| `PUT` | `/api/rooms` & `POST /api/rooms/vacate` | Admin Only | Edit data kamar; kosongkan kamar + anonimisasi PII & hapus foto KTP |
| `POST` / `PUT` | `/api/tenants` & `/tenants/reset-password` | Admin Only | Tambah/edit penghuni tervalidasi & reset kata sandi |
| `POST` / `PATCH` | `/api/complaints`, `/status`, `/delete` | Auth / Admin | Buat keluhan berfoto, update status/catatan (Admin), hapus keluhan (Owner/Admin) |
| `POST` | `/api/announcements`, `/read`, `/delete` | Auth / Admin | Buat pengumuman (Admin), tandai dibaca, hapus global (Admin) atau hapus pribadi (Penghuni) |

## 2.6 Timeline Pelaksanaan dan Pembagian Tugas Tim

Pengembangan dijalankan menggunakan kerangka **Scrum** selama **5 minggu (5 Sprint)** dengan manajemen tugas melalui papan Trello dan kontrol versi pada GitHub (`https://github.com/hziqq/estopakos_app`).

**Tabel 2.5 Garis Waktu Pelaksanaan Project (5 Minggu)**

| Minggu / Sprint | Fokus Aktivitas | Keluaran (*Output*) |
|---|---|---|
| **Minggu 1** | Wawancara pemilik & penghuni Estopa Kos, identifikasi 8 masalah, penyusunan kebutuhan | Proposal, [PRD.md](file:///c:/contohaplikasi/cntohaplikasi/docs/PRD.md), [PROJECT_PLAN.md](file:///c:/contohaplikasi/cntohaplikasi/docs/PROJECT_PLAN.md) |
| **Minggu 2** | Perancangan UML, ERD PostgreSQL UUID/RBAC, desain UI/UX *Cream Mocha*, kontrak API | [SRS_UML_ERD_API.md](file:///c:/contohaplikasi/cntohaplikasi/docs/SRS_UML_ERD_API.md), [ARSITEKTUR_DAN_PATTERN.md](file:///c:/contohaplikasi/cntohaplikasi/docs/ARSITEKTUR_DAN_PATTERN.md) |
| **Minggu 3** | Pembangunan fondasi Flutter, backend Dart + PostgreSQL, beranda 39 kamar, pemesanan hold 20m, integrasi QRIS Duitku | Aplikasi fondasi, alur pemesanan & login RBAC |
| **Minggu 4** | Modul tagihan, denda, keluhan, pengumuman, *deployment cloud* (Render + Neon), *Black Box Testing*, ikon & build `app-estopakos.apk` | Aplikasi fungsional *live*, [Test_Case_BlackBox_Estopa_Kos_Minggu4.xlsx](file:///c:/contohaplikasi/cntohaplikasi/docs/Test_Case_BlackBox_Estopa_Kos_Minggu4.xlsx) |
| **Minggu 5** | Audit keamanan, perbaikan revisi dosen (validasi ketat, denda harian, hapus keluhan/pengumuman, anonimisasi KTP, email HTTPS), dokumentasi akhir & presentasi | Aplikasi final *Web & Android*, Laporan Akhir, Panduan Pengguna, Dokumentasi Teknis |

---

# BAB III — IMPLEMENTASI DAN PENGUJIAN SISTEM

## 3.1 Lingkungan Pengembangan dan Deployment Cloud

Seluruh komponen sistem telah dideploy ke infrastruktur *cloud* sehingga dapat digunakan langsung melalui internet tanpa ketergantungan komputer lokal:

- **Website Aplikasi (Render Static Site):** https://estopa-kos.onrender.com
- **Backend REST API (Render Docker Web Service):** https://estopakos-app.onrender.com/api
- **Database Cloud (Neon Lakebase PostgreSQL — Region Singapore):** `neondb` (SSL aktif, 14 tabel, 39 kamar)
- **Payment Gateway:** Duitku API v2 Mode Sandbox (`DS38707`, callback: `https://estopakos-app.onrender.com/api/payment/duitku/callback`)
- **Layanan Email Otomatis:** Google Apps Script Web App (`HTTPS :443`) terhubung ke Gmail pengelola (`haziqalfareza06@gmail.com`)
- **Repository Kode Sumber:** https://github.com/hziqq/estopakos_app (branch `main`)
- **Aplikasi Android:** `app-estopakos.apk` (ikon kustom logo **EK**)

## 3.2 Implementasi Fitur dan Antarmuka Aplikasi

1. **Halaman Beranda & Pencarian Kamar (`public_home_screen.dart`):**
   Menampilkan 39 kamar dengan foto asli (*kamar besar AC* dan *kamar kecil*), filter *Kosong/Semua*, urutan *Termurah/Tertinggi*, filter lantai 1–4, filter *Putri/Putra*, tampilan **Denah Visual 4 Lantai**, dan header *sticky* yang tetap diam saat daftar kamar digulir.
   *(Sisipkan Gambar 3.1: Tampilan Beranda & Denah Visual 4 Lantai Estopa Kos)*

2. **Formulir Pemesanan Online & Validasi Ketat (`booking_flow_screen.dart` & `validators.dart`):**
   Dilengkapi validasi real-time di sisi aplikasi maupun backend: Nomor HP & HP Orang Tua wajib angka **11–13 digit** (menolak angka sama semua), Email wajib memuat **`@`** dan domain valid (`.com`, `.co.id`, `.ac.id`, `.id`, `.net`, `.org`), NIK KTP wajib **tepat 16 digit**, serta unggah foto KTP melalui Kamera/Galeri dan persetujuan privasi. Saat tombol *Pesan Kamar Ini* ditekan, sistem menunggu konfirmasi basis data Neon secara *asynchronous* sebelum membuka halaman QRIS.
   *(Sisipkan Gambar 3.2: Formulir Pemesanan Kamar & Validasi Input)*

3. **Halaman Pembayaran QRIS Duitku & Aktivasi Akun (`booking_flow_screen.dart`):**
   Menampilkan kode QRIS, hitung mundur 20 menit, rincian biaya transparan, tombol **Buka Halaman Bayar Duitku**, **Cek Status Pembayaran Duitku**, dan tombol **Simulasi Webhook Lunas (Sandbox)** khusus saat backend berstatus `sandbox` (otomatis hilang dan diblokir `403` saat beralih ke `production`). Saat lunas, sistem mengirim email bukti pembayaran + info login ke inbox Gmail penghuni dan menyediakan tombol **Masuk ke Akun Saya** dengan *auto-login* sesi persisten.
   *(Sisipkan Gambar 3.3: Pembayaran QRIS Duitku Sandbox, Popup Berhasil & Email Masuk Inbox)*

4. **Dashboard Penghuni (`tenant_dashboard_screen.dart`):**
   Terdiri dari 4 tab dengan fitur *pull-to-refresh* dan tombol refresh:
   - **Tagihan:** Pilihan durasi perpanjangan (`1`, `3`, `6`, `12` bulan), pembuatan QRIS tagihan berlaku 24 jam, tombol simulasi `+1 Hr Telat` (`+Rp50.000/hari`), riwayat pembayaran, dan kwitansi digital.
   - **Keluhan:** Form laporan dengan pilihan **Kamera** atau **Galeri**, tampilan foto keluhan, pembaruan status & catatan Admin, serta tombol **Hapus** keluhan milik sendiri.
   - **Pengumuman:** Daftar pengumuman dengan *badge* belum dibaca, tombol *Tandai Sudah Dibaca*, dan tombol **Hapus** untuk membersihkan daftar pribadi.
   - **Profil & Notifikasi:** Informasi masa sewa, riwayat notifikasi, dan tombol keluar.
   *(Sisipkan Gambar 3.4: Dashboard Penghuni — Tagihan, Keluhan Berfoto, dan Pengumuman)*

5. **Dashboard Admin (`admin_dashboard_screen.dart`):**
   Terdiri dari 4 tab utama:
   - **Tagihan & Keuangan:** Ringkasan okupansi 39 kamar, total dana masuk, daftar tagihan terbuka, pengingat otomatis, dan konfirmasi lunas.
   - **Penghuni & Kamar:** Filter *Semua / Aktif / Nonaktif* (penghuni nonaktif otomatis tersusun di bagian bawah), kelola tarif & fasilitas 39 kamar, pratinjau *fullscreen* foto KTP (hanya untuk penghuni aktif), tambah/edit penghuni tervalidasi, reset kata sandi, dan **Kosongkan Kamar**.
   - **Keluhan:** Daftar keluhan lengkap dengan pratinjau foto *fullscreen*, ubah status (*Masuk → Diproses → Selesai*), dan kirim tanggapan yang langsung masuk ke sisi penghuni.
   - **Pengumuman & Notifikasi:** Form kirim pengumuman ke seluruh penghuni aktif, rasio keterbacaan (`x/y dibaca`), serta tombol **Hapus** permanen dari database.
   *(Sisipkan Gambar 3.5: Dashboard Admin — Penghuni, Keluhan, dan Pengumuman)*

## 3.3 Implementasi Keamanan dan Perlindungan Data Pribadi

Selain fungsionalitas utama, dilakukan penguatan keamanan menyeluruh (*security hardening*) pada sisi backend dan aplikasi:

1. **Autentikasi & Sesi Persisten 90 Hari (`auth_security.dart`):** Login menerbitkan token bertanda tangan **HMAC-SHA256** dengan masa berlaku 90 hari yang disimpan aman di `shared_preferences` dan diperpanjang otomatis melalui `GET /api/auth/me`, sehingga penghuni tidak perlu sering login ulang.
2. **Scoped Bootstrap & Proteksi RBAC:** Akses publik ke `GET /api/bootstrap` hanya mengembalikan daftar kamar (`tenants: []`, `bookingHolds: []`, `complaints: []`). Seluruh mutasi sensitif tanpa token valid ditolak dengan `HTTP 401` dan akses lintas akun ditolak dengan `HTTP 403`.
3. **Anti-Manipulasi Harga & Validasi Signature Duitku:** Endpoint `/api/payment/duitku/inquiry` selalu membaca nominal resmi dari basis data Neon. Endpoint `/api/payment/duitku/callback` memverifikasi tanda tangan `MD5(merchantCode + amount + merchantOrderId + apiKey)` dan menolak payload palsu dengan `HTTP 400`.
4. **Security Headers & Rate Limiting:** Setiap respons API menyertakan `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer`, dan `Cache-Control: no-store`, ditambah *rate limiter* anti *brute-force* pada endpoint login dan pembayaran.
5. **Perlindungan Data Pribadi (Anonimisasi & Hapus Foto KTP Otomatis):** Saat Admin mengosongkan kamar (`POST /api/rooms/vacate`), sistem secara otomatis menghapus `ktp_data` (`NULL`), mengosongkan NIK, alamat, serta kontak orang tua, mencabut `password_hash`, dan mengganti email/No. HP pada tabel `akun` lama menjadi kode arsip unik berbasis UUID. Langkah ini menghemat kapasitas basis data, mencegah penyalahgunaan dokumen KTP, menjaga keutuhan Primary Key UUID dan riwayat keuangan, serta memungkinkan mantan penghuni mendaftar kembali menggunakan email & No. HP aslinya.

## 3.4 Pengujian Sistem

### 3.4.1 Black Box Testing

Pengujian *Black Box* dilakukan secara menyeluruh mencakup **9 modul utama** (31 *Test Step*, **92 skenario awal** ditambah skenario penyempurnaan Minggu ke-5). Rincian lengkap tabel skenario tersedia pada dokumen resmi [Test_Case_BlackBox_Estopa_Kos_Minggu4.xlsx](file:///c:/contohaplikasi/cntohaplikasi/docs/Test_Case_BlackBox_Estopa_Kos_Minggu4.xlsx).

**Tabel 3.1 Ringkasan Hasil Black Box Testing**

| No | Modul yang Diuji | Jumlah Cek | Lulus | Gagal | Status |
|---:|---|---:|---:|---:|---|
| 1 | Beranda, Filter, Header Sticky & Denah Visual 4 Lantai | 14 | 14 | 0 | **Passed** |
| 2 | Pemesanan Kamar Online & Validasi HP/Email/NIK/KTP | 16 | 16 | 0 | **Passed** |
| 3 | Pembayaran QRIS Duitku Sandbox, Webhook & Email HTTPS | 10 | 10 | 0 | **Passed** |
| 4 | Login, Sesi Persisten 90 Hari & Autentikasi RBAC | 11 | 11 | 0 | **Passed** |
| 5 | Dashboard Penghuni (Tagihan, QR 24 Jam & Denda Rp50.000/hr) | 10 | 10 | 0 | **Passed** |
| 6 | Dashboard Penghuni (Keluhan Foto Kamera/Galeri, Hapus Keluhan & Pengumuman) | 7 | 7 | 0 | **Passed** |
| 7 | Dashboard Admin (Tagihan, Keuangan & Pengingat) | 4 | 4 | 0 | **Passed** |
| 8 | Dashboard Admin (Penghuni, KTP, Kosongkan Kamar & Anonimisasi PII) | 17 | 17 | 0 | **Passed** |
| 9 | Dashboard Admin (Keluhan, Hapus Pengumuman & Integrasi Cloud) | 9 | 9 | 0 | **Passed** |
| | **Total** | **98** | **98** | **0** | **100% Passed** |

### 3.4.2 Automated Testing dan Pengujian Keamanan Live

Selain pengujian manual, dilakukan pengujian otomatis pada kode sumber serta pengujian langsung terhadap server *cloud* Render (`https://estopakos-app.onrender.com`):

**Tabel 3.2 Hasil Automated Testing dan Pengujian Live Server**

| Jenis Pengujian | Target / Perintah | Hasil | Keterangan |
|---|---|---|---|
| **Static Code Analysis** | `dart analyze backend lib test` | **0 Issue** | Lulus tanpa error maupun warning |
| **Automated Unit & Widget Test** | `flutter test` (`test/widget_test.dart`) | **18 / 18 Lulus** | Mencakup rumus biaya/denda, hash password, hold 20m, anti *double-booking*, idempotensi webhook, validasi HP/Email/NIK, hapus keluhan/pengumuman, anonimisasi KTP + pendaftaran ulang |
| **Live Security Audit** | 9 skenario penetrasi ke Render Live | **9 / 9 Lulus** | Web `200 OK`, header `nosniff`/`DENY` bersih, public `/bootstrap` 0 kebocoran PII/KTP/password, 8 endpoint mutasi tanpa token ditolak `401`, token palsu ditolak `401`, callback Duitku palsu ditolak `400`, inquiry harga palsu ditolak `404` |
| **Live Sandbox Webhook & Validasi** | 10 skenario endpoint baru di Render Live | **10 / 10 Lulus** | Duitku Sandbox (`DS38707`) aktif, HP `<11` digit / Email `.xyz` / NIK `!=16` digit ditolak `400`, endpoint delete tanpa auth ditolak `401`, anonimisasi 3 akun nonaktif terverifikasi di Neon DB |
| **Live Email Delivery** | `POST /api/email/welcome` via Apps Script | **Terkirim (`true`)** | Email konfirmasi lunas & info login berhasil masuk ke inbox Gmail target via HTTPS port `443` |

## 3.5 Daftar Perbaikan dan Revisi Sistem

Sepanjang tahap pengujian Minggu ke-4 dan penyempurnaan Minggu ke-5 (termasuk masukan dosen pengampu), seluruh temuan *bug* dan peningkatan telah diselesaikan sebagaimana dirangkum pada Tabel 3.3.

**Tabel 3.3 Daftar Perbaikan dan Revisi Sistem**

| No | Temuan / Masukan | Akar Masalah / Kebutuhan | Perbaikan yang Dilakukan | Status |
|---:|---|---|---|---|
| 1 | Header & filter beranda ikut tergulir; tulisan *"Pesan Tanpa Login"* kurang relevan | Layout menggunakan satu `ListView` penuh | Memisahkan header & filter ke area *sticky* di atas daftar kamar serta menghapus teks *"Pesan Tanpa Login"* | **Selesai** |
| 2 | Fitur foto keluhan belum mendukung kamera/galeri nyata | Sebelumnya hanya nama file placeholder | Integrasi `image_picker` (pilihan **Kamera** & **Galeri**), penyimpanan `foto_data` di Neon DB, dan pratinjau *fullscreen* di Admin | **Selesai** |
| 3 | Pengguna sering ter-logout saat menutup aplikasi | Sesi belum disimpan persisten dengan token server | Implementasi sesi persisten 90 hari (`HMAC-SHA256` + `shared_preferences` + `/api/auth/me`) | **Selesai** |
| 4 | Status & catatan keluhan dari Admin hilang saat app ditutup & tidak masuk ke penghuni | Query SQL `PATCH /api/complaints/status` mengalami `HTTP 500` karena parameter `@note`/`@st` tanpa cast tipe eksplisit | Penambahan cast SQL eksplisit (`::text`, `::boolean`), `await` sinkronisasi di client, serta *pull-to-refresh* di Admin & Penghuni | **Selesai** |
| 5 | Error `Data pemesanan tidak ditemukan` saat membuka QRIS | `POST /api/bookings` dijalankan *fire-and-forget* sehingga error penolakan (email/HP duplikat) tertelan | Implementasi `createBookingHoldAsync` yang menunggu konfirmasi DB dan menampilkan pesan error asli di form | **Selesai** |
| 6 | Email konfirmasi gagal terkirim dari Render Free (`Connection timed out :587`) | Render Free memblokir port SMTP keluar (`25/465/587`) | Penambahan transport pengiriman email via **HTTPS port `443`** (*Google Apps Script Web App* & *Brevo API*) + timeout SMTP 10 detik | **Selesai** |
| 7 | Validasi HP, Email, dan NIK masih bisa diisi sembarangan *(Masukan Dosen)* | Validasi awal hanya memeriksa kosong / mengandung `@` | Validasi terpusat (Frontend + Backend): HP **11–13 digit angka**, Email wajib **`@` + domain valid**, NIK **tepat 16 digit angka** | **Selesai** |
| 8 | Perhitungan denda keterlambatan *(Masukan Dosen & Evaluasi Logika)* | Sempat dikali durasi 12 bulan saat tombol `+1 Hr Telat` ditekan | Dipastikan konsisten **Rp50.000 × jumlah hari terlambat** (tombol `+1 Hr Telat` selalu `+Rp50.000` terlepas dari durasi sewa) | **Selesai** |
| 9 | Belum ada fitur hapus pengumuman & hapus keluhan *(Masukan Dosen)* | Tidak tersedia tombol & endpoint delete | Penambahan tombol hapus + dialog konfirmasi untuk **Admin (pengumuman global)** dan **Penghuni (keluhan permanen & pengumuman pribadi)** | **Selesai** |
| 10 | Foto KTP akun nonaktif masih tersimpan & email lama tidak bisa dipakai daftar lagi | `vacateRoom` hanya mengubah status `nonaktif` tanpa menghapus PII | Anonimisasi otomatis `akun` & penghapusan permanen `ktp_data` serta data pribadi saat kamar dikosongkan (hemat DB & patuh privasi) | **Selesai** |

---

# BAB IV — PENUTUP

## 4.1 Kesimpulan

Berdasarkan seluruh tahapan analisis, perancangan, implementasi, dan pengujian yang telah dilaksanakan selama 5 minggu, dapat disimpulkan hal-hal berikut:

1. **Sistem Informasi Manajemen Estopa Kos** berhasil dibangun berbasis lintas platform (**Android** dan **Web**) dengan 39 kamar, 3 peran pengguna (*Calon Penghuni*, *Penghuni*, *Admin*), serta telah dideploy *online* pada infrastruktur *cloud* (**Render** dan **Neon PostgreSQL**) sehingga dapat diakses kapan saja melalui internet.
2. Seluruh alur bisnis utama — mulai dari pencarian kamar dan denah 4 lantai, pemesanan daring dengan *hold* 20 menit, integrasi **Payment Gateway QRIS Duitku (mode Sandbox)** beserta pengiriman **email bukti lunas & akun otomatis via HTTPS**, pengelolaan tagihan dan denda harian **Rp50.000/hari**, pelaporan keluhan berfoto kamera/galeri, hingga manajemen pengumuman — berjalan terintegrasi dan tersimpan persisten di basis data.
3. Aspek keamanan dan perlindungan data pribadi telah diterapkan melalui autentikasi token **HMAC-SHA256** (sesi 90 hari), kontrol akses **RBAC**, validasi ketat identitas (HP 11–13 digit, Email `@` + domain valid, NIK 16 digit), validasi *signature* webhook, serta **penghapusan foto KTP dan anonimisasi data pribadi otomatis** ketika kamar dikosongkan sehingga menghemat ruang basis data dan memungkinkan pendaftaran ulang dengan email/No. HP yang sama.
4. Seluruh pengujian menunjukkan hasil **100% lulus**: **98/98** skenario *Black Box Testing*, **18/18** *Automated Unit & Widget Test*, **0 issue** pada *static code analysis*, **9/9** uji keamanan *live*, **10/10** uji endpoint revisi & *sandbox webhook*, serta pengiriman email otomatis terverifikasi masuk ke inbox Gmail.

## 4.2 Saran dan Pengembangan Selanjutnya

Beberapa saran untuk pengembangan sistem Estopa Kos pada tahap selanjutnya:

1. **Aktivasi Duitku Mode Production:** Setelah verifikasi KYC *Production* disetujui oleh Duitku, pengelola cukup memperbarui 3 variabel lingkungan (`DUITKU_ENV=production`, `DUITKU_MERCHANT_CODE`, dan `DUITKU_API_KEY`) pada dashboard Render agar pembayaran QRIS menerima dana rupiah nyata; tombol simulasi *sandbox* otomatis nonaktif dengan kode `HTTP 403`.
2. **Push Notification Native (Firebase Cloud Messaging):** Menambahkan notifikasi *push* langsung ke layar ponsel penghuni dan Admin untuk pengingat jatuh tempo tagihan, status keluhan, dan pengumuman baru.
3. **Ekspor Laporan Keuangan (PDF / Excel):** Menambahkan fitur unduh laporan rekap pemasukan bulanan/tahunan dalam format PDF atau Excel guna mempermudah pembukuan pemilik kos.
4. **Upgrade Infrastruktur Produksi:** Apabila trafik penghuni meningkat, disarankan menggunakan layanan *hosting* berbayar agar server API tidak mengalami *cold start* (jeda bangun server) seperti pada paket gratis.

---

# DAFTAR PUSTAKA

1. Flutter Documentation. (2026). *Build apps for any screen — Flutter & Dart Official Documentation*. https://docs.flutter.dev
2. PostgreSQL Global Development Group. (2026). *PostgreSQL 16 Documentation*. https://www.postgresql.org/docs/
3. Neon Documentation. (2026). *Serverless Postgres — Lakebase Architecture & Branching*. https://neon.tech/docs
4. Duitku Payment Gateway. (2026). *Duitku API v2 Integration Guide (Inquiry, Transaction Status & Callback Signature)*. https://docs.duitku.com
5. Render Documentation. (2026). *Deploying Docker Web Services and Static Sites on Render*. https://render.com/docs
6. Pemerintah Republik Indonesia. (2022). *Undang-Undang Republik Indonesia Nomor 27 Tahun 2022 tentang Pelindungan Data Pribadi (UU PDP)*.
7. Pressman, R. S., & Maxim, B. R. (2020). *Software Engineering: A Practitioner's Approach* (9th ed.). McGraw-Hill Education.
8. Schwaber, K., & Sutherland, J. (2020). *The Scrum Guide: The Definitive Guide to Scrum*. https://scrumguides.org

---

# LAMPIRAN A — PANDUAN PENGGUNA (USER MANUAL)

## A.1 Panduan Calon Penghuni (Pemesanan Kamar Baru)
1. Buka aplikasi **Estopa Kos** (`app-estopakos.apk`) atau kunjungi **https://estopa-kos.onrender.com**.
2. Cari kamar kosong menggunakan kotak pencarian, filter **Kosong**, urutan **Termurah**, atau tombol **Denah** untuk melihat posisi kamar pada Lantai 1–4.
3. Ketuk salah satu kamar berstatus **Kosong** untuk melihat foto asli (dapat diperbesar) dan fasilitasnya.
4. Isi **Formulir Pemesanan Online**: Nama Lengkap, Nomor HP (11–13 digit angka), Email valid (`@` + domain seperti `.com`), Alamat Asal, Nama & HP Orang Tua (11–13 digit), NIK KTP (tepat 16 digit angka), dan Password Akun (minimal 6 karakter).
5. Pilih lama sewa (`1`, `3`, `6`, atau `12` bulan), unggah **Foto KTP** via **Kamera** atau **Galeri**, centang persetujuan privasi, lalu tekan **Pesan Kamar Ini**.
6. Pada halaman **Pembayaran QRIS**, selesaikan pembayaran dalam batas waktu **20 menit** melalui tombol **Buka Halaman Bayar Duitku** → tekan **Cek Status Pembayaran Duitku** *(pada mode Demo/Sandbox, dapat menggunakan tombol **Simulasi Webhook Lunas (Sandbox)**)*.
7. Setelah muncul pop-up **Pembayaran Berhasil**, cek inbox email untuk bukti pembayaran & info login, lalu tekan **Masuk ke Akun Saya** untuk langsung menuju Dashboard Penghuni.

## A.2 Panduan Penghuni Aktif
1. Tekan tombol **Masuk** di Beranda, login dengan **Email atau No. HP** beserta kata sandi (sesi otomatis tersimpan selama 90 hari).
2. **Tab Tagihan:** Pilih durasi perpanjangan (`1/3/6/12` bln), tekan **Buat QR Tagihan (Berlaku 24 Jam)**, bayar via Duitku, dan cek riwayat pembayaran serta kwitansi digital.
3. **Tab Keluhan:** Pilih kategori kerusakan, tulis deskripsi, lampirkan bukti foto dari **Kamera** atau **Galeri**, lalu tekan **Kirim Keluhan**. Tarik layar ke bawah (*pull-to-refresh*) untuk melihat pembaruan status & catatan Admin, atau tekan **Hapus** untuk menghapus keluhan sendiri.
4. **Tab Pengumuman:** Baca pengumuman terbaru dari Admin, tekan **Tandai Sudah Dibaca**, atau tekan **Hapus** untuk membersihkan pengumuman dari daftar pribadi.
5. **Tab Profil:** Lihat informasi kamar, masa sewa aktif, riwayat notifikasi, atau tekan ikon **Keluar** (*Logout*).

## A.3 Panduan Admin (Pemilik / Pengelola Kos)
1. Login melalui halaman **Masuk** menggunakan kredensial akun Admin (`admin`).
2. **Tab Tagihan & Keuangan:** Pantau okupansi kamar, total dana masuk, kirim pengingat terjadwal, dan kelola status tagihan penghuni.
3. **Tab Penghuni & Kamar:**
   - Gunakan filter **Semua / Aktif / Nonaktif** untuk mengelola penghuni.
   - Ketuk kartu penghuni aktif untuk melihat/memperbesar foto KTP, mengedit biodata, mereset kata sandi, atau menekan **Kosongkan Kamar** (otomatis menonaktifkan akun serta menghapus foto KTP & data pribadi sensitif).
   - Beralih ke sub-tab **Daftar Kamar** untuk mengubah tarif sewa, lantai, tipe, atau fasilitas pada 39 kamar.
4. **Tab Keluhan:** Tinjau keluhan masuk beserta foto bukti *fullscreen*, ketuk keluhan untuk mengubah status (**Masuk / Diproses / Selesai**) serta menambahkan catatan penanganan, lalu tekan **Simpan & Kirim Notif**.
5. **Tab Pengumuman:** Buat pengumuman baru untuk seluruh penghuni aktif, pantau jumlah pembaca, atau tekan **Hapus** untuk menghapus pengumuman secara permanen.

---

# LAMPIRAN B — DOKUMENTASI TEKNIS DAN KONFIGURASI

## B.1 Struktur Folder Proyek
```
cntohaplikasi/
├── lib/
│   ├── main.dart                    # Entry point Flutter & pemulihan sesi persisten
│   ├── models/models.dart           # Model Room, Tenant, BookingHold, Invoice, Complaint, dll.
│   ├── services/api_client.dart     # HTTP REST client + Bearer token header
│   ├── state/estopa_store.dart      # State management & sinkronisasi Cloud
│   ├── utils/                       # formatters.dart, security.dart, validators.dart
│   ├── widgets/                     # qris_box.dart, receipt_dialog.dart
│   └── screens/                     # public_home, booking_flow, login, tenant & admin dashboard
├── backend/
│   ├── server.dart                  # REST API Server (dart:io), RBAC, Duitku, & validasi server
│   ├── db.dart                      # Pool PostgreSQL SSL, auto-migrasi 14 tabel UUID & seed 39 kamar
│   ├── auth_security.dart           # HMAC-SHA256 token 90 hari & rate limiter
│   ├── duitku_service.dart          # Duitku API v2 Inquiry, Status & MD5 Callback Signature
│   ├── email_service.dart           # Pengiriman email HTTPS (Apps Script / Brevo) + fallback SMTP
│   └── Dockerfile                   # Image container Dart untuk deployment Render
├── web_dist/                        # Hasil build Flutter Web produksi (Render Static Site)
├── test/widget_test.dart            # 18 automated unit & widget tests
└── docs/                            # PRD, SRS/UML/ERD, Black Box Excel, & Laporan Akhir
```

## B.2 Variabel Lingkungan (*Environment Variables*) Backend Render
| Variabel | Keterangan |
|---|---|
| `DATABASE_URL` | Connection string PostgreSQL Neon Cloud (SSL) |
| `AUTH_TOKEN_SECRET` | Kunci rahasia penandatanganan token HMAC-SHA256 |
| `DUITKU_ENV` | `sandbox` (uji/presentasi) atau `production` (transaksi uang asli) |
| `DUITKU_MERCHANT_CODE` / `DUITKU_API_KEY` | Kredensial merchant Duitku |
| `DUITKU_CALLBACK_URL` / `DUITKU_RETURN_URL` | URL callback backend & halaman kembali Web |
| `EMAIL_WEBHOOK_URL` / `EMAIL_WEBHOOK_SECRET` | URL Google Apps Script & kunci rahasia pengiriman email via HTTPS `:443` |
| `SMTP_USER` / `SMTP_PASS` / `BREVO_API_KEY` | Konfigurasi pengirim email alternatif |

## B.3 Perintah Pengujian dan Build
```powershell
# Analisis kode statis (backend, aplikasi, dan test)
dart analyze backend lib test

# Menjalankan 18 unit & widget tests
flutter test

# Build Web Release untuk Render Static Site
flutter build web --release --base-href /

# Build APK Android Release
flutter build apk --release
```

---

# LAMPIRAN C — TAUTAN ARTEFAK DAN BUKTI PENDUKUNG

1. **Aplikasi Web Live:** https://estopa-kos.onrender.com
2. **Backend API Health Check:** https://estopakos-app.onrender.com/api/health
3. **Repository GitHub:** https://github.com/hziqq/estopakos_app
4. **Dokumen Black Box Test Case (Excel):** `docs/Test_Case_BlackBox_Estopa_Kos_Minggu4.xlsx`
5. **Aplikasi Android Final:** `app-estopakos.apk`
6. **Bukti Pengajuan KYC Production Duitku:** *(Sisipkan screenshot status pengajuan KYC Duitku di sini)*
