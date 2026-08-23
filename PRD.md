# Product Requirement Document (PRD)
## Aplikasi Mobile POS Kasir (Offline-First)

---

| Parameter | Keterangan |
| :--- | :--- |
| **Nama Produk** | QuickPOS Mobile (POS Kasir Pintar) |
| **Versi Dokumen** | 1.0.0 |
| **Status** | Final Draft / Ready for Development |
| **Target Platform** | Android & iOS |
| **Tech Stack Utama** | Flutter (Dart), SQFlite (SQLite), Provider / Riverpod |
| **Fitur Utama** | Offline-first POS, Scanner Barcode, Cetak Struk Bluetooth ESC/POS, Laporan Penjualan & Stok |

---

## 1. Ringkasan Eksekutif (Executive Summary)

### 1.1 Latar Belakang
Banyak Usaha Mikro, Kecil, dan Menengah (UMKM) serta toko ritel/pet shop membutuhkan sistem kasir yang handal, cepat, dan tidak bergantung pada koneksi internet (offline-first). Solusi berbasis cloud sering mengalami kendala ketika sinyal tidak stabil atau terdapat biaya berlangganan bulanan yang memberatkan.

### 1.2 Tujuan Produk
Membangun aplikasi **Mobile Point of Sale (POS)** berperforma tinggi yang berjalan secara **100% lokal** di perangkat Android/iOS dengan **SQFlite** sebagai mesin database utama. Aplikasi ini dirancang intuitif, memiliki transisi cepat, mendukung pemindaian barcode kamera, cetak struk via printer thermal Bluetooth, serta menyajikan laporan keuangan & stok secara akurat.

---

## 2. Target Pengguna & Persona (User Personas)

```mermaid
graph TD
    A[Pengguna Aplikasi] --> B[Pemilik Toko / Admin]
    A --> C[Kasir / Staf]
    
    B --> B1[Kelola Katalog & Harga]
    B --> B2[Lihat Laporan Keuangan & Profit]
    B --> B3[Backup / Restore Data]
    B --> B4[Kelola Pengaturan Toko & PIN]
    
    C --> C1[Input Transaksi Penjualan]
    C --> C2[Scan Barcode Produk]
    C --> C3[Cetak Struk Thermal]
    C --> C4[Cek Stok Barang]
```

### 2.1 Pemilik Toko (Admin)
* **Tujuan**: Memantau perkembangan omzet, laba rugi, kontrol persediaan barang, serta mengatur harga dan profil toko.
* **Kebutuhan**: Laporan ringkas dan transparan, ekspor laporan ke PDF/Excel, serta perlindungan data dengan PIN Admin.

### 2.2 Kasir (Cashier)
* **Tujuan**: Memproses transaksi pelanggan dengan sangat cepat tanpa hambatan delay/lag.
* **Kebutuhan**: Antarmuka kasir yang sederhana, keranjang belanja dinamis, kalkulator kembalian otomatis, scan barcode cepat, dan kemudahan cetak struk.

---

## 3. Arsitektur Sistem & Skema Database (SQFlite)

### 3.1 Arsitektur Aplikasi (Offline-First Layered Architecture)

```
+-------------------------------------------------------+
|                 PRESENTATION LAYER                    |
|  (Flutter Widgets, UI Components, Screens, Themes)    |
+-------------------------------------------------------+
                           |
                           v
+-------------------------------------------------------+
|               STATE MANAGEMENT LAYER                  |
|     (Riverpod / Provider - Cart, Product, Sales)      |
+-------------------------------------------------------+
                           |
                           v
+-------------------------------------------------------+
|                 REPOSITORY LAYER                      |
| (Abstract Interfaces: ProductRepo, TransactionRepo)   |
+-------------------------------------------------------+
                           |
                           v
+-------------------------------------------------------+
|                 DATA LAYER                            |
|  (DatabaseHelper, SQFlite DAOs, Bluetooth Printers)   |
+-------------------------------------------------------+
                           |
                           v
+-------------------------------------------------------+
|                LOCAL STORAGE SYSTEM                   |
| (SQFlite DB file: pos_database.db, Shared Preferences)|
+-------------------------------------------------------+
```

---

### 3.2 Diagram Hubungan Entitas / ERD Database SQFlite

```mermaid
erDiagram
    CATEGORIES ||--o{ PRODUCTS : contains
    PRODUCTS ||--o{ TRANSACTION_ITEMS : included_in
    TRANSACTIONS ||--|{ TRANSACTION_ITEMS : detail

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
        string created_at
        string updated_at
    }

    TRANSACTIONS {
        int id PK
        string invoice_number
        string transaction_date
        double total_amount
        double discount_amount
        double tax_amount
        double grand_total
        double pay_amount
        double change_amount
        string payment_method
        string status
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
    }

    STORE_SETTINGS {
        int id PK
        string store_name
        string store_address
        string store_phone
        string receipt_footer
        string admin_pin
        string created_at
    }
```

