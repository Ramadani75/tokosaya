# 📋 BLUEPRINT ARSITEKTUR & PANDUAN PENGEMBANGAN APLIKASI
## **TokoSaya - Sistem POS & Manajemen Stok Warung Madura**

---

## 📌 DAFTAR ISI
1. [Ringkasan Eksekutif & Identitas Aplikasi](#1-ringkasan-eksekutif--identitas-aplikasi)
2. [Arsitektur Sistem & Data Flow](#2-arsitektur-sistem--data-flow)
3. [Struktur Direktori & Modul Proyek](#3-struktur-direktori--modul-proyek)
4. [Spesifikasi Fitur & Logika Bisnis](#4-spesifikasi-fitur--logika-bisnis)
   - [4.1 Autentikasi & Validasi Database Pengguna](#41-autentikasi--validasi-database-pengguna)
   - [4.2 Manajemen Produk & Standardisasi Kategori](#42-manajemen-produk--standardisasi-kategori)
   - [4.3 Kasir & Transaksi Penjualan (POS)](#43-kasir--transaksi-penjualan-pos)
   - [4.4 Inventaris & Manajemen Stok](#44-inventaris--manajemen-stok)
   - [4.5 Laporan Keuangan & Analitik](#45-laporan-keuangan--analitik)
   - [4.6 Pengaturan Toko & Printer Struk Thermal](#46-pengaturan-toko--printer-struk-thermal)
5. [Skema Database & Struktur Model Data](#5-skema-database--struktur-model-data)
6. [Analisis Kesenjangan (Gap Analysis) & Hal yang Perlu Diperbaiki](#6-analisis-kesenjangan-gap-analysis--hal-yang-perlu-diperbaiki)
7. [Rekomendasi Roadmap Pengembangan Selanjutnya](#7-rekomendasi-roadmap-pengembangan-selanjutnya)

---

## 1. RINGKASAN EKSEKUTIF & IDENTITAS APLIKASI

| Properti | Keterangan |
| :--- | :--- |
| **Nama Aplikasi** | TokoSaya (POS Toko Madura Cak Arip) |
| **Framework** | Flutter 3.x (Dart SDK ^3.13.7) |
| **Platform Target** | Android, Windows Desktop, Web, iOS |
| **Arsitektur State** | Provider Pattern (`MultiProvider`, `PosProvider`) |
| **Penyimpanan Lokal** | `SharedPreferences` (Offline-first persistence) |
| **Backend & Cloud** | Firebase Core, Firebase Auth, Cloud Firestore |
| **Tema Desain** | Madura Heritage Tone (Maroon `#800024`, Gold/Orange accent, Clean Card UI) |

Aplikasi ini dirancang khusus untuk memfasilitasi kebutuhan operasional toko kelontong / warung sembako modern (khususnya karakteristik Warung Madura 24 jam) yang mengutamakan kecepatan input transaksi, pencarian produk cepat, pengawasan stok kritis bahan pokok, fleksibilitas metode pembayaran (Tunai, QRIS, Transfer), serta pencetakan struk termal.

---

## 2. ARSITEKTUR SISTEM & DATA FLOW

Aplikasi menggunakan pola **Layered Clean Architecture** yang disederhanakan untuk kebutuhan performa tinggi pada perangkat mobile maupun desktop:

```mermaid
graph TD
    UI[Layar UI / Screens\nLogin, Kasir, Stok, Laporan, Pengaturan]
    
    subgraph State Management & Services
        POS[PosProvider\nKatalog, Keranjang, Transaksi, Filter]
        AUTH[AuthService\nVerifikasi Google/Email, Firestore, Session]
    end
    
    subgraph Data Layer & Persistence
        SP[(SharedPreferences\nLocal Offline Cache & Settings)]
        FS[(Cloud Firestore\nKoleksi 'users', 'products', 'transactions')]
        FA[(Firebase Authentication)]
    end

    UI -->|Memanggil Aksi & Listen State| POS
    UI -->|Otentikasi Akun| AUTH
    
    POS -->|Load & Save Data Lokal| SP
    AUTH -->|Verifikasi Dokumen Terdaftar| FS
    AUTH -->|Simpan Akun Lokal| SP
    AUTH -->|Sign In / Sign Up| FA
```

### Karakteristik Dual-Mode (Hybrid Online/Offline):
1. **Mode Offline-First**: Aplikasi tetap dapat beroperasi 100% normal tanpa koneksi internet dengan memanfaatkan `SharedPreferences` sebagai basis data lokal transaksi, inventaris produk, profil toko, dan akun kasir.
2. **Mode Cloud Sync**: Ketika terhubung dengan Firebase, data pengguna otomatis tercatat di koleksi Firestore (`users`) dengan validasi integritas data server.

---

## 3. STRUKTUR DIREKTORI & MODUL PROYEK

```text
tokosaya/
├── android/                   # Konfigurasi Native Android & google-services.json
├── assets/
│   └── images/                # Aset Gambar Lokal Produk & Logo
│       ├── logo_warung.jpg    # Logo Header Toko
│       ├── minyak_bimoli.jpg  # [BARU] Foto Produk Minyak Bimoli 2L
│       ├── teh_pucuk.webp     # [BARU] Foto Produk Teh Pucuk Harum 350ml
│       └── le_minerale.jpg    # [BARU] Foto Produk Le Minerale 600ml
├── lib/
│   ├── main.dart              # Entry Point, Inisialisasi Firebase & AuthWrapper
│   ├── models/                # Struktur Entitas Data
│   │   ├── product.dart       # Model SKU Produk & Kalkulasi Margin
│   │   ├── cart_item.dart     # Model Item Keranjang Belanja
│   │   ├── transaction.dart   # Model Riwayat Transaksi & Struk
│   │   ├── store_profile.dart # Model Profil Toko & WhatsApp
│   │   └── printer_settings.dart # Model Konfigurasi Printer Thermal
│   ├── providers/
│   │   └── pos_provider.dart  # Otak Logika Kasir, Keranjang, Filter, & Stok
│   ├── services/
│   │   └── auth_service.dart  # Layanan Otentikasi, Cek Database Google/Email
│   ├── theme/
│   │   └── app_theme.dart     # Palet Warna, Tipografi Google Fonts, & Style
│   ├── utils/
│   │   └── formatters.dart    # Format Rupiah & Pecahan Kembalian Cerdas
│   ├── widgets/               # Komponen UI Reusable
│   │   ├── product_image.dart # [BARU] Render Hybrid Asset/Network Gambar
│   │   ├── responsive_frame.dart # Shell Responsif Mobile/Desktop
│   │   ├── barcode_scanner_modal.dart # Modal Scanner Barcode
│   │   ├── stock_alert_bottom_sheet.dart # Peringatan & Restok Cepat
│   │   └── thermal_receipt_widget.dart # Komponen Visual Struk Termal 58/80mm
│   └── screens/
│       ├── auth/
│       │   ├── login_screen.dart     # Login Google & Email + Proteksi Akun
│       │   └── register_screen.dart  # Registrasi Akun Baru ke Database
│       ├── home/
│       │   └── home_catalog_screen.dart # Host Navigasi & Akun Profil
│       ├── kasir/
│       │   └── kasir_screen.dart     # Layar Utama Penjualan Kasir
│       ├── checkout/
│       │   └── checkout_screen.dart  # Pembayaran Tunai, QRIS, & Transfer
│       ├── stok/
│       │   ├── stok_screen.dart      # Daftar Stok & Filter per Kategori
│       │   ├── add_edit_product_dialog.dart # Dialog Modal Tambah/Edit
│       │   └── add_edit_product_screen.dart # Layar Penuh Tambah/Edit
│       ├── laporan/
│       │   └── laporan_screen.dart   # Rekap Omset, Laba, & Produk Terlaris
│       ├── pengaturan/
│       │   └── pengaturan_screen.dart# Setting Profil Toko & Printer
│       └── receipt/
│           └── receipt_screen.dart   # Tampilan Nota Selesai Bayar & Kirim WA
└── pubspec.yaml               # Dependensi & Pendaftaran Direktori Aset
```

---

## 4. SPESIFIKASI FITUR & LOGIKA BISNIS

### 4.1 Autentikasi & Validasi Database Pengguna

Sistem autentikasi telah diperbarui dengan validasi database yang ketat:

```mermaid
sequenceDiagram
    actor User as Pengguna
    participant Login as LoginScreen
    participant Auth as AuthService
    participant DB as Firestore & Local DB
    participant Home as HomeCatalogScreen

    User->>Login: Klik "Lanjutkan dengan Google" / Input Email
    Login->>Auth: Minta Verifikasi Akun (Email / UID)
    Auth->>DB: Cek apakah akun terdaftar di 'users' / 'registered_users'?
    
    alt Akun Belum Terdaftar
        DB-->>Auth: False (Data tidak ditemukan)
        Auth->>Auth: Batalkan Sesi & SignOut
        Auth-->>Login: Lempar UserNotRegisteredException
        Login-->>User: Tampilkan Dialog "Belum Mempunyai Akun" + Opsi Daftar
    else Akun Sudah Terdaftar
        DB-->>Auth: True (Data valid)
        Auth->>DB: Update lastLogin Timestamp
        Auth->>Auth: Simpan Sesi Login Aktif
        Auth-->>Login: Sukses
        Login-->>Home: Masuk ke Dashboard Utama
    end
```

#### Aturan Bisnis Autentikasi:
1. **Pencegahan Akun Tak Dikenal**: Akun Google maupun Email yang belum pernah didaftarkan **tidak bisa masuk** ke sistem.
2. **Pemberitahuan Informatif**: Muncul dialog khusus *"Belum Mempunyai Akun"* yang menjelaskan bahwa email tersebut belum terdaftar di database Toko Saya.
3. **Pendaftaran Akun Terpadu**: Di layar `RegisterScreen`, pengguna dapat mendaftar melalui:
   - **Tombol "Daftar dengan Akun Google"**: Mengambil identitas Google dan menyimpannya langsung ke Firestore serta database lokal.
   - **Formulir Email & Kata Sandi**: Menyimpan nama, email, password terenkripsi, dan tanggal pendaftaran.
4. **Siklus Logout & Re-Login**: Ketika pengguna logout, hanya token sesi aktif yang dihapus; data akun tetap tersimpan permanen di database. Saat ingin masuk kembali, pengguna cukup memilih akun yang telah didaftarkan.

---

### 4.2 Manajemen Produk & Standardisasi Kategori

Katalog produk telah dibersihkan sehingga setiap kategori memiliki konten yang akurat dan relevan:

| Kategori | Daftar Produk Bawaan | Catatan Penyesuaian |
| :--- | :--- | :--- |
| **Sembako & Beras** | - Beras Ramos Wangi 5kg<br>- Beras Setra Ramos 1kg<br>- Minyak Goreng Bimoli 2L *(Foto baru)*<br>- Telur Ayam Negeri 1kg<br>- Gula Pasir Gulaku 1kg<br>- Tepung Terigu Segitiga Biru 1kg | **Murni Sembako & Beras**. Produk mie instan/snack telah dipindahkan agar kategori ini bersih. |
| **Minuman Dingin** | - Teh Pucuk Harum 350ml *(Foto baru)*<br>- Le Minerale 600ml *(Foto baru)*<br>- Kopi Kapal Api Special Mix (Renceng) | Menggunakan aset foto lokal resmi dengan resolusi optimal dan rasio botol proporsional. |
| **Rokok & Snack** | - Chitato Sapi Panggang 68g<br>- Djarum Super 12<br>- Indomie Goreng Spesial | Indomie diposisikan pada makanan cepat saji/snack warung. |
| **Bumbu & Dapur** | - Garam Dapur Cap Kapal 250g<br>- Kecap Manis Bango 520ml<br>- Royco Rasa Sapi 100g | Kategori bumbu dapur kini memiliki item asli bumbu memasak. |
| **Kebutuhan Umum** | - Bensin Pertalite Botol 1L<br>- Sunlight Jeruk Nipis 650ml | Mengakomodasi komoditas khas Warung Madura (bensin eceran & sabun cuci). |

#### Komponen `ProductImage`:
- Menggantikan `Image.network` langsung.
- Mendeteksi awalan path `assets/images/` untuk memanggil `Image.asset`.
- Mendeteksi URL `http/https` untuk memanggil `Image.network`.
- Menyediakan fallback icon cadangan jika URL kosong atau terjadi kegagalan jaringan.

---

### 4.3 Kasir & Transaksi Penjualan (POS)

1. **Pencarian Cerdas (Smart Search & Category Fallback)**:
   - Pencarian memeriksa: Nama produk, kategori, barcode SKU, dan supplier.
   - Jika pengguna sedang berada di tab kategori tertentu (misal: *Sembako & Beras*) lalu mengetik kata kunci produk dari kategori lain (misal: *"pucuk"* atau *"minerale"*), sistem secara otomatis melakukan pencarian global agar produk tetap ditemukan tanpa menampilkan halaman kosong.
2. **Kalkulator Pecahan Uang Tunai Cerdas (`getChangeBreakdownHint`)**:
   - Menghitung kembalian otomatis dan memberikan saran pecahan fisik uang (contoh: *"Siapkan: 1 lembar Rp20.000 + 1 koin Rp500"*).
3. **Biaya Tambahan Kantong Kresek**:
   - Checkbox opsional penambahan biaya kantong kresek (Rp500) yang transparan tercantum di struk.
4. **Metode Pembayaran Lengkap**:
   - **Tunai**: Tombol nominal cepat (Uang Pas, 20rb, 50rb, 100rb).
   - **QRIS Dinamis**: Render QR code otomatis via library `qr_flutter`.
   - **Transfer Bank**: Nomor rekening resmi toko dengan tombol salin cepat.

---

### 4.4 Inventaris & Manajemen Stok

1. **Peringatan Stok Kritis (Critical Stock Alert)**:
   - Produk dengan jumlah stok di bawah atau sama dengan `minStockAlert` ditandai dengan badge merah.
   - Header aplikasi menampilkan lonceng notifikasi berisi jumlah SKU kritis.
   - Bottom sheet restok cepat memungkinkan penambahan stok hanya dalam satu klik.
2. **Filter Tab Lengkap**:
   - Filter pill mencakup: *Semua*, *Kritis*, *Sembako & Beras*, *Minuman Dingin*, *Rokok & Snack*, *Bumbu & Dapur*, dan *Kebutuhan Umum*.
3. **Preset Foto Cepat**:
   - Saat menambah atau mengubah produk, kasir dapat memilih foto langsung dari preset katalog (Bimoli, Teh Pucuk, Le Minerale, Beras, Kopi, Chitato) tanpa perlu input URL manual.

---

### 4.5 Laporan Keuangan & Analitik

1. **Ringkasan Finansial Real-time**:
   - Total Omset Kotor.
   - Total Laba Bersih (dihitung otomatis dari `sellPrice - costPrice`).
   - Estimasi Margin Keuntungan (%).
   - Total Modal / HPP Barang Terjual.
2. **Filter Rentang Waktu**:
   - *Hari Ini* (Shift aktif).
   - *7 Hari Terakhir*.
   - *Bulan Ini*.
   - *Semua Waktu*.
3. **Metrik Tambahan**:
   - Rata-rata Nilai Transaksi (*Average Order Value / AOV*).
   - Distribusi Metode Pembayaran (Grafik rasio Tunai vs QRIS vs Transfer).
   - Daftar 5 Produk Paling Laris (*Top Selling Products*).

---

### 4.6 Pengaturan Toko & Printer Struk Thermal

1. **Identitas Nota / Struk**:
   - Pengaturan nama toko, slogan, alamat lengkap, nomor telepon / WhatsApp.
   - Pesan kustom di bagian kaki struk (*Footer message*).
2. **Konfigurasi Printer Kasir**:
   - Pilihan lebar kertas struk: **58 mm** (printer saku mini) atau **80 mm** (printer meja desktop).
   - Opsi auto-cut kertas & jumlah rangkap cetak.
   - Preview visual nota termal interaktif di layar pengaturan sebelum dicetak.

---

## 5. SKEMA DATABASE & STRUKTUR MODEL DATA

### 5.1 Skema Koleksi `users` (Cloud Firestore & Local Storage)

```json
{
  "uid": "google_109823471029384710293",
  "name": "Cak Arip Madura",
  "email": "arip.madura@gmail.com",
  "photoUrl": "https://lh3.googleusercontent.com/...",
  "role": "cashier",
  "provider": "google",
  "registered": true,
  "createdAt": "2026-11-20T10:00:00Z",
  "lastLogin": "2026-11-23T03:50:00Z"
}
```

### 5.2 Skema Dokumen `products`

```json
{
  "id": "002011",
  "name": "Minyak Goreng Bimoli 2L",
  "barcode": "8992002011",
  "category": "Sembako & Beras",
  "unit": "pouch",
  "costPrice": 32000.0,
  "sellPrice": 36000.0,
  "stock": 9,
  "minStockAlert": 5,
  "imageUrl": "assets/images/minyak_bimoli.jpg",
  "supplier": "Salim Ivomas Pratama"
}
```

### 5.3 Skema Dokumen `transactions`

```json
{
  "id": "TRX-20261120-0001",
  "invoiceNumber": "TR-20261120-0001",
  "timestamp": "2026-11-20T08:30:00Z",
  "cashierName": "Cak Arip",
  "items": [
    {
      "productId": "001028",
      "name": "Beras Setra Ramos 1kg",
      "price": 14500.0,
      "costPrice": 12800.0,
      "quantity": 2,
      "subtotal": 29000.0
    }
  ],
  "subtotal": 29000.0,
  "plasticFee": 500.0,
  "totalAmount": 29500.0,
  "totalCost": 25600.0,
  "paymentMethod": "Tunai",
  "cashPaid": 50000.0,
  "changeAmount": 20500.0
}
```

---

## 6. ANALISIS KESENJANGAN (GAP ANALYSIS) & HAL YANG PERLU DIPERBAIKI

Berikut adalah daftar temuan area yang saat ini masih memiliki kekurangan atau ruang peningkatan agar aplikasi siap digunakan dalam skala produksi penuh:

```mermaid
pie title Distribusi Area Peningkatan Kualitas Aplikasi
    "Konfigurasi Kunci Firebase Produksi" : 30
    "Koneksi Hardware Bluetooth Fisik" : 25
    "Manajemen Kasbon / Hutang Pelanggan" : 20
    "Export Laporan ke Excel / PDF" : 15
    "Role-Based Access Control (Owner vs Kasir)" : 10
```

| No | Modul / Komponen | Kondisi Saat Ini | Dampak / Risiko | Rekomendasi Solusi Perbaikan | Prioritas |
| :---: | :--- | :--- | :--- | :--- | :---: |
| **1** | **Kredensial Firebase (`google-services.json`)** | Masih menggunakan dummy ID `tokomadura-pos-demo` dan API Key placeholder. | Data di perangkat yang berbeda belum bisa tersinkronisasi secara online lewat cloud sebelum ditautkan ke Firebase project asli. | Buat project resmi di Firebase Console (`console.firebase.google.com`), aktifkan Firestore & Google Auth, lalu unduh `google-services.json` asli ke folder `android/app/`. | **Tinggi (P0)** |
| **2** | **Koneksi Fisik Bluetooth Printer** | Preview nota thermal sudah 100% jadi di UI, namun transmisi data byte ESC/POS ke printer Bluetooth fisik masih berupa simulasi. | Printer kasir Bluetooth mini belum bisa langsung mencetak kertas secara fisik dari tombol cetak. | Tambahkan plugin `flutter_pos_printer_platform` atau `print_bluetooth_thermal` untuk pairing Bluetooth dan stream bytes ESC/POS langsung ke printer. | **Tinggi (P1)** |
| **3** | **Sistem Kasbon / Catatan Hutang Warung** | Belum ada modul pencatatan hutang pelanggan (pembayaran tempo). | Di warung sembako tradisional/Madura, banyak tetangga/pelanggan langganan yang mencatat bon. Belum tercatat di pembukuan aplikasi. | Tambahkan tab *"Kasbon & Hutang"* dengan field: Nama Pelanggan, No. HP, Nominal Hutang, Tanggal Jatuh Tempo, dan Riwayat Pelunasan. | **Sedang (P2)** |
| **4** | **Export Laporan (Excel & PDF)** | Laporan baru bisa dilihat di layar aplikasi, belum bisa diunduh ke file eksternal. | Pemilik toko kesulitan menyerahkan arsip rekap pembukuan bulanan kepada mitra atau akuntan. | Tambahkan library `excel` dan `pdf` / `printing` untuk tombol: *"Export Laporan Bulanan (.xlsx)"* dan *"Unduh Rekap PDF"*. | **Sedang (P2)** |
| **5** | **Multi-Role & Pembatasan Akses (RBAC)** | Semua yang login dapat melihat seluruh menu termasuk Laba Bersih, Margin Keuntungan, dan HPP modal barang. | Karyawan kasir biasa bisa melihat modal toko dan total keuntungan bersih harian yang seharusnya menjadi rahasia pemilik (*owner*). | Pisahkan peran pengguna: <br>• **Owner**: Hak akses penuh (Lihat HPP, laba bersih, ubah harga, hapus data).<br>• **Kasir**: Hanya bisa membuka kasir penjualan, scan barcode, dan cetak struk tanpa bisa melihat modal HPP toko. | **Sedang (P2)** |
| **6** | **Cadangan Cloud Otomatis (Auto-Backup)** | Data transaksi baru disimpan di `SharedPreferences` perangkat lokal. Jika HP kasir rusak/hilang, data bisa terhapus. | Potensi kehilangan riwayat transaksi masa lalu jika perangkat kasir mengalami kerusakan fisik. | Tambahkan fungsi *Background Periodic Sync* ke Cloud Firestore untuk mengunggah transaksi lokal secara otomatis setiap kali ada jaringan internet. | **Rendah (P3)** |

---

## 7. REKOMENDASI ROADMAP PENGEMBANGAN SELANJUTNYA

```mermaid
timeline
    title Roadmap Pengembangan TokoSaya POS
    section Fase 1 (Segera) : Hubungkan Firebase Console Asli : Deploy Firestore Security Rules
    section Fase 2 (Hardware) : Integrasi Plugin ESC/POS Thermal : Uji Coba Cetak Kertas 58mm & 80mm
    section Fase 3 (Fitur Bisnis) : Modul Pencatatan Kasbon Tetangga : Export Rekap Transaksi ke Excel/PDF
    section Fase 4 (Enterprise) : Pembagian Hak Akses Owner vs Kasir : Dukungan Multi-Cabang Toko
```

### Langkah Konkret untuk Pengembang:
1. **Langkah 1**: Registrasi project di Google Firebase Console, masukkan SHA-1 fingerprint mesin laptop/PC Anda, lalu gantikan file `android/app/google-services.json` dengan versi asli.
2. **Langkah 2**: Tambahkan dependensi `print_bluetooth_thermal: ^1.1.0` pada `pubspec.yaml` untuk mengaktifkan konektivitas printer mini thermal via Bluetooth.
3. **Langkah 3**: Buat model data `CustomerDebt` (Buku Kasbon) di folder `lib/models/debt.dart` untuk mengakomodasi transaksi belum lunas.
4. **Langkah 4**: Pada `pos_provider.dart`, tambahkan selektor hak akses `isOwnerMode` untuk menyembunyikan nominal laba bersih jika yang login adalah kasir umum.

---
*Dokumen ini dibuat otomatis sebagai blueprint teknis resmi pengembangan aplikasi TokoSaya POS.*
