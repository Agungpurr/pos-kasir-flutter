# Product Requirement Document (PRD) v2.0
## QuickPOS Multi-Store & Hybrid Multi-Role System (Firebase Cloud + SQFlite Web/Mobile Backup + Cloudinary Image Storage)

---

| Parameter | Keterangan |
| :--- | :--- |
| **Nama Produk** | QuickPOS Mobile, Web & Kiosk (Hybrid Cloud & Offline-First POS) |
| **Versi Dokumen** | 2.6.0 (Master Comprehensive Document) |
| **Tanggal Revisi** | 23 Agustus 2026 |
| **Status** | Approved for Development |
| **Target Platform** | **Web Browser (Chrome, Edge, Safari)**, Android, iOS, Windows Desktop |
| **Tech Stack** | Flutter (Dart), Firebase (Firestore & Auth), SQFlite Web (`sqflite_common_ffi_web`) & Mobile, Cloudinary API, Provider |
| **Arsitektur DB** | Hybrid Dual Database (Firebase Online Primary + SQFlite Local Backup & Sync Engine) |
| **Struktur Hirarki** | **1 Induk (Parent Company)** $\rightarrow$ **Multi Toko / Cabang** $\rightarrow$ **Max 1-3 Kasir per Toko** |
| **Hak Akses Produk** | Admin (Master Global & Semua Cabang) + Kasir (CRUD Item Toko-nya sendiri) |
| **Image Hosting** | Cloudinary CDN (100% Gratis Selamanya, Tanpa Kartu Kredit) + `cached_network_image` |
| **Inspirasi UI/UX** | Express Checkout POS Visual Grid (Mie Gacoan, FamilyMart, Lawson) |

---

## 1. Ringkasan Eksekutif & Identifikasi Perubahan (Executive Summary)

### 1.1 Latar Belakang & Tujuan Update v2.0 - v2.6
Pada pembaruan versi 2.0 ini, aplikasi QuickPOS bertransformasi dari sekadar kasir offline tunggal menjadi **Sistem POS Enterprise Multi-Toko & Multi-Role berbasis Hybrid Cloud Cross-Platform**.

Aplikasi ini dapat diakses secara **fleksibel dari Web Browser (Laptop/PC Kasir)** maupun **Aplikasi Mobile (Android/iOS/Tablet)** dan **Desktop (Windows)** dari 1 basis kode Dart (*single codebase*).

- **Struktur Hirarki Induk - Cabang**: 1 Induk Usaha / Perusahaan (`companies`) dapat membawahi banyak Toko Cabang (`stores`). Setiap Toko Cabang memiliki alokasi 1, 2, atau 3 Kasir.
- **Kasir Store-Level CRUD**: Kasir memiliki wewenang untuk menambahkan, mengedit, mengubah stok, mengunggah foto ke Cloudinary, atau menghapus item produk yang dijual di Tokonya sendiri.
- **Firebase Cloud Firestore & Firebase Auth**: Database utama online real-time untuk mendukung sinkronisasi multi-device antar induk, cabang toko, & kasir secara langsung.
- **Cloudinary CDN (No Credit Card)**: Tempat penyimpanan foto katalog produk master & item toko yang 100% Gratis Selamanya tanpa perlu verifikasi Kartu Kredit, lengkap dengan kompresi format WebP otomatis.
- **SQFlite (`sqflite_common_ffi_web` / Mobile SQLite) & Local Image Cache**: Mesin cadangan lokal saat koneksi internet mati (offline). Operasional transaksi kasir dan penampilan gambar menu tetap berjalan 100% lancar tanpa hambatan, dan akan melakukan **Auto-Sync** ke Firebase begitu internet kembali terhubung.

### 1.2 Pilar Utama Fitur v2.6
1. **Hirarki Induk - Cabang (1 Induk $\rightarrow$ Multi Toko $\rightarrow$ 1-3 Kasir)**:
   - Toko / Cabang memiliki atribut `company_id` yang terikat pada 1 Induk Usaha / Perusahaan.
   - Admin Induk dapat mengelola seluruh Toko/Cabang yang berada di bawah Induknya, melihat laporan konsolidasi semua cabang, dan mengalokasikan kuota 1-3 Kasir per cabang.
