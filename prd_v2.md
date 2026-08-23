# Product Requirement Document (PRD) v2.0
## QuickPOS Multi-Store & Multi-Role System (Gacoan / FamilyMart Style)

---

| Parameter | Keterangan |
| :--- | :--- |
| **Nama Produk** | QuickPOS Mobile & Kiosk (Multi-Store & Express Cashier) |
| **Versi Dokumen** | 2.0.0 |
| **Tanggal Revisi** | 23 Agustus 2026 |
| **Status** | Approved for Development |
| **Target Platform** | Android, iOS, Web & Desktop |
| **Tech Stack** | Flutter (Dart), SQFlite (SQLite), Provider / Riverpod |
| **Inspirasi UI/UX** | Express Checkout POS (Mie Gacoan, FamilyMart, Lawson) |

---

## 1. Ringkasan Eksekutif & Identifikasi Perubahan (Executive Summary)

### 1.1 Latar Belakang & Tujuan Update v2.0
Pada versi 1.0, aplikasi QuickPOS berfokus pada kasir tunggal offline-first. Dalam pembaruan v2.0 ini, sistem dikembangkan untuk mendukung ekspansi rantai usaha/cabang toko (Multi-Store) dengan arsitektur **3 Role Utama** (`Admin`, `User`, `Kasir`) serta mode kasir cepat (Express Kiosk / POS) layaknya gerai modern seperti **Mie Gacoan** atau **FamilyMart**.

### 1.2 Pilar Utama Fitur v2.0
1. **Sistem 3 Role (Role-Based Access Control / RBAC)**:
   - **Admin**: Akses penuh, manajemen cabang/toko (CRUD Toko), alokasi kuota kasir (1-3 kasir per toko), manajemen pengguna, katalog master, dan laporan gabungan.
   - **Kasir**: Operasional transaksi cepat (Pilih barang $\rightarrow$ Pembayaran $\rightarrow$ Cetak Struk), locked ke toko & terminal kasir tertentu.
   - **User**: Pengguna umum / Staf Non-Kasir / Mode Self-Service Kiosk (E-Menu & Draft Order).
2. **Manajemen Multi-Toko & Kuota Kasir (1 Toko $\rightarrow$ Max 1-3 Kasir)**:
   - Admin dapat menambah, mengubah, dan menghapus data toko (Toko A, Toko B, dst).
   - Setiap toko memiliki konfigurasi limit terminal kasir yang fleksibel (bisa 1, 2, atau 3 kasir per toko).
3. **Sistem Kasir Express & Multi-Payment (Gacoan / FamilyMart Style)**:
   - Antarmuka visual berbasis grid cepat dengan kategori & favorit.
   - Alur pembayaran komprehensif: **Cash (Tunai)**, **QRIS (Dynamic/Static)**, dan **Payment Gateway** (E-Wallet: GoPay, OVO, Dana, ShopeePay / Bank Transfer / Credit Card).

---

## 2. Arsitektur Role & Hak Akses (User Roles & RBAC)

```mermaid
graph TD
    A[Sistem QuickPOS v2.0] --> B[Admin]
    A --> C[Kasir]
    A --> D[User / Customer]

    %% Hak Akses Admin
    B --> B1[CRUD Toko / Cabang]
    B --> B2[Set Kuota Kasir 1-3 per Toko]
    B --> B3[CRUD User & Assign Role/Toko]
    B --> B4[Manajemen Katalog Master]
    B --> B5[Laporan Analytics Multi-Toko]

    %% Hak Akses Kasir
    C --> C1[Express Checkout POS Grid]
    C --> C2[Pilih Metode Bayar: Cash/QRIS/Payment Gateway]
    C --> C3[Cetak Struk Thermal Bluetooth/USB]
    C --> C4[Kelola Order Active & Hold]

    %% Hak Akses User
    D --> D1[Mode Self-Service Kiosk / E-Menu]
    D --> D2[Pilih Katalog & Buat Draft Order]
    D --> D3[Kirim Order ke Terminal Kasir]
```

### 2.1 Spesifikasi Matriks Hak Akses (Access Control Matrix)

| Fitur / Modul | Admin | Kasir | User (Kiosk/Staf) |
| :--- | :---: | :---: | :---: |
| **Manajemen Toko (CRUD Toko)** | ✅ Ya | ❌ Tidak | ❌ Tidak |
| **Konfigurasi Kuota Kasir (1-3 Slot)** | ✅ Ya | ❌ Tidak | ❌ Tidak |
| **Manajemen Pengguna & Account** | ✅ Ya | ❌ Tidak | ❌ Tidak |
| **Manajemen Master Produk & Kategori** | ✅ Ya | ❌ View Only | ❌ View Only |
| **Akses Terminal Kasir & Transaksi** | ✅ Ya | ✅ Ya (Locked Toko) | ❌ Tidak |
| **Proses Pembayaran (Cash, QRIS, Gateway)**| ✅ Ya | ✅ Ya | ❌ Hanya Draft |
| **Cetak Struk Transaksi** | ✅ Ya | ✅ Ya | ❌ Tidak |
| **Laporan Finansial Multi-Toko** | ✅ Ya (Semua Toko) | ❌ Hanya Shift-nya | ❌ Tidak |
| **Mode E-Menu / Self Kiosk** | ✅ Ya | ✅ Ya | ✅ Ya |

