# Product Requirement Document (PRD) v2.0
## QuickPOS Multi-Store & Hybrid Multi-Role System (Firebase Cloud + SQFlite Web/Mobile Backup + Cloudinary Image Storage)

---

| Parameter | Keterangan |
| :--- | :--- |
| **Nama Produk** | QuickPOS Mobile, Web & Kiosk (Hybrid Cloud & Offline-First POS) |
| **Versi Dokumen** | 2.4.0 (Comprehensive Master Draft) |
| **Tanggal Revisi** | 23 Agustus 2026 |
| **Status** | Approved for Development |
| **Target Platform** | **Web Browser (Chrome, Edge, Safari)**, Android, iOS, Windows Desktop |
| **Tech Stack** | Flutter (Dart), Firebase (Firestore & Auth), SQFlite Web (`sqflite_common_ffi_web`) & Mobile, Cloudinary API, Provider |
| **Arsitektur DB** | Hybrid Dual Database (Firebase Online Primary + SQFlite Local Backup & Sync Engine) |
| **Image Hosting** | Cloudinary CDN (100% Gratis Selamanya, Tanpa Kartu Kredit) + `cached_network_image` |
| **Inspirasi UI/UX** | Express Checkout POS Visual Grid (Mie Gacoan, FamilyMart, Lawson) |

---

## 1. Ringkasan Eksekutif & Identifikasi Perubahan (Executive Summary)

### 1.1 Latar Belakang & Tujuan Update v2.0 - v2.4
Pada pembaruan versi 2.0 ini, aplikasi QuickPOS bertransformasi dari sekadar kasir offline tunggal menjadi **Sistem POS Enterprise Multi-Toko & Multi-Role berbasis Hybrid Cloud Cross-Platform**.

Aplikasi ini dapat diakses secara **fleksibel dari Web Browser (Laptop/PC Kasir)** maupun **Aplikasi Mobile (Android/iOS/Tablet)** dan **Desktop (Windows)** dari 1 basis kode Dart (*single codebase*).

- **Firebase Cloud Firestore & Firebase Auth**: Database utama online real-time untuk mendukung sinkronisasi multi-device antar toko & kasir secara langsung.
- **Cloudinary CDN (No Credit Card)**: Tempat penyimpanan foto katalog produk master yang 100% Gratis Selamanya tanpa perlu verifikasi Kartu Kredit, lengkap dengan kompresi format WebP otomatis.
- **SQFlite (`sqflite_common_ffi_web` / Mobile SQLite) & Local Image Cache**: Mesin cadangan lokal saat koneksi internet mati (offline). Operasional transaksi kasir dan penampilan gambar menu tetap berjalan 100% lancar tanpa hambatan, dan akan melakukan **Auto-Sync** ke Firebase begitu internet kembali terhubung.

### 1.2 Pilar Utama Fitur v2.4
1. **Dukungan Website & Multi-Platform (100% Responsive)**:
   - Berjalan lancar di Web Browser (Chrome, Edge, Safari) untuk PC Kasir atau Dashboard Admin.
   - Berjalan lancar di Tablet Android / iPad / HP.
2. **Arsitektur Hybrid Dual Database (Firebase Cloud + SQFlite Backup)**:
   - **Online Mode**: Real-time sync transaksi antar-perangkat.
   - **Offline Mode**: Penanganan transaksi offline via SQFlite lokal.
   - **Background Sync Engine**: Pengiriman otomatis antrean data (`pending_sync`) saat internet kembali online.
3. **Cloudinary Image Hosting (Tanpa Kartu Kredit) + Local Image Cache**:
   - Admin upload foto produk ke Cloudinary tanpa syarat kartu kredit.
   - Kasir & User memuat gambar ter-cache di disk HP via `cached_network_image` (0 byte bandwidth saat dimuat ulang, 100% offline ready).
4. **Sistem 3 Role (Role-Based Access Control / RBAC)**:
   - **Admin**: CRUD Toko, set limit kuota kasir (1-3 per toko), manajemen user, upload foto produk, dan laporan analytics tersentralisasi.
   - **Kasir**: Fast-checkout visual grid (Gacoan / FamilyMart style), locked ke Toko & slot terminal kasir (Kasir 1, 2, atau 3).
   - **User**: Mode Self-Service Kiosk / E-Menu yang dapat diakses pelanggan via scan QR web browser.