---

### 3.3 Struktur Tabel & Query DDL SQFlite (`DatabaseHelper.dart`)

```sql
-- 1. Tabel Kategori
CREATE TABLE categories (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    icon_name TEXT DEFAULT 'category',
    created_at TEXT NOT NULL
);

-- 2. Tabel Produk
CREATE TABLE products (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    category_id INTEGER,
    barcode TEXT UNIQUE,
    name TEXT NOT NULL,
    buy_price REAL NOT NULL DEFAULT 0.0,
    sell_price REAL NOT NULL DEFAULT 0.0,
    stock INTEGER NOT NULL DEFAULT 0,
    min_stock INTEGER NOT NULL DEFAULT 5,
    unit TEXT DEFAULT 'pcs',
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
);

-- 3. Tabel Transaksi (Header)
CREATE TABLE transactions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    invoice_number TEXT UNIQUE NOT NULL,
    transaction_date TEXT NOT NULL,
    total_amount REAL NOT NULL,
    discount_amount REAL DEFAULT 0.0,
    tax_amount REAL DEFAULT 0.0,
    grand_total REAL NOT NULL,
    pay_amount REAL NOT NULL,
    change_amount REAL NOT NULL,
    payment_method TEXT NOT NULL, -- 'cash', 'qris', 'transfer'
    status TEXT NOT NULL DEFAULT 'completed', -- 'completed', 'void'
    cashier_name TEXT DEFAULT 'Kasir Utama',
    notes TEXT,
    created_at TEXT NOT NULL
);

-- 4. Tabel Detail Transaksi (Item)
CREATE TABLE transaction_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    transaction_id INTEGER NOT NULL,
    product_id INTEGER NOT NULL,
    product_name TEXT NOT NULL,
    buy_price REAL NOT NULL,
    sell_price REAL NOT NULL,
    quantity INTEGER NOT NULL,
    subtotal REAL NOT NULL,
    FOREIGN KEY (transaction_id) REFERENCES transactions (id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE RESTRICT
);

-- 5. Tabel Pengaturan Toko
CREATE TABLE store_settings (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    store_name TEXT NOT NULL DEFAULT 'Toko Saya',
    store_address TEXT DEFAULT '',
    store_phone TEXT DEFAULT '',
    receipt_footer TEXT DEFAULT 'Terima kasih atas kunjungan Anda!',
    admin_pin TEXT DEFAULT '123456',
    created_at TEXT NOT NULL
);
```

---

## 4. Spesifikasi Fitur Utama (Functional Requirements)

### 4.1 Modul Manajemen Produk & Stok (Inventory Management)
* **F-4.1.1 CRUD Produk**:
  * Menambah, mengedit, dan menghapus data barang (Nama, Barcode, Kategori, Harga Beli, Harga Jual, Stok, Min. Stok, Satuan).
* **F-4.1.2 Pemindai Barcode (Camera Barcode Scanner)**:
  * Menggunakan pustaka `mobile_scanner` untuk scan cepat kode batang (EAN-13, UPC, Code128, QR Code).
  * Fitur pencarian otomatis produk saat barcode terdeteksi.
* **F-4.1.3 Peringatan Stok Minimum**:
  * Indikator visual (badge merah/kuning) untuk barang yang mendekati atau di bawah `min_stock`.
* **F-4.1.4 Manajemen Kategori**:
  * Pengelompokan produk berdasarkan kategori untuk memudahkan navigasi cepat di layar kasir.

### 4.2 Modul Layar Kasir & Checkout (POS Cart & Billing)
* **F-4.2.1 Katalog Interaktif & Pencarian**:
  * Grid/List view produk dengan pencarian kata kunci dan filter kategori instant.
* **F-4.2.2 Keranjang Belanja Dinamis**:
  * Menambah/mengurangi jumlah produk (`qty`), mengubah harga kustom/diskon per baris jika diizinkan, serta menghapus item dari keranjang.
* **F-4.2.3 Kalkulasi Otomatis**:
  * Penghitungan otomatis Subtotal, Diskon Transaksi (Nominal/Persen), Pajak (PPN %), Grand Total, serta Kembalian berdasarkan nominal uang tunai yang dimasukkan.
* **F-4.2.4 Preset Uang Pas & Uang Pecahan**:
  * Tombol pintas pecahan uang tunai (misal: Rp 10.000, Rp 20.000, Rp 50.000, Rp 100.000, Uang Pas).
* **F-4.2.5 Pembayaran Multi-Metode**:
  * Dukungan metode pembayaran Tunai (*Cash*), QRIS Manual (menampilkan gambar QR statis toko), dan Transfer Bank.

