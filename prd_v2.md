# Product Requirement Document (PRD) v2.0
## QuickPOS Multi-Store & Hybrid Multi-Role System (Firebase Cloud + SQFlite Offline Backup)

---

| Parameter | Keterangan |
| :--- | :--- |
| **Nama Produk** | QuickPOS Mobile & Kiosk (Hybrid Cloud & Offline-First POS) |
| **Versi Dokumen** | 2.1.0 |
| **Tanggal Revisi** | 23 Agustus 2026 |
| **Status** | Approved for Development |
| **Target Platform** | Android, iOS, Web & Desktop |
| **Tech Stack** | Flutter (Dart), Firebase (Firestore & Auth), SQFlite (SQLite Backup), Provider |
| **Arsitektur DB** | Hybrid Dual Database (Firebase Online Primary + SQFlite Offline Backup/Sync) |
| **Inspirasi UI/UX** | Express Checkout POS (Mie Gacoan, FamilyMart, Lawson) |

---

## 1. Ringkasan Eksekutif & Identifikasi Perubahan (Executive Summary)

### 1.1 Latar Belakang & Tujuan Update v2.1
Pada pembaruan v2.1 ini, aplikasi QuickPOS meningkatkan keandalan sistem dari sekadar offline-first lokal menjadi **Hybrid Cloud Architecture (Firebase + SQFlite)**. 
- **Firebase Cloud Firestore & Firebase Auth** digunakan sebagai database utama online real-time untuk mendukung multi-role (`Admin`, `User`, `Kasir`), multi-toko (multi-device multi-branch sync), serta autentikasi aman secara tersentralisasi.
- **SQFlite** difungsikan sebagai **Database Cadangan (Offline Backup Engine)**. Ketika koneksi internet terputus (offline) di gerai toko, transaksi dan operasional kasir tetap berjalan lancar 100% tanpa hambatan dengan menyimpan data secara lokal, dan akan melakukan **Auto-Synchronization** ke Firebase begitu jaringan internet kembali aktif.

### 1.2 Pilar Utama Fitur v2.1
1. **Arsitektur Hybrid Dual Database (Firebase Cloud + SQFlite Local Backup)**:
   - **Online Mode**: Real-time sync antar-perangkat (cth: Admin melihat transaksi Kasir 1 & 2 secara live melalui Firestore).
   - **Offline Mode**: Penanganan transaksi offline via SQFlite lokal tanpa kendala jaringan.
   - **Background Sync Manager**: Pengiriman otomatis antrean data (`pending_sync`) dari SQFlite ke Firebase saat kembali *online*.
2. **Sistem 3 Role (Role-Based Access Control / RBAC via Firebase Auth & Firestore)**:
   - **Admin**: Akses tersentralisasi, CRUD Toko/Cabang, alokasi kuota kasir (1-3 kasir per toko), manajemen pengguna, katalog master, dan laporan multi-cabang real-time.
   - **Kasir**: Operasional transaksi cepat (Pilih barang $\rightarrow$ Pembayaran $\rightarrow$ Cetak Struk), locked ke Toko & slot terminal kasir (Kasir 1, 2, atau 3).
   - **User**: Pengguna umum / Staf Non-Kasir / Mode Self-Service Kiosk (E-Menu & Draft Order).
3. **Manajemen Multi-Toko & Kuota Kasir (1 Toko $\rightarrow$ Max 1-3 Kasir)**:
   - Admin dapat menambah, mengubah, dan menghapus data toko. Limit kasir (1, 2, atau 3) divalidasi baik secara online (Firestore Rules/Provider) maupun offline (SQFlite DAO).
4. **Sistem Kasir Express & Multi-Payment (Gacoan / FamilyMart Style)**:
   - Antarmuka visual berbasis grid cepat dengan kategori & favorit.
   - Pembayaran fleksibel: **Cash (Tunai)**, **QRIS (Dynamic/Static)**, dan **Payment Gateway** (GoPay, OVO, Dana, ShopeePay, Bank VA).

---

## 2. Arsitektur Dual Database & Engine Sinkronisasi (Firebase + SQFlite Engine)

```mermaid
graph TD
    A[UI Layar Kasir / Admin] --> B[Sync Manager Engine]
    
    B -->|Check Connection| C{Internet Online?}
    
    C -->|Ya - Online| D[Firebase Cloud Firestore & Auth]
    C -->|Simpan Lokal Cache| E[SQFlite SQLite DB]
    
    C -->|Tidak - Offline| E
    E -->|Status: pending_sync| F[Queue Transaksi Offline]
    
    F -->|Koneksi Pulih| G[Auto Push Sync]
    G --> D
    
    D -->|Realtime Stream| H[Admin Dashboard Multi-Device]
```

### 2.1 Mekanisme Sinkronisasi Data (Sync Strategy)