2. **CRUD Produk oleh Kasir di Level Toko**:
   - Kasir dapat menambahkan produk baru, mengubah harga jual/stok, mengunggah foto produk ke Cloudinary, atau menghapus item yang dijual khusus di Tokonya sendiri (`store_id`).
   - Admin Induk memiliki akses CRUD penuh untuk semua toko dan produk katalog global.
3. **Dukungan Website & Multi-Platform (100% Responsive)**:
   - Berjalan lancar di Web Browser (Chrome, Edge, Safari) untuk PC Kasir atau Dashboard Admin Induk.
   - Berjalan lancar di Tablet Android / iPad / HP.
4. **Arsitektur Hybrid Dual Database (Firebase Cloud + SQFlite Backup)**:
   - **Online Mode**: Real-time sync transaksi & katalog item antar-perangkat.
   - **Offline Mode**: Penanganan transaksi & penambahan item offline via SQFlite lokal.
   - **Background Sync Engine**: Pengiriman otomatis antrean data (`pending_sync`) saat internet kembali online.
5. **Cloudinary Image Hosting (Tanpa Kartu Kredit) + Local Image Cache**:
   - Kasir & Admin bisa upload foto produk ke Cloudinary tanpa syarat kartu kredit.
   - Kasir & User memuat gambar ter-cache di disk HP via `cached_network_image` (0 byte bandwidth saat dimuat ulang, 100% offline ready).
6. **Sistem 3 Role (Role-Based Access Control / RBAC)**:
   - **Admin (Induk)**: CRUD Toko, set limit kuota kasir (1-3 per toko), manajemen user global, upload foto produk, dan laporan analytics tersentralisasi.
   - **Kasir**: Fast-checkout visual grid + **CRUD Produk Toko**, locked ke Toko & slot terminal kasir (Kasir 1, 2, atau 3).
   - **User**: Mode Self-Service Kiosk / E-Menu yang dapat diakses pelanggan via scan QR web browser.
7. **Multi-Payment Channel**:
   - Cash (Tunai + kalkulator kembalian cepat), Dynamic/Static QRIS, dan Payment Gateway (GoPay, OVO, Dana, ShopeePay, Bank Virtual Account).

---

## 2. Arsitektur Dual Database, Cloudinary & Engine Sinkronisasi

```mermaid
graph TD
    A[Admin / Kasir Upload Foto Produk] -->|API Upload Tanpa Kartu Kredit| B[Cloudinary Image CDN]
    B -->|URL Terkompresi WebP| C[Firebase Cloud Firestore]
    
    D[Layar Kasir Web / Mobile / Kiosk] -->|Check Local Cache| E{Gambar Ter-cache di Storage?}
    E -->|Ya - Offline/Online| F[Load dari Storage Lokal HP/Browser]
    E -->|Belum - First Load| G[Download via Cloudinary CDN & Simpan Cache]
    
    H[CRUD Item Toko & Transaksi Kasir] --> I[Sync Manager Engine]
    I -->|Check Connection| J{Internet Online?}
    
    J -->|Ya - Online| C
    J -->|Simpan Lokal Cache| K[SQFlite Web/Mobile Backup DB]
    
    J -->|Tidak - Offline| K
    K -->|Status: pending_sync| L[Queue Offline]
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

## 3. Hirarki Entitas & Structure Diagram

```mermaid
graph TD
    A[Induk Perusahaan / Parent Company] -->|Membawahi| B[Toko / Cabang 1]
    A -->|Membawahi| C[Toko / Cabang 2]
    A -->|Membawahi| D[Toko / Cabang N]

    B -->|Kuota Max 1-3| B1[Terminal Kasir 1]
    B -->|Kuota Max 1-3| B2[Terminal Kasir 2]
    B -->|Kuota Max 1-3| B3[Terminal Kasir 3]

    C -->|Kuota Max 1-3| C1[Terminal Kasir 1]
    C -->|Kuota Max 1-3| C2[Terminal Kasir 2]