5. **Manajemen Multi-Toko & Kuota Kasir (1 Toko $\rightarrow$ Max 1-3 Kasir)**:
   - Admin mengatur batas kuota kasir (1, 2, atau 3 kasir per toko) dengan validator otomatis baik online maupun offline.
6. **Multi-Payment Channel**:
   - Cash (Tunai + kalkulator kembalian cepat), Dynamic/Static QRIS, dan Payment Gateway (GoPay, OVO, Dana, ShopeePay, Bank Virtual Account).

---

## 2. Arsitektur Dual Database, Cloudinary & Engine Sinkronisasi

```mermaid
graph TD
    A[Admin Upload Foto Produk] -->|API Upload Tanpa Kartu Kredit| B[Cloudinary Image CDN]
    B -->|URL Terkompresi WebP| C[Firebase Cloud Firestore]
    
    D[Layar Kasir Web / Mobile / Kiosk] -->|Check Local Cache| E{Gambar Ter-cache di Storage?}
    E -->|Ya - Offline/Online| F[Load dari Storage Lokal HP/Browser]
    E -->|Belum - First Load| G[Download via Cloudinary CDN & Simpan Cache]
    
    H[Transaksi Kasir] --> I[Sync Manager Engine]
    I -->|Check Connection| J{Internet Online?}
    
    J -->|Ya - Online| C
    J -->|Simpan Lokal Cache| K[SQFlite Web/Mobile Backup DB]
    
    J -->|Tidak - Offline| K
    K -->|Status: pending_sync| L[Queue Transaksi Offline]
    L -->|Koneksi Pulih| M[Auto Push Sync ke Cloud]
    M --> C
```

### 2.1 Mekanisme Sinkronisasi Data (Sync Strategy)

| Kondisi Jaringan | Perilaku Firestore (Cloud Primary) | Perilaku SQFlite (Local Backup) | Penanganan Data Transaksi | Penanganan Gambar Produk |
| :--- | :--- | :--- | :--- | :--- |
| **Online (Koneksi Stabil)** | Membaca & menulis data langsung ke Firestore secara real-time. | Menyimpan data sebagai cache cadangan teranyar dengan `sync_status = 'synced'`. | Transaksi tersimpan simultan di Cloud & Cache Lokal. | Mengunduh dari Cloudinary CDN dan menyimpan ke Disk Cache. |
| **Offline (Internet Mati)** | Firestore berada dalam kondisi standby (cache fallback). | Menulis data transaksi baru secara instan ke SQFlite dengan `sync_status = 'pending_sync'`. | Kasir tetap dapat bertransaksi 100% lancar tanpa delay. | Menampilkan foto dari Disk Cache lokal HP/Browser. |
| **Koneksi Kembali Pulih** | Menerima batch payload transaksi dari antrean SQFlite. | Memperbarui kolom `sync_status` dari `'pending_sync'` menjadi `'synced'`. | Data terunggah otomatis ke Cloud tanpa intervensi pengguna. | Tetap menggunakan Disk Cache lokal. |

---

## 3. Arsitektur Role & Hak Akses (User Roles & RBAC)

```mermaid
graph TD
    A[Sistem QuickPOS v2.4] --> B[Admin]
    A --> C[Kasir]
    A --> D[User / Customer]

    %% Hak Akses Admin
    B --> B1[CRUD Toko / Cabang di Cloud]
    B --> B2[Set Kuota Kasir 1-3 per Toko]
    B --> B3[CRUD User & Assign Role/Toko]
    B --> B4[Upload Foto Produk ke Cloudinary]
    B --> B5[Manajemen Katalog Master Global]
    B --> B6[Laporan Analytics Multi-Toko Real-Time]

    %% Hak Akses Kasir
    C --> C1[Express Checkout POS Grid Visual]
    C --> C2[Metode Bayar: Cash/QRIS/Payment Gateway]
    C --> C3[Cetak Struk Thermal Bluetooth/USB/Browser]
    C --> C4[Offline Transaction & Image Cache Engine]

    %% Hak Akses User
    D --> D1[Mode Self-Service Kiosk / E-Menu Web]
    D --> D2[Pilih Katalog & Buat Draft Order]
    D --> D3[Kirim Order ke Terminal Kasir]
```

### 3.1 Spesifikasi Matriks Hak Akses (Access Control Matrix)