### 4.3 Modul Pencetakan Struk & Struk Digital (Receipt & Bluetooth Thermal Printer)
* **F-4.3.1 Integrasi Bluetooth ESC/POS Printer**:
  * Koneksi ke Printer Thermal Bluetooth ukuran 58mm atau 80mm menggunakan paket `blue_thermal_printer` atau `flutter_pos_printer_platform`.
  * Auto-reconnect dan status indikator koneksi printer di header/settings.
* **F-4.3.2 Kustomisasi Struk**:
  * Menampilkan Nama Toko, Alamat, No. Telp, Nomor Faktur, Tanggal & Waktu, Daftar Item, Total, Pembayaran, Kembalian, Nama Kasir, dan Pesan Footer.
* **F-4.3.3 Kirim Struk Digital (Share Receipt)**:
  * Fitur ekspor/share struk sebagai teks rapi atau gambar/PDF langsung ke WhatsApp / Email pelanggan.

### 4.4 Modul Riwayat Transaksi & Pembatalan (Sales History & Void)
* **F-4.4.1 Daftar Transaksi**:
  * Menampilkan riwayat transaksi lengkap dengan filter tanggal, pencarian nomor faktur, dan status.
* **F-4.4.2 Cetak Ulang Struk (Reprint Receipt)**:
  * Fitur mencetak ulang struk transaksi lama kapan saja.
* **F-4.4.3 Pembatalan Transaksi (Void Transaction)**:
  * Pembatalan transaksi wajib memerlukan autentikasi PIN Admin.
  * Pembatalan akan mengembalikan stok produk (*stock restore*) secara otomatis ke tabel `products`.

### 4.5 Modul Laporan Penjualan & Analitik (Reports & Financial Dashboard)
* **F-4.5.1 Dashboard Ringkasan**:
  * Widget statistik: Total Omzet Penjualan, Total Transaksi, Laba Bersih (Profit = (Harga Jual - Harga Beli) x Qty), dan Barang Terlaris (*Top Selling Items*).
* **F-4.5.2 Grafik Trend Penjualan**:
  * Grafik visual interaktif harian/bulanan menggunakan `fl_chart`.
* **F-4.5.3 Ekspor Laporan**:
  * Ekspor data transaksi dan rekapitulasi ke format **Excel (.xlsx / .csv)** dan **PDF Report** untuk keperluan pembukuan.

### 4.6 Modul Pengaturan Toko & Keamanan Data (Settings & Backup)
* **F-4.6.1 Profil Toko**:
  * Mengedit nama toko, alamat, nomor telepon, dan teks footer struk.
* **F-4.6.2 Keamanan PIN**:
  * Pengaturan PIN Admin (6 digit) untuk mengunci fitur penting seperti Laporan Keuangan, Edit Stok, dan Void Transaksi.
* **F-4.6.3 Backup & Restore Database Lokal**:
  * Fitur **Backup Database** (.db / JSON) ke folder lokal perangkat / Google Drive manual.
  * Fitur **Restore Database** untuk memulihkan data saat berganti perangkat.

---

## 5. Kebutuhan Non-Fungsional (Non-Functional Requirements)

### 5.1 Performa (Performance)
* **Waktu Respon Layar Kasir**: Penambahan item ke keranjang dan pencarian produk harus merespons di bawah **100ms**.
* **Kecepatan Query SQFlite**: Penggunaan indeks pada kolom `barcode`, `category_id`, dan `invoice_number` untuk memastikan pencarian data tetap instan meskipun terdapat puluhan ribu data produk/transaksi.
* **Cold Start App**: Waktu loading awal aplikasi di bawah **2 detik**.

### 5.2 Keandalan & Offline-First (Reliability)
* **100% Fungsi Offline**: Seluruh proses bisnis (kasir, stok, laporan, cetak struk) harus berjalan tanpa membutuhkan koneksi internet.
* **Integritas Transaksi**: Menggunakan fitur `db.transaction()` pada SQFlite untuk menjamin *ACID compliance* saat menyimpan transaksi dan mengurangi stok barang. Jika terjadi kegagalan sistem di tengah simpan, perubahan otomatis di-*rollback*.

### 5.3 Antarmuka & Kemudahan Penggunaan (UI/UX)
* **Desain Modern & Responsif**: Mendukung mode layar Smartphone (Portrait) dan Tablet (Landscape dengan split-screen kasir).
* **Vibrant Modern Palette**:
  * Primary Color: `Emerald Green (#059669)` / `Teal (#0D9488)`
  * Dark Surface: `Charcoal Slate (#0F172A)`
  * Accent Color: `Amber (#F59E0B)` untuk diskon & alert.
* **Kerapian Tipografi**: Menggunakan font modern dari Google Fonts (misal: *Inter* atau *Outfit*).

---