| Kondisi Jaringan | Perilaku Firestore (Cloud Primary) | Perilaku SQFlite (Local Backup) | Penanganan Data Transaksi |
| :--- | :--- | :--- | :--- |
| **Online (Koneksi Stabil)** | Membaca & menulis data langsung ke Firestore secara real-time. | Menyimpan data sebagai cache cadangan teranyar dengan `sync_status = 'synced'`. | Transaksi tersimpan simultan di Cloud & Cache Lokal. |
| **Offline (Internet Mati)** | Firestore berada dalam kondisi standby (cache fallback). | Menulis data transaksi baru secara instan ke SQFlite dengan `sync_status = 'pending_sync'`. | Kasir tetap dapat bertransaksi tanpa delay. Transaksi ditandai butuh sinkronisasi. |
| **Koneksi Kembali Pulih** | Menerima batch payload transaksi dari antrean SQFlite. | Memperbarui kolom `sync_status` dari `'pending_sync'` menjadi `'synced'`. | Data terunggah otomatis ke Cloud tanpa intervensi pengguna. |

---

## 3. Arsitektur Role & Hak Akses (User Roles & RBAC)

```mermaid
graph TD
    A[Sistem QuickPOS v2.1] --> B[Admin]
    A --> C[Kasir]
    A --> D[User / Customer]

    %% Hak Akses Admin
    B --> B1[CRUD Toko / Cabang di Cloud]
    B --> B2[Set Kuota Kasir 1-3 per Toko]
    B --> B3[CRUD User & Assign Role/Toko]
    B --> B4[Manajemen Katalog Master Global]
    B --> B5[Laporan Analytics Multi-Toko Real-Time]

    %% Hak Akses Kasir
    C --> C1[Express Checkout POS Grid]
    C --> C2[Metode Bayar: Cash/QRIS/Payment Gateway]
    C --> C3[Cetak Struk Thermal Bluetooth/USB]
    C --> C4[Offline Transaction Engine via SQFlite]

    %% Hak Akses User
    D --> D1[Mode Self-Service Kiosk / E-Menu]
    D --> D2[Pilih Katalog & Buat Draft Order]
    D --> D3[Kirim Order ke Terminal Kasir]
```

### 3.1 Spesifikasi Matriks Hak Akses (Access Control Matrix)

| Fitur / Modul | Admin | Kasir | User (Kiosk/Staf) |
| :--- | :---: | :---: | :---: |
| **Manajemen Toko (CRUD Toko)** | ✅ Ya | ❌ Tidak | ❌ Tidak |
| **Konfigurasi Kuota Kasir (1-3 Slot)** | ✅ Ya | ❌ Tidak | ❌ Tidak |
| **Manajemen Pengguna & Account (Firebase Auth)** | ✅ Ya | ❌ Tidak | ❌ Tidak |
| **Manajemen Master Produk & Kategori** | ✅ Ya | ❌ View Only | ❌ View Only |
| **Akses Terminal Kasir & Transaksi** | ✅ Ya | ✅ Ya (Locked Toko) | ❌ Tidak |
| **Proses Pembayaran (Cash, QRIS, Gateway)**| ✅ Ya | ✅ Ya | ❌ Hanya Draft |
| **Mode Offline SQFlite Backup** | ✅ Auto | ✅ Auto | ✅ Auto |
| **Cetak Struk Transaksi** | ✅ Ya | ✅ Ya | ❌ Tidak |
| **Laporan Finansial Multi-Toko** | ✅ Ya (Semua Toko) | ❌ Hanya Shift-nya | ❌ Tidak |

---

## 4. Manajemen Toko & Kuota Kasir (Store & Terminal Management)

### 4.1 Aturan Bisnis (Business Rules)
1. **CRUD Toko Cloud**: Admin dapat mendaftarkan Toko baru di Firebase Firestore (Nama Toko, Kode Toko, Alamat, No. Telp, Kuota Max Kasir: 1, 2, atau 3).
2. **Pembatasan Terminal Kasir (Validasi Dual Layer)**:
   - Kuota Max Kasir diset per toko: **1, 2, atau 3 Kasir**.
   - Sistem memvalidasi jumlah akun kasir aktif terdaftar baik di Firestore Collection `users` maupun tabel lokal `users`.
3. **Isolation Data Toko**:
   - Setiap transaksi mencantumkan `store_id` dan `cashier_number` (1, 2, atau 3).

---

## 5. Sistem Kasir Express (Gacoan / FamilyMart Style) & Payment Gateway

### 5.1 Alur Transaksi Kasir Fast-Checkout Hybrid

```mermaid
flowchart LR
    A[Layar Kasir Grid] -->|1. Tap Item / Scan| B[Keranjang Belanja Overlay]
    B -->|2. Klik Bayar| C[Pilih Metode Pembayaran]
    C -->|Metode 1| D[Cash / Tunai]
    C -->|Metode 2| E[QRIS Dynamic/Static]
    C -->|Metode 3| F[Payment Gateway E-Wallet/Card]
    
    D -->|Kalkulator Kembalian| G[Simpan Transaksi]
    E -->|Scan QR / Webhook Sim| G
    F -->|Midtrans/Xendit API Ready| G
    
    G -->|Dual Save| H[Write SQFlite Backup & Cloud Firestore]
    H --> I[Cetak Struk & Sync Real-Time]
```