```

### 3.1 Spesifikasi Matriks Hak Akses & Hirarki (Access Control Matrix)

```mermaid
graph TD
    A[Sistem QuickPOS v2.6] --> B[Admin Induk]
    A --> C[Kasir Cabang]
    A --> D[User / Customer]

    %% Hak Akses Admin
    B --> B1[CRUD Induk Usaha & Toko Cabang]
    B --> B2[Set Kuota Kasir 1-3 per Toko]
    B --> B3[CRUD User Global & Assign Role/Toko]
    B --> B4[CRUD Semua Produk Master Global]
    B --> B5[Laporan Analytics Konsolidasi Induk]

    %% Hak Akses Kasir
    C --> C1[Express Checkout POS Grid Visual]
    C --> C2[CRUD Produk / Item Khusus Toko-nya]
    C --> C3[Upload Foto Produk Toko ke Cloudinary]
    C --> C4[Metode Bayar: Cash/QRIS/Payment Gateway]
    C --> C5[Cetak Struk Thermal Bluetooth/USB/Browser]

    %% Hak Akses User
    D --> D1[Mode Self-Service Kiosk / E-Menu Web]
    D --> D2[Pilih Katalog & Buat Draft Order]
    D --> D3[Kirim Order ke Terminal Kasir]
```

| Fitur / Modul | Level Data | Admin Induk | Kasir Cabang | User (Kiosk/Staf) |
| :--- | :--- | :---: | :---: | :---: |
| **Kelola Induk Usaha (`companies`)** | Level Induk | ✅ Full Control | ❌ No Access | ❌ No Access |
| **Manajemen Toko (CRUD Toko Cabang)** | Level Cabang | ✅ Full Control | ❌ Locked Toko-nya | ❌ View Only |
| **Konfigurasi Kuota Kasir (1-3 Slot)**| Level Cabang | ✅ Full Control | ❌ No Access | ❌ No Access |
| **Manajemen Pengguna & Account** | Level User | ✅ Full Control | ❌ No Access | ❌ No Access |
| **CRUD Produk Master Global** | Katalog Master | ✅ Semua Toko | ❌ Locked Toko-nya | ❌ View Only |
| **CRUD Produk / Item Toko Sendiri** | Katalog Toko | ✅ Ya | ✅ Ya (Toko-nya) | ❌ View Only |
| **Upload Foto Produk ke Cloudinary** | Media Cloud | ✅ Ya | ✅ Ya | ❌ No Access |
| **Akses Terminal Kasir & Transaksi** | Transaksi POS | ✅ Ya | ✅ Ya (Locked Toko) | ❌ No Access |
| **Proses Pembayaran (Cash/QRIS/Gateway)**| Transaksi POS | ✅ Ya | ✅ Ya | ❌ Draft Order |
| **Mode Offline SQFlite Backup & Cache**| System Engine | ✅ Auto | ✅ Auto | ✅ Auto |
| **Cetak Struk (Bluetooth/USB/Web)** | Output POS | ✅ Ya | ✅ Ya | ❌ No Access |
| **Laporan Finansial Konsolidasi** | Analytics | ✅ Semua Cabang | ❌ Shift Toko-nya | ❌ No Access |

---

## 4. Manajemen Toko & Kuota Kasir (Store & Terminal Management)

### 4.1 Aturan Bisnis (Business Rules)
1. **Hirarki Induk - Cabang**: Setiap Toko Cabang (`stores`) wajib terikat pada 1 Induk Usaha (`company_id`).
2. **CRUD Toko Cloud**: Admin Induk dapat mendaftarkan Toko baru di Firebase Firestore (Nama Toko, Kode Toko, Alamat, No. Telp, Header/Footer Struk, Kuota Max Kasir: 1, 2, atau 3).
3. **Pembatasan Terminal Kasir (Validasi Dual Layer)**:
   - Kuota Max Kasir diset per toko: **1, 2, atau 3 Kasir**.
   - Sistem memvalidasi jumlah akun kasir aktif terdaftar baik di Firestore Collection `users` maupun tabel lokal `users`. Jika Toko A diset max 2 kasir, pembuatan akun kasir ke-3 untuk Toko A akan ditolak oleh validator.
4. **Isolation Data Produk & Transaksi**:
   - Kasir Toko A dapat menambah & mengedit produk Toko A, namun tidak dapat mengubah produk Toko B.
   - Setiap transaksi mencantumkan `company_id`, `store_id`, dan `cashier_number` (1, 2, atau 3).

### 4.2 Sequence Diagram Pendaftaran Toko & Alokasi Kasir (Admin Flow)

```mermaid
sequenceDiagram
    autonumber
    actor Admin
    participant UI as Admin Web/Mobile App
    participant FS as Cloud Firestore
    participant DB as SQFlite Backup
    
    Admin->>UI: Input Data Toko Baru (cth: Toko Gacoan Cabang A, Max Kasir: 3)
    UI->>FS: Add Document to 'stores' (company_id, name, max_cashiers: 3)
    FS-->>UI: Store ID Registered
    UI->>DB: INSERT INTO stores (firestore_id, company_id, name, max_cashiers)
    
    Admin->>UI: Buat Akun Kasir (Pilih Toko: Cabang A, Assign Slot: Kasir 1)
    UI->>FS: COUNT(users WHERE store_id = A AND role = 'kasir')
    FS-->>UI: Current Count = 0 (Limit: 3)
    UI->>FS: Add Document to 'users' (company_id, store_id, role: 'kasir', cashier_number: 1)
    UI->>DB: INSERT INTO users (company_id, store_id, role, cashier_number)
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
* **Shortcut Kelola Item Toko**: Tombol cepat untuk Kasir menambah/edit produk khusus di Tokonya.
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