## 6. Daftar Dependency Package Flutter yang Direkomendasikan

```yaml
dependencies:
  flutter:
    sdk: flutter

  # Database Lokal & Persistence
  sqflite: ^2.3.0
  path: ^1.8.3
  shared_preferences: ^2.2.2

  # State Management
  flutter_riverpod: ^2.4.9 # Atau provider: ^6.1.1

  # Pemindai Barcode Kamera
  mobile_scanner: ^3.5.5

  # Bluetooth Printer Thermal (ESC/POS)
  blue_thermal_printer: ^1.2.3
  esc_pos_utils_updated: ^2.0.1

  # Visualisasi Grafik & Chart
  fl_chart: ^0.66.2

  # Format Tanggal & Mata Uang
  intl: ^0.19.0

  # Share & Export File
  excel: ^4.0.0
  pdf: ^3.10.7
  printing: ^5.11.1
  path_provider: ^2.1.2
  share_plus: ^7.2.1

  # UI Enhancement & Icons
  google_fonts: ^6.1.0
  lucide_icons: ^0.257.0
  flutter_spinkit: ^5.2.0
```

---

## 7. Rencana Rilis & Milestone Pengembangan (Development Roadmap)

```mermaid
gantt
    title Roadmap Pengembangan Mobile POS Kasir
    dateFormat  YYYY-MM-DD
    section Fase 1: Fondasi
    Setup Project & Architecture        :done, f1_1, 2026-09-01, 3d
    Skema SQFlite & DatabaseHelper     :done, f1_2, after f1_1, 4d

    section Fase 2: Katalog & Stok
    CRUD Produk & Kategori              :active, f2_1, after f1_2, 5d
    Integrasi Barcode Scanner Kamera   :f2_2, after f2_1, 3d

    section Fase 3: Modul POS & Kasir
    Layar POS & Keranjang Belanja       :f3_1, after f2_2, 6d
    Modul Pembayaran & Kalkulasi        :f3_2, after f3_1, 4d

    section Fase 4: Struk & Laporan
    Integrasi Bluetooth Thermal Printer :f4_1, after f3_2, 5d
    Dashboard Laporan & Ekspor Excel    :f4_2, after f4_1, 5d

    section Fase 5: Keamanan & Polishing
    Sistem PIN Admin & Backup/Restore   :f5_1, after f4_2, 4d
    Testing UI/UX & Final Polishing     :f5_2, after f5_1, 4d
```

### Detil Rencana SPRINT:
1. **Sprint 1 (Minggu 1)**: Inisialisasi proyek Flutter, pengaturan tema UI/UX, pembentukan `DatabaseHelper.dart` dengan skema SQFlite dan unit test query SQLite.
2. **Sprint 2 (Minggu 2)**: Pengembangan UI & logika CRUD Kategori, Produk, Manajemen Stok, serta pemindaian Barcode via kamera.
3. **Sprint 3 (Minggu 3)**: Pembangunan layar POS Kasir utama, manipulasi Keranjang Belanja, kalkulasi Kembalian/Diskon/Pajak, serta simpan transaksi atomik (`db.transaction`).
4. **Sprint 4 (Minggu 4)**: Pengintegrasian Bluetooth Thermal Printer (ESC/POS), pembuatan modul cetak struk, dan perancangan Dashboard Laporan Penjualan + Ekspor Data.
5. **Sprint 5 (Minggu 5)**: Modul Keamanan PIN Admin, Backup & Restore Database lokal, pengujian performa offline, serta bug fixing & final polishing.

---

## 8. Kriteria Penerimaan (Acceptance Criteria)

* [ ] Aplikasi dapat berjalan **100% offline** tanpa error jaringan.
* [ ] Data produk, transaksi, dan stok tersimpan secara efisien dan konsisten pada database SQFlite lokal.
* [ ] Pemindaian barcode kamera bekerja secara presisi dan menambahkan produk ke keranjang kasir kurang dari 1 detik.
* [ ] Transaksi yang disimpan otomatis memotong stok barang secara atomik (menggunakan `db.transaction`).
* [ ] Struk belanja dapat dicetak dengan rapi melalui printer thermal Bluetooth 58mm/80mm.
* [ ] Laporan keuangan menghitung Omzet dan Laba Bersih (Profit) secara akurat berdasarkan HPP (Harga Beli) vs Harga Jual.
* [ ] Fitur pembatalan transaksi (*Void*) memerlukan PIN Admin dan berhasil memulihkan (*restore*) jumlah stok barang.
* [ ] File backup database SQLite dapat diekspor dan di-restore tanpa ada korupsi data.

---
*Dokumen ini dapat disesuaikan dan dikembangkan lebih lanjut sesuai kebutuhan spesifik bisnis atau jenis toko (misal: Pet Shop, Minimarket, Restoran, Toko Pakaian).*