### 5.2 Integrasi Metode Pembayaran (Multi-Payment System)
- **Cash (Tunai)**: Tombol pecahan uang cepat + kalkulator kembalian otomatis.
- **QRIS**: Dynamic/Static QR code dengan timer countdown.
- **Payment Gateway**: Integrasi API E-Wallet (GoPay, OVO, DANA, ShopeePay) & Bank Virtual Account dengan callback status.

---

## 6. Skema Database Hybrid (Firebase Firestore Collections + SQFlite Tables)

### 6.1 Koleksi Firebase Cloud Firestore (Primary DB)

```
Firebase Firestore Root
├── stores (Collection)
│   └── {storeId} (Document): { code, name, address, phone, max_cashiers: 3, created_at }
├── users (Collection)
│   └── {userId} (Document): { email, name, role: 'admin'|'kasir'|'user', store_id, cashier_number: 1..3, is_active }
├── categories (Collection)
│   └── {categoryId} (Document): { name, icon_name, created_at }
├── products (Collection)
│   └── {productId} (Document): { barcode, name, buy_price, sell_price, stock, min_stock, unit, image_url }
└── transactions (Collection)
    └── {transactionId} (Document): {
          invoice_number, store_id, cashier_user_id, cashier_name, cashier_number,
          transaction_date, total_amount, discount_amount, tax_amount, grand_total,
          pay_amount, change_amount, payment_method, payment_channel, payment_gateway_ref,
          status, sync_status: 'synced', created_at
        }
```

### 6.2 Tabel SQFlite Backup (`DatabaseHelper.dart`)

```sql
-- 1. Tabel Stores (Backup Lokal)
CREATE TABLE stores (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    firestore_id TEXT UNIQUE,
    code TEXT UNIQUE NOT NULL,
    name TEXT NOT NULL,
    address TEXT,
    phone TEXT,
    max_cashiers INTEGER NOT NULL DEFAULT 3,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
);

-- 2. Tabel Users (Backup Lokal)
CREATE TABLE users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    firestore_id TEXT UNIQUE,
    store_id INTEGER,
    name TEXT NOT NULL,
    username TEXT UNIQUE NOT NULL,
    pin_hash TEXT NOT NULL,
    role TEXT NOT NULL, -- 'admin', 'kasir', 'user'
    cashier_number INTEGER, -- 1, 2, atau 3
    is_active INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL
);

-- 3. Tabel Transactions (Lokal Backup & Queue Sync)
CREATE TABLE transactions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    firestore_id TEXT UNIQUE,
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
    payment_channel TEXT,
    payment_gateway_ref TEXT,
    status TEXT NOT NULL DEFAULT 'completed',
    sync_status TEXT NOT NULL DEFAULT 'synced', -- 'synced' atau 'pending_sync'
    cashier_name TEXT NOT NULL,
    notes TEXT
);
```

---

## 7. Rencana Pengujian & Verifikasi (Verification Plan)

### 7.1 Automated & Unit Testing
- Test Engine Sync: Memastikan data bertanda `pending_sync` di SQFlite terunggah tepat 1x ke Cloud Firestore saat online.
- Test Validator Firestore & SQFlite: Memastikan kuota max kasir (1-3) divalidasi secara konsisten.
- Test Fallback Engine: Memutus jaringan internet (Airplane mode) dan menguji kelancaran transaksi di Kasir.

### 7.2 Manual Verification Scenario
1. **Pengujian Sync Hybrid Offline $\rightarrow$ Online**:
   - Matikan koneksi internet $\rightarrow$ Lakukan transaksi 2 item di Kasir 1.
   - Verifikasi transaksi tersimpan di SQFlite lokal dengan `sync_status = 'pending_sync'`.
   - Nyalakan kembali internet $\rightarrow$ Verifikasi transaksi otomatis masuk ke Firebase Firestore dan status lokal berubah menjadi `'synced'`.
2. **Pengujian Real-Time Admin Dashboard**:
   - Buka aplikasi Admin di perangkat A (Online via Firebase).
   - Lakukan transaksi di Kasir perangkat B $\rightarrow$ Dashboard Admin di perangkat A langsung ter-update secara real-time.

---

## 8. Ringkasan & Persetujuan Dokumen

Dokumen PRD v2.1 ini memfinalisasi arsitektur **Hybrid Cloud (Firebase) + Offline Backup (SQFlite)**:
- **Firebase** sebagai database utama online real-time & autentikasi multi-role.
- **SQFlite** sebagai mesin cadangan lokal & offline transaction queue.
- **3 Role**: Admin, User, dan Kasir.
- **CRUD Toko oleh Admin** dengan kuota kustom 1, 2, atau 3 Kasir per toko.
- **Mode Kasir Express** ala Mie Gacoan / FamilyMart dengan multi-payment channel.

Dokumen ini tersimpan secara resmi di file [`prd_v2.md`](file:///c:/Users/agung/pos%20kasir/prd_v2.md) sebagai acuan resmi pengodean.