## 6. Integrasi Cloudinary Image Hosting & Local Caching

### 6.1 Spesifikasi Integration Cloudinary & Local Image Cache

| Komponen | Provider / Library | Fungsi Utama | Keterangan Biaya |
| :--- | :--- | :--- | :--- |
| **Cloud Image Host** | Cloudinary (`cloudinary_public`) | Menyimpan foto produk master dari Admin/Kasir & meng-generate URL terkompresi otomatis. | **100% Gratis Selamanya** (25 GB/bln, Tanpa Kartu Kredit). |
| **Cloud Database** | Firebase Cloud Firestore | Menyimpan data teks produk (nama, harga, `image_url` Cloudinary). | Free Tier Spark Plan. |
| **Local Image Cache** | Flutter `cached_network_image` | Menyimpan file fisik gambar di disk HP agar dapat diakses tanpa koneksi internet (*offline*). | Internal Storage HP / Disk Cache. |
| **Backup Database** | SQFlite (SQLite) | Menyimpan data katalog & transaksi lokal saat offline. | 100% Offline Lokal. |

---

## 7. Skema Database Hybrid Hirarki (Firebase Firestore Collections + SQFlite DDL)

### 7.1 Koleksi Firebase Cloud Firestore (Primary DB)

```
Firebase Firestore Root
├── companies (Collection - Induk Usaha)
│   └── {companyId} (Document): { code, name, owner_name, email, created_at }
│
├── stores (Collection - Toko Cabang)
│   └── {storeId} (Document): {
          company_id, code, name, address, phone,
          max_cashiers: 3, created_at
        }
│
├── users (Collection - User & Kasir)
│   └── {userId} (Document): {
          company_id, store_id, email, name, role: 'admin'|'kasir'|'user',
          cashier_number: 1..3, is_active
        }
│
├── categories (Collection - Kategori Produk)
│   └── {categoryId} (Document): { company_id, name, icon_name, created_at }
│
├── products (Collection - Produk Master/Toko)
│   └── {productId} (Document): {
          company_id, store_id, category_id, barcode, name,
          sell_price, buy_price, stock, min_stock, unit,
          image_url, cloudinary_public_id, created_by_role, created_at
        }
│
└── transactions (Collection - Transaksi POS)
    └── {transactionId} (Document): {
          invoice_number, company_id, store_id, cashier_user_id, cashier_name, cashier_number,
          transaction_date, total_amount, discount_amount, tax_amount, grand_total,
          pay_amount, change_amount, payment_method, payment_channel, payment_gateway_ref,
          status, sync_status: 'synced', created_at
        }
```