---

## 3. Manajemen Toko & Kuota Kasir (Store & Terminal Management)

### 3.1 Aturan Bisnis (Business Rules)
1. **CRUD Toko**: Admin dapat mendaftarkan Toko baru (Nama Toko, Alamat, No. Telp, Header/Footer Struk, Kuota Max Kasir).
2. **Pembatasan Terminal Kasir**:
   - Kuota Max Kasir diset per toko: **1, 2, atau 3 Kasir**.
   - Sistem akan memvalidasi saat pembuatan akun kasir baru. Jika Toko A diset max 2 kasir, maka pembentukan akun kasir ke-3 untuk Toko A akan ditolak oleh validator sistem.
3. **Isolation Data Toko**:
   - Setiap transaksi yang terjadi di Terminal Kasir 1 Toko A akan otomatis terasosiasi dengan `store_id = Toko A` dan `cashier_number = 1`.

### 3.2 Diagram Alur Pendaftaran Toko & Kasir (Admin Flow)

```mermaid
sequenceDiagram
    autonumber
    actor Admin
    participant UI as Admin Dashboard
    participant DB as SQLite Storage
    
    Admin->>UI: Input Data Toko Baru (cth: Toko Gacoan Cabang A, Max Kasir: 3)
    UI->>DB: INSERT INTO stores (name, address, max_cashiers)
    DB-->>UI: Store ID Registered
    
    Admin->>UI: Buat Akun Kasir (Pilih Toko: Cabang A, Assign Slot: Kasir 1)
    UI->>DB: COUNT(users WHERE store_id = A AND role = 'kasir')
    DB-->>UI: Current Count = 0 (Limit: 3)
    UI->>DB: INSERT INTO users (store_id, role, cashier_number, username, pin)
    DB-->>UI: Akun Kasir 1 Berhasil Dibuat
```

---

## 4. Sistem Kasir Express (Gacoan / FamilyMart Style) & Payment Gateway

### 4.1 Alur Transaksi Kasir Fast-Checkout

```mermaid
flowchart LR
    A[Layar Kasir Grid] -->|1. Tap Item / Scan| B[Keranjang Belanja Overlay]
    B -->|2. Klik Bayar| C[Pilih Metode Pembayaran]
    C -->|Metode 1| D[Cash / Tunai]
    C -->|Metode 2| E[QRIS Dynamic/Static]
    C -->|Metode 3| F[Payment Gateway E-Wallet/Card]
    
    D -->|Kalkulator Kembalian| G[Konfirmasi Lunas]
    E -->|Scan QR / Webhook Sim| G
    F -->|Midtrans/Xendit API Ready| G
    
    G --> H[Cetak Struk & Pengurangan Stok]
```

### 4.2 Fitur Detail Antarmuka Kasir (Express POS UI)
* **Kategori & Visual Product Cards**: Foto produk jelas, nama, harga, badge stok tersisa, filter kategori tab horizontal.
* **Quick Tap & Addons/Variants**: Pilihan level pedas/topping (seperti di Gacoan: Mie Iblis, Level 1-8) atau ukuran cup (seperti di FamilyMart: Large/Medium, Extra Shot).
* **Side Cart Realtime**: List belanjaan di sisi kanan dengan shortcut ubah qty, tambah catatan item, serta kalkulasi otomatis subtotal, pajak, dan diskon.
* **Hold & Recall Order**: Fitur untuk menyimpan sementara pesanan pelanggan jika pelanggan masih memilih pembayaran, sehingga kasir bisa melayani antrean berikutnya.

### 4.3 Integrasi Metode Pembayaran (Multi-Payment System)

#### A. Pembayaran Cash (Tunai)
- Fitur Tombol Pecahan Uang Cepat (Uang Pas, Rp 10.000, Rp 20.000, Rp 50.000, Rp 100.000).
- Kalkulator Kembalian Otomatis dengan konfirmasi visual warna hijau jika pembayaran cukup.

#### B. Pembayaran QRIS
- **Static QRIS**: Menampilkan QR Code toko yang terdaftar di sistem.
- **Dynamic QRIS**: Generate QR Code secara otomatis yang sudah menyertakan nominal total transaksi secara rinci.
- Tampilan Modal QRIS dilengkapi timer hitung mundur (countdown 5 menit) dan status "Menunggu Pembayaran / Terverifikasi".