| Fitur / Modul | Admin | Kasir | User (Kiosk/Staf) |
| :--- | :---: | :---: | :---: |
| **Akses Dashboard Admin Web/Mobile** | ✅ Ya | ❌ Tidak | ❌ Tidak |
| **Manajemen Toko (CRUD Toko)** | ✅ Ya | ❌ Tidak | ❌ Tidak |
| **Konfigurasi Kuota Kasir (1-3 Slot)** | ✅ Ya | ❌ Tidak | ❌ Tidak |
| **Manajemen Pengguna & Account (Firebase Auth)** | ✅ Ya | ❌ Tidak | ❌ Tidak |
| **Upload Foto Produk ke Cloudinary** | ✅ Ya | ❌ Tidak | ❌ Tidak |
| **Manajemen Master Produk & Kategori** | ✅ Ya | ❌ View Only | ❌ View Only |
| **Akses Terminal Kasir & Transaksi** | ✅ Ya | ✅ Ya (Locked Toko) | ❌ Tidak |
| **Proses Pembayaran (Cash, QRIS, Gateway)**| ✅ Ya | ✅ Ya | ❌ Hanya Draft |
| **Mode Offline SQFlite Backup & Image Cache**| ✅ Auto | ✅ Auto | ✅ Auto |
| **Cetak Struk Transaksi (Bluetooth/USB/Web)**| ✅ Ya | ✅ Ya | ❌ Tidak |
| **Laporan Finansial Multi-Toko** | ✅ Ya (Semua Toko) | ❌ Hanya Shift-nya | ❌ Tidak |

---

## 4. Manajemen Toko & Kuota Kasir (Store & Terminal Management)

### 4.1 Aturan Bisnis (Business Rules)
1. **CRUD Toko Cloud**: Admin dapat mendaftarkan Toko baru di Firebase Firestore (Nama Toko, Kode Toko, Alamat, No. Telp, Header/Footer Struk, Kuota Max Kasir: 1, 2, atau 3).
2. **Pembatasan Terminal Kasir (Validasi Dual Layer)**:
   - Kuota Max Kasir diset per toko: **1, 2, atau 3 Kasir**.
   - Sistem memvalidasi jumlah akun kasir aktif terdaftar baik di Firestore Collection `users` maupun tabel lokal `users`. Jika Toko A memiliki max 2 kasir, pembuatan akun kasir ke-3 untuk Toko A akan ditolak oleh validator.
3. **Isolation Data Toko**:
   - Setiap transaksi mencantumkan `store_id` dan `cashier_number` (1, 2, atau 3).

### 4.2 Sequence Diagram Pendaftaran Toko & Alokasi Kasir (Admin Flow)

```mermaid
sequenceDiagram
    autonumber
    actor Admin
    participant UI as Admin Web/Mobile App
    participant FS as Cloud Firestore
    participant DB as SQFlite Backup
    
    Admin->>UI: Input Data Toko Baru (cth: Toko Gacoan Cabang A, Max Kasir: 3)
    UI->>FS: Add Document to 'stores' (name, max_cashiers: 3)
    FS-->>UI: Store ID Registered
    UI->>DB: INSERT INTO stores (firestore_id, name, max_cashiers)
    
    Admin->>UI: Buat Akun Kasir (Pilih Toko: Cabang A, Assign Slot: Kasir 1)
    UI->>FS: COUNT(users WHERE store_id = A AND role = 'kasir')
    FS-->>UI: Current Count = 0 (Limit: 3)
    UI->>FS: Add Document to 'users' (store_id, role: 'kasir', cashier_number: 1)
    UI->>DB: INSERT INTO users (store_id, role, cashier_number)
    DB-->>UI: Akun Kasir 1 Berhasil Dibuat
```

---

## 5. Sistem Kasir Express (Gacoan / FamilyMart Style) & Multi-Payment

### 5.1 Alur Transaksi Kasir Fast-Checkout Hybrid Visual

```mermaid
flowchart LR
    A[Layar Kasir Grid Visual Menu] -->|1. Tap Item / Scan| B[Keranjang Belanja Overlay]
    B -->|2. Klik Bayar| C[Pilih Metode Pembayaran]
    C -->|Metode 1| D[Cash / Tunai]
    C -->|Metode 2| E[QRIS Dynamic/Static]
    C -->|Metode 3| F[Payment Gateway E-Wallet/Card]
    
    D -->|Kalkulator Kembalian Cepat| G[Simpan Transaksi]
    E -->|Scan QR / Countdown Timer| G
    F -->|Midtrans/Xendit API Ready| G
    
    G -->|Dual Save| H[Write SQFlite Backup & Cloud Firestore]
    H --> I[Cetak Struk & Sync Real-Time]
```