### 7.2 Tabel SQFlite Backup (`DatabaseHelper.dart` - Web & Mobile DDL)

```sql
-- 1. Tabel Companies (Induk Usaha)
CREATE TABLE companies (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    firestore_id TEXT UNIQUE,
    code TEXT UNIQUE NOT NULL,
    name TEXT NOT NULL,
    owner_name TEXT,
    created_at TEXT NOT NULL
);

-- 2. Tabel Stores (Toko Cabang - Terikat ke 1 Induk)
CREATE TABLE stores (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    firestore_id TEXT UNIQUE,
    company_id INTEGER NOT NULL, -- FK ke Induk Usaha
    code TEXT UNIQUE NOT NULL,
    name TEXT NOT NULL,
    address TEXT,
    phone TEXT,
    max_cashiers INTEGER NOT NULL DEFAULT 3, -- Limit 1, 2, atau 3 Kasir
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    FOREIGN KEY (company_id) REFERENCES companies (id) ON DELETE CASCADE
);

-- 3. Tabel Users (Sistem Role & Cashier Slot)
CREATE TABLE users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    firestore_id TEXT UNIQUE,
    company_id INTEGER,
    store_id INTEGER,
    name TEXT NOT NULL,
    username TEXT UNIQUE NOT NULL,
    pin_hash TEXT NOT NULL,
    role TEXT NOT NULL, -- 'admin', 'kasir', 'user'
    cashier_number INTEGER, -- 1, 2, atau 3 (jika role = kasir)
    is_active INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL,
    FOREIGN KEY (company_id) REFERENCES companies (id) ON DELETE SET NULL,
    FOREIGN KEY (store_id) REFERENCES stores (id) ON DELETE SET NULL
);

-- 4. Tabel Categories (Backup Lokal)
CREATE TABLE categories (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    firestore_id TEXT UNIQUE,
    company_id INTEGER,
    name TEXT NOT NULL,
    icon_name TEXT DEFAULT 'category',
    created_at TEXT NOT NULL,
    FOREIGN KEY (company_id) REFERENCES companies (id) ON DELETE SET NULL
);

-- 5. Tabel Products (Backup Lokal dengan Support Store ID & Cloudinary)
CREATE TABLE products (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    firestore_id TEXT UNIQUE,
    company_id INTEGER,
    store_id INTEGER, -- Nullable (Master Induk) atau store_id Toko Kasir
    category_id INTEGER,
    barcode TEXT UNIQUE,
    name TEXT NOT NULL,
    buy_price REAL NOT NULL DEFAULT 0.0,
    sell_price REAL NOT NULL DEFAULT 0.0,
    stock INTEGER NOT NULL DEFAULT 0,
    min_stock INTEGER NOT NULL DEFAULT 5,
    unit TEXT DEFAULT 'pcs',
    image_url TEXT, -- Cloudinary URL
    local_image_path TEXT, -- Internal Storage File Path (Cache)
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    FOREIGN KEY (company_id) REFERENCES companies (id) ON DELETE CASCADE,
    FOREIGN KEY (store_id) REFERENCES stores (id) ON DELETE CASCADE,
    FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
);

-- 6. Tabel Transactions (Lokal Backup & Queue Sync)
CREATE TABLE transactions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    firestore_id TEXT UNIQUE,
    company_id INTEGER NOT NULL,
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
    FOREIGN KEY (company_id) REFERENCES companies (id),
    FOREIGN KEY (store_id) REFERENCES stores (id),
    FOREIGN KEY (cashier_user_id) REFERENCES users (id)
);

-- 7. Tabel Transaction Items (Backup Lokal)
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

## 8. Rencana Implementasi Tahap Demi Tahap (Roadmap & Milestones)

```mermaid
gantt
    title Timeline Eksekusi QuickPOS v2.6 (Cross-Platform Master)
    dateFormat  YYYY-MM-DD
    section Phase 1: Core Dual DB & Cloudinary Setup
    Migrasi SQLite v2.0 & Firebase Core   :active, p1, 2026-08-24, 2d
    Service Cloudinary & Offline Sync     :p2, after p1, 2d
    section Phase 2: Role Admin & Multi-Platform Web
    Layar CRUD Induk, Toko & Limit Kasir  :p3, after p2, 3d
    Manajemen User & Upload Foto Produk   :p4, after p3, 2d
    section Phase 3: Express Kasir & Payment Gateway
    UI POS Visual Grid (Gacoan Style)    :p5, after p4, 3d
    CRUD Item oleh Kasir & Payment Modal  :p6, after p5, 3d
    section Phase 4: Web Deployment & Testing
    Testing Web Browser & Mobile          :p7, after p6, 2d
    Final Verification                    :p8, after p7, 2d