#### C. Payment Gateway (E-Wallet & Bank Transfer)
- Siap terintegrasi dengan SDK Payment Gateway (contoh: Midtrans, Xendit, atau DOKU).
- Opsi E-Wallet: GoPay, OVO, DANA, ShopeePay, LinkAja.
- Opsi Virtual Account / Bank Transfer: BCA, Mandiri, BNI, BRI.
- Simulasi Callback/Webhook status pembayaran (`pending` $\rightarrow$ `settlement` $\rightarrow$ `expire`).

---

## 5. Skema Database v2.0 (SQFlite Architecture)

### 5.1 Diagram Entitas Relasi (ERD v2.0)

```mermaid
erDiagram
    STORES ||--o{ USERS : has_staff
    STORES ||--o{ TRANSACTIONS : records
    USERS ||--o{ TRANSACTIONS : handles
    CATEGORIES ||--o{ PRODUCTS : contains
    PRODUCTS ||--o{ TRANSACTION_ITEMS : included_in
    TRANSACTIONS ||--|{ TRANSACTION_ITEMS : contains

    STORES {
        int id PK
        string code UNIQUE
        string name
        string address
        string phone
        int max_cashiers "1, 2, atau 3"
        string created_at
        string updated_at
    }

    USERS {
        int id PK
        int store_id FK "Nullable untuk Global Admin"
        string name
        string username UNIQUE
        string pin_hash
        string role "'admin', 'kasir', 'user'"
        int cashier_number "1, 2, atau 3"
        int is_active
        string created_at
    }

    CATEGORIES {
        int id PK
        string name
        string icon_name
        string created_at
    }

    PRODUCTS {
        int id PK
        int category_id FK
        string barcode
        string name
        double buy_price
        double sell_price
        int stock
        int min_stock
        string unit
        string image_url
        string created_at
    }

    TRANSACTIONS {
        int id PK
        int store_id FK
        int cashier_user_id FK
        string invoice_number UNIQUE
        string transaction_date
        double total_amount
        double discount_amount
        double tax_amount
        double grand_total
        double pay_amount
        double change_amount
        string payment_method "'cash', 'qris', 'payment_gateway'"
        string payment_channel "'gopay', 'ovo', 'dana', 'bca_va', 'cash'"
        string payment_gateway_ref
        string status "'completed', 'pending', 'void'"
        string cashier_name
        string notes
    }

    TRANSACTION_ITEMS {
        int id PK
        int transaction_id FK
        int product_id FK
        string product_name
        double buy_price
        double sell_price
        int quantity
        double subtotal
        string item_notes
    }
```

### 5.2 DDL Tabel Tambahan & Pembaharuan (`DatabaseHelper`)

```sql
-- 1. Tabel Stores (Toko)
CREATE TABLE stores (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    code TEXT UNIQUE NOT NULL,
    name TEXT NOT NULL,
    address TEXT,
    phone TEXT,
    max_cashiers INTEGER NOT NULL DEFAULT 3, -- Limit 1, 2, atau 3 kasir
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
);

-- 2. Tabel Users (Sistem 3 Role)
CREATE TABLE users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    store_id INTEGER,
    name TEXT NOT NULL,
    username TEXT UNIQUE NOT NULL,
    pin_hash TEXT NOT NULL,
    role TEXT NOT NULL, -- 'admin', 'kasir', 'user'
    cashier_number INTEGER, -- 1, 2, atau 3 (jika role = kasir)
    is_active INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL,
    FOREIGN KEY (store_id) REFERENCES stores (id) ON DELETE SET NULL
);

-- 3. Pembaharuan Tabel Transactions (Multi-Store & Payment Gateway Support)
CREATE TABLE transactions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    store_id INTEGER NOT NULL,
    cashier_user_id INTEGER NOT NULL,
    invoice_number TEXT UNIQUE NOT NULL,
    transaction_date TEXT NOT NULL,
    total_amount REAL NOT NULL,
    discount_amount REAL DEFAULT 0.0,
    tax_amount REAL DEFAULT 0.0,
    grand_total REAL NOT NULL,
    pay_amount REAL NOT NULL,
    change_amount REAL NOT NULL,
    payment_method TEXT NOT NULL, -- 'cash', 'qris', 'payment_gateway'
    payment_channel TEXT, -- 'gopay', 'ovo', 'dana', 'shopeepay', 'bca_va', 'cash'
    payment_gateway_ref TEXT, -- Reference ID dari Gateway
    status TEXT NOT NULL DEFAULT 'completed', -- 'completed', 'pending', 'void'
    cashier_name TEXT NOT NULL,
    notes TEXT,
    FOREIGN KEY (store_id) REFERENCES stores (id),
    FOREIGN KEY (cashier_user_id) REFERENCES users (id)
);
```