### 5.2 Fitur Detail Antarmuka Kasir (Express POS UI)
* **Visual Product Cards**: Foto produk jelas ter-load dari Cloudinary CDN/Disk Cache, nama, harga, badge stok tersisa, filter kategori tab horizontal.
* **Quick Tap & Addons/Variants**: Pilihan level pedas/topping (seperti di Gacoan: Mie Iblis, Level 1-8) atau ukuran cup (seperti di FamilyMart: Large/Medium, Extra Shot).
* **Side Cart Realtime**: List belanjaan di sisi kanan dengan shortcut ubah qty, tambah catatan item, serta kalkulasi otomatis subtotal, pajak, dan diskon.
* **Hold & Recall Order**: Fitur untuk menyimpan sementara pesanan pelanggan jika pelanggan masih memilih pembayaran, sehingga kasir bisa melayani antrean berikutnya.

### 5.3 Detail Integrasi Metode Pembayaran (Multi-Payment System)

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

## 6. Skema Database Hybrid (Firebase Firestore Collections + SQFlite DDL)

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
│   └── {productId} (Document): {
          barcode, name, buy_price, sell_price, stock, min_stock, unit,
          image_url, cloudinary_public_id, created_at
        }
└── transactions (Collection)
    └── {transactionId} (Document): {
          invoice_number, store_id, cashier_user_id, cashier_name, cashier_number,
          transaction_date, total_amount, discount_amount, tax_amount, grand_total,
          pay_amount, change_amount, payment_method, payment_channel, payment_gateway_ref,
          status, sync_status: 'synced', created_at
        }
```

### 6.2 Tabel SQFlite Backup (`DatabaseHelper.dart` - Web & Mobile DDL)

```sql
-- 1. Tabel Stores (Backup Lokal)
CREATE TABLE stores (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    firestore_id TEXT UNIQUE,
    code TEXT UNIQUE NOT NULL,
    name TEXT NOT NULL,
    address TEXT,
    phone TEXT,
    max_cashiers INTEGER NOT NULL DEFAULT 3, -- Limit 1, 2, atau 3 kasir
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
    cashier_number INTEGER, -- 1, 2, atau 3 (jika role = kasir)
    is_active INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL,
    FOREIGN KEY (store_id) REFERENCES stores (id) ON DELETE SET NULL
);

-- 3. Tabel Categories (Backup Lokal)
CREATE TABLE categories (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    firestore_id TEXT UNIQUE,
    name TEXT NOT NULL,
    icon_name TEXT DEFAULT 'category',
    created_at TEXT NOT NULL
);

-- 4. Tabel Products (Backup Lokal dengan Support Cloudinary)
CREATE TABLE products (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    firestore_id TEXT UNIQUE,
    category_id INTEGER,
    barcode TEXT UNIQUE,
    name TEXT NOT NULL,
    buy_price REAL NOT NULL DEFAULT 0.0,
    sell_price REAL NOT NULL DEFAULT 0.0,
    stock INTEGER NOT NULL DEFAULT 0,
    min_stock INTEGER NOT NULL DEFAULT 5,
    unit TEXT DEFAULT 'pcs',
    image_url TEXT, -- URL dari Cloudinary
    local_image_path TEXT, -- Internal File Storage Path (Cache)
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
);

-- 5. Tabel Transactions (Lokal Backup & Queue Sync)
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
    payment_channel TEXT, -- 'gopay', 'ovo', 'dana', 'shopeepay', 'bca_va', 'cash'
    payment_gateway_ref TEXT,
    status TEXT NOT NULL DEFAULT 'completed', -- 'completed', 'pending', 'void'
    sync_status TEXT NOT NULL DEFAULT 'synced', -- 'synced' atau 'pending_sync'
    cashier_name TEXT NOT NULL,
    notes TEXT,
    FOREIGN KEY (store_id) REFERENCES stores (id),
    FOREIGN KEY (cashier_user_id) REFERENCES users (id)
);