```

---

## 9. Rencana Pengujian & Verifikasi (Verification Plan)

### 9.1 Automated Verification
1. Test linting & sintaks Flutter Cross-Platform:
   ```powershell
   flutter analyze
   ```
2. Build Web Release Verification:
   ```powershell
   flutter build web --release
   ```

### 9.2 Manual Verification Scenario
1. **Pengujian Hirarki Induk - Cabang**:
   - Daftarkan Induk Usaha "PT Gacoan Indonesia".
   - Tambah Toko Cabang 1 ("Cabang Dago") & Toko Cabang 2 ("Cabang Sudirman") di bawah Induk "PT Gacoan Indonesia".
   - Pastikan Admin Induk dapat memantau kedua cabang, sementara Kasir Cabang Dago hanya dapat mengakses transaksi & produk Cabang Dago.
2. **Pengujian CRUD Produk oleh Kasir**:
   - Login Kasir 1 Cabang Dago $\rightarrow$ Tambah item "Es Pocong", upload foto via Cloudinary.
   - Pastikan item terikat ke `store_id = Cabang Dago` dan tidak bisa di-edit oleh Kasir Cabang Sudirman.
3. **Pengujian Offline Image Caching**:
   - Buka menu kasir saat online $\rightarrow$ Gambar ter-load dari Cloudinary.
   - Matikan koneksi internet (Airplane Mode) $\rightarrow$ Buka kembali menu kasir.
   - Pastikan gambar produk tetap muncul instan dari cache disk HP/Browser.
4. **Pengujian Sync Hybrid Offline $\rightarrow$ Online**:
   - Matikan koneksi internet $\rightarrow$ Lakukan transaksi 2 item di Kasir 1.
   - Verifikasi transaksi tersimpan di SQFlite lokal dengan `sync_status = 'pending_sync'`.
   - Nyalakan kembali internet $\rightarrow$ Verifikasi transaksi otomatis masuk ke Firebase Firestore dan status lokal berubah menjadi `'synced'`.

---

## 10. Ringkasan & Persetujuan Dokumen

Dokumen PRD v2.6 ini adalah **Dokumen Spesifikasi Utuh & Lengkap (Master Comprehensive PRD)** yang mempertahankan dan menggabungkan seluruh fitur:
- **Struktur Hirarki**: 1 Induk Usaha (`companies`) $\rightarrow$ Membawahi Banyak Toko Cabang (`stores`) $\rightarrow$ Max 1-3 Kasir per Toko Cabang.
- **Kasir Store-Level CRUD**: Kasir dapat mengelola item produk khusus di Tokonya sendiri.
- **Web Browser & Mobile Cross-Platform** (Dapat dijalankan via Chrome/Edge di PC maupun HP/Tablet).
- **Cloudinary CDN**: Host foto produk **100% Gratis Selamanya tanpa Kartu Kredit** + Local Cache.
- **Firebase Cloud Firestore & Auth**: Database online terpusat & autentikasi 3 Role (`Admin`, `User`, `Kasir`).
- **SQFlite (`sqflite_common_ffi_web`)**: Mesin cadangan lokal & offline sync queue.
- **Kasir Express Visual Grid** (Mie Gacoan / FamilyMart Style) dengan Cash, QRIS, dan Payment Gateway.

Dokumen ini tersimpan secara resmi di file [`prd_v2.md`](file:///c:/Users/agung/pos%20kasir/prd_v2.md) sebagai panduan utama teknis pengembangan.
