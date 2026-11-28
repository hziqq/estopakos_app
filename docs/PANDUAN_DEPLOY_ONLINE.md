# Panduan Deploy Online (Database PostgreSQL + Backend API Estopa Kos)

Panduan ini menyiapkan **PostgreSQL Cloud Gratis (Neon.tech)** dan **Backend Dart REST API Gratis (Render.com)** agar aplikasi **Estopa Kos** di HP bisa diakses dari mana saja pakai paket data/Wi-Fi, sekaligus mendukung **Webhook Callback Duitku.com** otomatis.

---

## Langkah 1 — Push Update Kode Terbaru ke GitHub

Pastikan file `backend/Dockerfile`, `render.yaml`, serta update `backend/db.dart` dan `lib/services/api_client.dart` sudah di-push ke repo GitHub `hziqq/estopakos_app`:

```powershell
cd c:\contohaplikasi\cntohaplikasi
git add .
git commit -m "Setup deploy cloud: Neon PostgreSQL SSL, Render Dockerfile & Cream Mocha UI"
git push
```

*(Tenang: `backend/.env` tetap aman tidak ikut ter-push karena sudah di-block oleh `.gitignore`).*

---

## Langkah 2 — Buat Database PostgreSQL Cloud Gratis di Neon.tech

1. Buka **https://neon.tech** → klik **Sign Up** (login cepat pakai akun **GitHub** `hziqq` — **tidak perlu kartu kredit**).
2. Buat project baru:
   - **Project name:** `estopa-kos`
   - **Region:** pilih **Asia Pacific (Singapore)** supaya cepat dari Indonesia.
   - Klik **Create project**.
3. Setelah project jadi, klik tombol **Connect** → pilih format **Connection string** → salin string yang bentuknya seperti:
   ```text
   postgresql://neondb_owner:npg_xxxx@ep-xxxx.ap-southeast-1.aws.neon.tech/neondb?sslmode=require
   ```
4. Simpan string ini — ini yang akan diisi sebagai **`DATABASE_URL`** di Render!
   *(Kamu tidak perlu membuat 13 tabel secara manual! Begitu server backend menyala, `backend/db.dart` otomatis membuat 13 tabel UUID + RBAC + 39 kamar + kamar uji `UJI-1` dan akun awal di Neon).*

---

## Langkah 3 — Deploy Backend API (`backend/server.dart`) Gratis di Render.com

1. Buka **https://render.com** → login pakai akun **GitHub** `hziqq`.
2. Klik **New +** → pilih **Web Service**.
3. Pilih repository **`hziqq/estopakos_app`** → klik **Connect**.
4. Isi konfigurasi berikut:
   - **Name:** `estopa-kos-api` *(bebas)*
   - **Region:** `Singapore`
   - **Branch:** `main`
   - **Root Directory:** `backend`
   - **Runtime / Language:** `Docker` *(Render otomatis membaca `backend/Dockerfile`)*
   - **Instance Type:** `Free`
5. Scroll ke bagian **Environment Variables** lalu tambahkan variabel berikut (nilainya ambil dari `backend/.env` kamu dan `DATABASE_URL` dari Neon):

| Key | Value |
|---|---|
| `PORT` | `8080` |
| `DATABASE_URL` | *(paste connection string PostgreSQL dari Neon.tech)* |
| `PG_SSL` | `true` |
| `SMTP_HOST` | `smtp.gmail.com` |
| `SMTP_PORT` | `587` |
| `SMTP_USER` | `haziqalfareza06@gmail.com` |
| `SMTP_PASS` | *(paste 16 digit App Password Gmail dari `backend/.env`)* |
| `DUITKU_ENV` | `sandbox` |
| `DUITKU_MERCHANT_CODE` | `DS38707` |
| `DUITKU_API_KEY` | *(paste API Key Duitku dari `backend/.env`)* |
| `DUITKU_CALLBACK_URL` | `https://estopa-kos-api.onrender.com/api/payment/duitku/callback` *(sesuaikan dengan URL Render kamu)* |
| `DUITKU_RETURN_URL` | `https://estopa-kos-api.onrender.com/api/health` |

6. Klik **Deploy Web Service** dan tunggu proses build Docker selesai (~2–4 menit).
7. Setelah status menjadi **Live**, buka di browser:
   ```text
   https://<nama-service-kamu>.onrender.com/api/health
   ```
   Jika berhasil, muncul:
   ```json
   {"status":"ok","database":"postgresql","db_name":"neondb","rooms_total":40}
   ```

---

## Langkah 4 — Hubungkan Aplikasi Flutter & Callback Duitku

1. **Di Aplikasi Flutter (langsung dari HP tanpa build ulang):**
   - Ketuk **ikon awan** di pojok kanan atas Beranda Estopa Kos → masukkan:
     `https://<nama-service-kamu>.onrender.com/api`
   - Tekan **Hubungkan & Sinkron** → ikon awan berubah **hijau** dan HP kamu sekarang 100% terhubung ke PostgreSQL Cloud!
   *(Atau supaya permanen otomatis tanpa perlu ketik lagi, isi URL Render tersebut di `defaultCloudBaseUrl` pada `lib/services/api_client.dart` lalu `flutter run` ulang).*

2. **Di Dashboard Duitku.com (`Proyek Saya → Edit Proyek Estopa KOSS`):**
   - Ubah **Url Callback Proyek** dari `https://example.com/callback` menjadi:
     ```text
     https://<nama-service-kamu>.onrender.com/api/payment/duitku/callback
     ```
   - Klik **Simpan** agar Duitku bisa langsung mengirim webhook lunas otomatis ke backend online kamu.

---

## Catatan Render Free Tier
- Pada paket **Free** Render, jika server tidak diakses selama 15 menit, server akan tidur (*sleep*) dan membutuhkan ~15–30 detik pada request pertama untuk bangun kembali. `EstopaApiClient` di `lib/services/api_client.dart` sudah diatur timeout `35 detik` khusus URL `https://` agar tidak cepat timeout saat bangun.
