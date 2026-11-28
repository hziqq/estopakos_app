# Architectural Pattern yang Digunakan — Sistem Informasi Manajemen Estopa Kos

## 1. Architectural Pattern Utama

Pada proyek **Sistem Informasi Manajemen Estopa Kos** yang dibangun menggunakan framework **Flutter** dan backend **Dart**, *architectural pattern* yang digunakan adalah kombinasi:

1. **Layered Architecture (*N-Tier Layered Pattern*)** — sebagai pola pemisahan lapisan aplikasi secara vertikal.
2. **MVVM (*Model–View–ViewModel*) berbasis *Reactive State Store (`ChangeNotifier` / Observer Pattern)*** — sebagai pola hubungan antara tampilan UI dan logika/state pada framework Flutter.

---

## 2. Diagram Architectural Pattern

```mermaid
flowchart TD
    subgraph Presentation["1. Presentation Layer (View)"]
        V["View (Screens & Widgets)\nMenampilkan UI deklaratif & menangkap input pengguna"]
    end

    subgraph BusinessLogic["2. Business Logic & State Layer (ViewModel)"]
        VM["ViewModel / Reactive Store (EstopaStore : ChangeNotifier)\nMengelola state aplikasi, aturan bisnis, & notifyListeners()"]
    end

    subgraph Domain["3. Domain Model Layer (Model)"]
        M["Model (Room, Tenant, BookingHold, Invoice, dll.)\nStruktur entitas data & aturan perhitungan domain"]
    end

    subgraph DataAccess["4. Data Access Layer"]
        DA["Data Access (EstopaApiClient & EstopaDatabase)\nKomunikasi REST API HTTP JSON & Query PostgreSQL"]
    end

    V -->|"1. Memanggil aksi / fungsi bisnis"| VM
    VM -->|"2. Memakai struktur & kalkulasi"| M
    VM -->|"3. Membaca / menyimpan data"| DA
    VM -.->|"4. Reactive Update (ListenableBuilder)"| V
```

---

## 3. Penjelasan Pola: Layered Architecture (*N-Tier*)

Pola **Layered Architecture** membagi kode menjadi lapisan-lapisan dengan tanggung jawab spesifik, di mana setiap lapisan hanya berkomunikasi dengan lapisan di bawah atau di atasnya:

| Lapisan (*Layer*) | Peran dalam Architectural Pattern | Implementasi di Proyek Estopa Kos |
|---|---|---|
| **1. Presentation Layer** | Menampilkan antarmuka pengguna (UI), menerima interaksi pengguna, dan merender perubahan state secara reaktif. | `lib/screens/*` dan `lib/widgets/*` |
| **2. Business Logic / State Layer** | Memproses seluruh aturan bisnis (sewa kamar, tahan kamar 20 menit, denda keterlambatan, RBAC login) dan menjadi jembatan antara UI dengan data. | `lib/state/estopa_store.dart` (`EstopaStore`) dan handler logika di `backend/server.dart` |
| **3. Domain Model Layer** | Mendefinisikan objek/entitas bisnis beserta rumus domain murni yang bebas dari ketergantungan UI maupun database. | `lib/models/models.dart` (`Room`, `Tenant`, `BookingHold`, `Invoice`, `CostConstants`) |
| **4. Data Access Layer** | Mengelola akses ke sumber data eksternal (request HTTP REST API dari klien serta eksekusi query SQL ke PostgreSQL). | `lib/services/api_client.dart` (`EstopaApiClient`) dan `backend/db.dart` (`EstopaDatabase`) |

---

## 4. Penjelasan Pola: MVVM (*Model–View–ViewModel*) di Flutter

Karena **Flutter** adalah framework UI deklaratif ($\text{UI} = f(\text{State})$), pola **MVC tradisional** kurang cocok karena *Controller* tidak memanipulasi komponen tampilan secara langsung. Sebagai gantinya, proyek ini menerapkan **MVVM (*Model–View–ViewModel*)** menggunakan mekanisme reaktif bawaan Flutter:

### a. Model (`lib/models/models.dart`)
- Menyimpan struktur data domain (`Room`, `Tenant`, `BookingHold`, `Invoice`, `PaymentRecord`, `Complaint`, `Announcement`) dan kalkulasi murni (`CostConstants.calculateTotal`).
- **Sifat:** Tidak mengetahui apa pun tentang tampilan layar (*View*) maupun cara data ditampilkan.

### b. View (`lib/screens/` & `lib/widgets/`)
- Berupa widget Flutter (`PublicHomeScreen`, `RoomDetailAndBookingScreen`, `LoginScreen`, `TenantDashboardScreen`, `AdminDashboardScreen`).
- **Sifat:** Hanya merender tampilan berdasarkan data dari *ViewModel* dan meneruskan event pengguna (ketuk tombol, input form) ke *ViewModel*.
- Menggunakan **`ListenableBuilder`** untuk berlangganan (*subscribe*) perubahan pada *ViewModel*.

### c. ViewModel (`lib/state/estopa_store.dart` — `EstopaStore extends ChangeNotifier`)
- Menyimpan *state* aktif aplikasi (daftar kamar, sesi login, tagihan, keluhan) dan menyediakan fungsi-fungsi aksi bisnis (`login()`, `createBookingHold()`, `completeBookingPayment()`, `payInvoice()`).
- Saat data berubah, *ViewModel* memanggil **`notifyListeners()`** (*Observer Pattern*), sehingga seluruh *View* yang mendengarkan otomatis memperbarui tampilannya tanpa perlu dimanipulasi manual.

---

## 5. Alasan Pemilihan Architectural Pattern Ini

1. **Sesuai Paradigma Reaktif Flutter:** Pola **MVVM dengan `ChangeNotifier`** adalah pola standar pada Flutter untuk memisahkan *state* dan logika bisnis dari kode widget UI.
2. **Separation of Concerns (Pemisahan Tanggung Jawab):** Melalui **Layered Architecture**, logika tampilan, aturan bisnis kos, dan akses data (REST API / PostgreSQL) tidak bercampur di satu file.
3. **Kemudahan Pengujian (*Testability*):** Lapisan *ViewModel* (`EstopaStore`) dan *Model* (`CostConstants`) dapat diuji langsung melalui *unit test* tanpa harus menjalankan antarmuka grafis, sementara *View* dapat diuji terpisah melalui *widget test*.
4. **Kemudahan Pemeliharaan (*Maintainability*):** Perubahan pada tampilan layar tidak memengaruhi struktur data maupun akses database, begitu pula sebaliknya.