-- 6. Tabel Transaction Items (Backup Lokal)
CREATE TABLE transaction_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    transaction_id INTEGER NOT NULL,
    product_id INTEGER NOT NULL,
    product_name TEXT NOT NULL,
    buy_price REAL NOT NULL,
    sell_price REAL NOT NULL,
    quantity INTEGER NOT NULL,
    subtotal REAL NOT NULL,
    item_notes TEXT,
    FOREIGN KEY (transaction_id) REFERENCES transactions (id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products (id)
);
```

---

## 7. Rencana Implementasi Tahap Demi Tahap (Roadmap & Milestones)

```mermaid
gantt
    title Timeline Eksekusi QuickPOS v2.4 (Cross-Platform)
    dateFormat  YYYY-MM-DD
    section Phase 1: Core Dual DB & Cloudinary Setup
    Migrasi SQLite v2.0 & Firebase Core   :active, p1, 2026-08-24, 2d
    Service Cloudinary & Offline Sync     :p2, after p1, 2d
    section Phase 2: Role Admin & Multi-Platform Web
    Layar CRUD Toko & Limit 1-3 Kasir    :p3, after p2, 3d
    Manajemen User & Upload Foto Produk   :p4, after p3, 2d
    section Phase 3: Express Kasir & Payment Gateway
    UI POS Visual Grid (Gacoan Style)    :p5, after p4, 3d
    Integrasi Cash, QRIS & Gateway       :p6, after p5, 3d
    section Phase 4: Web Deployment & Testing
    Testing Web Browser & Mobile          :p7, after p6, 2d
    Final Verification                    :p8, after p7, 2d
```

---

## 8. Rencana Pengujian & Verifikasi (Verification Plan)

### 8.1 Automated Verification
1. Test linting & sintaks Flutter Cross-Platform:
   ```powershell
   flutter analyze
   ```
2. Build Web Release Verification:
   ```powershell
   flutter build web --release
   ```

### 8.2 Manual Verification Scenario
1. **Pengujian Web Browser (Google Chrome / Edge)**:
   - Jalankan `flutter run -d chrome`.
   - Login Admin $\rightarrow$ Tambah Toko Gacoan A dengan limit 2 Kasir.
   - Upload foto produk ke Cloudinary $\rightarrow$ Pastikan URL WebP didapatkan tanpa error CORS/Kartu Kredit.
2. **Pengujian Offline Image Caching**:
   - Buka menu kasir saat online $\rightarrow$ Gambar ter-load dari Cloudinary.
   - Matikan koneksi internet (Airplane Mode) $\rightarrow$ Buka kembali menu kasir.
   - Pastikan gambar produk tetap muncul instan dari cache disk HP/Browser.
3. **Pengujian Sync Hybrid Offline $\rightarrow$ Online**:
   - Matikan koneksi internet $\rightarrow$ Lakukan transaksi 2 item di Kasir 1.
   - Verifikasi transaksi tersimpan di SQFlite lokal dengan `sync_status = 'pending_sync'`.
   - Nyalakan kembali internet $\rightarrow$ Verifikasi transaksi otomatis masuk ke Firebase Firestore dan status lokal berubah menjadi `'synced'`.

---

## 9. Ringkasan & Persetujuan Dokumen

Dokumen PRD v2.4 ini adalah **Dokumen Spesifikasi Lengkap (Master PRD)** yang menggabungkan seluruh kebutuhan:
- **Web Browser & Mobile Cross-Platform** (Dapat dijalankan via Chrome/Edge di PC maupun HP/Tablet).
- **Cloudinary CDN**: Host foto produk **100% Gratis Selamanya tanpa Kartu Kredit** + Local Cache.
- **Firebase Cloud Firestore & Auth**: Database online terpusat & autentikasi 3 Role (`Admin`, `User`, `Kasir`).
- **SQFlite (`sqflite_common_ffi_web`)**: Mesin cadangan lokal & offline sync queue.
- **CRUD Toko oleh Admin** dengan kuota 1, 2, atau 3 Kasir per toko.
- **Kasir Express Visual Grid** (Mie Gacoan / FamilyMart Style) dengan Cash, QRIS, dan Payment Gateway.

Dokumen ini tersimpan secara resmi di file [`prd_v2.md`](file:///c:/Users/agung/pos%20kasir/prd_v2.md) sebagai panduan utama teknis pengembangan.