---

## 6. Rencana Implementasi Tahap Demi Tahap (Roadmap & Milestones)

```mermaid
gantt
    title Timeline Eksekusi QuickPOS v2.0
    dateFormat  YYYY-MM-DD
    section Phase 1: Database & Core Setup
    Migrasi Schema SQLite v2.0       :active, p1, 2026-08-24, 2d
    Model & Repository RBAC          :p2, after p1, 2d
    section Phase 2: Role Admin & CRUD Toko
    Layar CRUD Toko & Limit Kasir   :p3, after p2, 3d
    Manajemen User & Role Assignment :p4, after p3, 2d
    section Phase 3: Express Kasir & Multi-Payment
    UI Checkout Fast Kiosk (Gacoan)  :p5, after p4, 3d
    Integrasi Cash, QRIS & Gateway   :p6, after p5, 3d
    section Phase 4: Mode User & Testing
    Mode E-Menu / Self Service       :p7, after p6, 2d
    Testing & Verification          :p8, after p7, 2d
```

### Detail Rencana Eksekusi:
1. **Tahap 1: Pembaharuan Database & Model Layer**:
   - Menambahkan file `store_model.dart` dan `user_model.dart`.
   - Update `database_helper.dart` untuk menambahkan skema tabel `stores`, `users`, dan migrasi tabel `transactions`.
2. **Tahap 2: Manajemen Role Admin & CRUD Toko**:
   - Halaman **Store Management** untuk Admin (Tambah Toko, Edit Toko, Hapus Toko, Atur Limit 1-3 Kasir).
   - Halaman **User Management** untuk mengalokasikan akun Kasir 1, Kasir 2, atau Kasir 3 ke Toko terkait.
3. **Tahap 3: Express Kasir POS & Multi-Payment**:
   - Layout Kasir Grid Cepat (Inspirasi Gacoan / FamilyMart).
   - Dialog Pembayaran Interaktif: pilihan Cash, QRIS (Dynamic/Static), dan Payment Gateway (Simulasi E-Wallet & Bank Transfer).
4. **Tahap 4: Mode User & Pengujian Integrasi**:
   - Mode Self-Service Kiosk / Catalog Viewer untuk Role User.
   - Pengujian skenario pembuatan transaksi dari Kasir 1, Kasir 2, Kasir 3 di Toko A & Toko B.

---

## 7. Rencana Pengujian & Verifikasi (Verification Plan)

### 7.1 Automated & Unit Testing
- Test validator limit kasir: Memastikan Toko dengan `max_cashiers = 2` tidak bisa membuat akun kasir ke-3.
- Test kalkulasi kembalian cash & pemprosesan status pembayaran QRIS / Gateway.
- Test perisolasian data transaksi berdasarkan `store_id`.

### 7.2 Manual Verification Scenario
1. **Skenario Admin**:
   - Login sebagai Admin $\rightarrow$ Buka Menu Toko $\rightarrow$ Tambah "Toko Gacoan Cabang 1" dengan limit 2 Kasir.
   - Tambah Kasir 1 & Kasir 2 $\rightarrow$ Coba tambah Kasir 3 (Harus muncul notifikasi error limit tercapai).
2. **Skenario Kasir (Express Checkout)**:
   - Login sebagai Kasir 1 Cabang 1.
   - Tap 3 item (misal: Mie Iblis Lvl 2, Es Genderuwo, Udang Keju).
   - Pilih metode bayar QRIS / Payment Gateway $\rightarrow$ Selesaikan transaksi $\rightarrow$ Pastikan stok berkurang & struk mencantumkan "Toko Gacoan Cabang 1 - Kasir 1".
3. **Skenario Multi-Toko Isolation**:
   - Login Kasir Toko B $\rightarrow$ Transaksi Toko B tidak boleh tercampur di laporan shift Toko A.

---

## 8. Ringkasan & Persetujuan Dokumen

Dokumen PRD v2.0 ini dirancang khusus sesuai dengan kebutuhan spesifikasi baru:
- **3 Role**: Admin, User, dan Kasir.
- **CRUD Toko oleh Admin** dengan kuota kustom 1, 2, atau 3 Kasir per toko.
- **Mode Kasir Express** ala Mie Gacoan / FamilyMart dengan sistem pembayaran multi-channel (Cash, QRIS, Payment Gateway).

Dokumen ini disimpan secara resmi di file [`prd_v2.md`](file:///c:/Users/agung/pos%20kasir/prd_v2.md) untuk menjadi acuan utama pengembangan teknis selanjutnya.
