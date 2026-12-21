# Blueprint Aplikasi — Toko Madura POS (`tokosaya`)

> **Nama Aplikasi:** Warung Madura Cak Arip — POS & Belanja Cepat Toko Madura  
> **Project ID Firebase:** `tokosaya-63ccf`  
> **Platform Target:** Android, Web (Chrome/Edge), Windows Desktop  
> **Framework & SDK:** Flutter `3.50.1` • Dart `3.14.0`  
> **Versi Dokumen:** 2.0 (Sinkron dengan kondisi kode terbaru)

---

## 1. Ringkasan Eksekutif & Visi Produk

**Toko Madura POS (`tokosaya`)** adalah aplikasi Point of Sale (POS), manajemen inventaris, dan pelaporan keuangan modern yang dirancang khusus dengan identitas visual khas **Toko Madura** (*Murah • Lengkap • Dekat • Buka 24 Jam*).

Aplikasi ini menggabungkan kecepatan operasional kasir berbasis **scan barcode kamera langsung** dengan **sinkronisasi cloud real-time (Cloud Firestore)** serta **cache lokal offline-first (`SharedPreferences`)**, dilengkapi sistem **hak akses berbasis peran (Role-Based Access Control)** antara **Owner** dan **Kasir**.

### Nilai Utama Aplikasi
- **Cepat & Responsif:** Startup dan perpindahan pasca-login instan berkat cache lokal (`SharedPreferences`) dan in-memory role caching.
- **Akurat & Real-Time:** Transaksi memakai *Firestore Atomic Batch* yang menyimpan nota sekaligus memotong stok produk secara serentak.
- **Aman dengan Pembagian Role:** **Owner** memegang kendali penuh manajemen toko & akun, sedangkan **Kasir** difokuskan khusus pada mode **Scan Barang & Transaksi**.
- **Desain Khas Toko Madura:** Konsisten memakai tipografi **Poppins**, warna merah-kuning khas warung Madura, banner promosi interaktif, dan tata letak responsif di HP maupun desktop.

---

## 2. Arsitektur Sistem & Tech Stack

### 2.1 Diagram Arsitektur

```mermaid
flowchart TD
    UI["Presentation Layer (Flutter UI - Poppins & Toko Madura Theme)"]
    NAV["Role-Aware Navigation (AuthWrapper -> HomeCatalogScreen -> MainNavigationScreen)"]
    STATE["State Management (PosProvider - ChangeNotifier)"]
    AUTH["AuthService (Firebase Auth + Google Sign-In + Role Sync)"]
    FS["FirestoreService (Products & Transactions)"]
    LOCAL["Offline Cache (SharedPreferences + In-Memory Role Cache)"]
    CLOUD["Firebase Cloud (Authentication & Cloud Firestore: users, products, transaksi)"]
    HW["Device Hardware (Camera / Webcam Scanner, QR Generator, Thermal Receipt Preview)"]

    UI --> NAV
    NAV --> STATE
    NAV --> AUTH
    STATE --> FS
    STATE --> LOCAL
    AUTH --> LOCAL
    AUTH --> CLOUD
    FS --> CLOUD
    UI --> HW
```

### 2.2 Stack Teknologi Utama ([pubspec.yaml](file:///c:/Users/axioo/Documents/tokosaya/pubspec.yaml))

| Kategori | Paket / Teknologi | Fungsi Utama |
| :--- | :--- | :--- |
| **Core Framework** | Flutter SDK `3.50.1`, Dart `3.14.0` | UI lintas platform (Android, Web, Windows) |
| **State Management** | `provider: ^6.1.5+1` | Manajemen keranjang, katalog, filter, transaksi, dan profil toko |
| **Backend & Auth** | `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in` | Autentikasi Email/Google, penyimpanan real-time, dan manajemen role |
| **Penyimpanan Lokal** | `shared_preferences: ^2.5.6` | Cache offline produk, transaksi, profil toko, printer, dan role pengguna |
| **Scanner Barcode** | `mobile_scanner: ^7.5.0`, `camera: ^0.12.2`, `camera_windows: ^0.3.1`, `flutter_zxing: ^3.1.1` | Pemindaian barcode langsung di HP (Android/Web) maupun webcam laptop Windows |
| **Tipografi & Format** | `google_fonts: ^9.0.0`, `intl: ^0.20.3`, `flutter_localizations` | Font `Poppins`, format mata uang `Rp`, dan tanggal lokal `id_ID` |
| **Pembayaran & Media** | `qr_flutter: ^4.1.0`, `image_picker: ^1.2.4`, `url_launcher: ^6.3.3` | Generator QRIS dinamis, unggah/foto produk (Galeri/Kamera), dan tautan eksternal |

---

## 3. Sistem Autentikasi & Hak Akses Role (RBAC)

Aplikasi menerapkan pemisahan hak akses **Owner** vs **Kasir** yang tersimpan di koleksi Firestore `users/{uid}` dan disinkronkan secara real-time melalui [auth_service.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/services/auth_service.dart).

### 3.1 Alur Autentikasi & Penentuan Role

```mermaid
sequenceDiagram
    participant U as Pengguna
    participant L as Login / Register Screen
    participant A as AuthService
    participant F as Firebase Auth & Firestore
    participant H as HomeCatalogScreen
    participant N as MainNavigationScreen

    U->>L: Login Email / Google atau Daftar (+ Pilih Role)
    L->>A: signInWithEmail / signInWithGoogle / signUpWithEmail
    A->>F: Autentikasi Firebase Auth
    F-->>A: UserCredential (uid, email, displayName)
    A-->>L: Login Sukses (tanpa blocking dialog)
    L->>H: Masuk ke HomeCatalogScreen
    H->>A: streamCurrentUserRole()
    A-->>H: Yield role dari cache instan (0-5ms)
    A->>F: Sinkronisasi users/{uid} (timeout 4 detik + realtime listener)
    F-->>A: Role terbaru ('owner' atau 'kasir')
    A-->>H: Emit role terbaru
    alt Role == 'owner'
        H->>N: Mode Owner (5 Tab Penuh + Kelola Toko & Role)
    else Role == 'kasir'
        H->>N: Mode Kasir (3 Tab Terbatas: Scan Barang, Keranjang, Akun)
    end
```

### 3.2 Matriks Hak Akses (`Owner` vs `Kasir`)

| Fitur / Halaman | Owner (`owner`) | Kasir (`kasir`) | Keterangan |
| :--- | :---: | :---: | :--- |
| **Beranda & Slider Promo** | Akses Penuh | Disembunyikan | Kasir langsung mendarat di **Scan Barang** |
| **Katalog Kategori** | Akses Penuh | Disembunyikan | Khusus navigasi Owner |
| **Scan Barcode Barang** | Akses Penuh | Akses Penuh | Mode utama Kasir (Kamera + Cari Manual) |
| **Keranjang & Checkout** | Akses Penuh | Akses Penuh | Menyelesaikan transaksi hasil scan & cetak struk |
| **Kelola Stok & Tambah/Edit Produk** | Akses Penuh | Diblokir | Hanya tampil pada menu Owner |
| **Laporan Omset Keuangan** | Akses Penuh | Diblokir | Hanya tampil pada menu Owner |
| **Pengaturan Toko & Printer** | Akses Penuh | Diblokir | Ikon gerigi pengaturan disembunyikan untuk Kasir |
| **Kelola Owner & Kasir** | Akses Penuh | Diblokir | Ubah role & tambah akun baru tanpa logout Owner |
| **Profil Akun & Logout** | Akses Penuh | Akses Penuh | Menampilkan badge role aktif & tombol keluar |

> [!NOTE]
> **Mekanisme Bootstrap & Keamanan Akun Pertama:**
> 1. Akun pertama yang masuk saat koleksi `users` belum memiliki `owner` otomatis ditetapkan sebagai **`owner`** agar pemilik toko tidak pernah terkunci keluar.
> 2. Pada halaman [role_management_screen.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/akun/role_management_screen.dart), Owner dapat membuat akun Kasir/Owner baru menggunakan instance `FirebaseApp` sekunder (`OwnerUserCreator`) sehingga sesi login Owner tidak terputus.
> 3. Sistem melarang penurunan role `owner` menjadi `kasir` jika hanya tersisa **1 akun Owner** di toko.

---

## 4. Desain Sistem UI/UX (Toko Madura Design System)

Seluruh tampilan diselaraskan melalui [app_theme.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/theme/app_theme.dart) dengan karakteristik visual warung Madura modern:

### 4.1 Palet Warna Utama

| Token Warna | Kode Hex | Penggunaan |
| :--- | :--- | :--- |
| `maduraRed` / `primary` | `#E53935` | Header utama, tombol CTA, harga produk, badge aktif |
| `maduraRedDark` / `primaryContainer` | `#C62828` | Gradasi header merah tua, tombol tekan, aksen gelombang bawah |
| `maduraYellow` | `#FFC107` | Teks `MADURA`, swoosh logo, aksen pita lengkung header & bawah |
| `maduraYellowBright` | `#FFEA00` | Highlight logo `MADURA`, garis kecepatan keranjang |
| `secondary` / `emeraldPositive` | `#006C4A` / `#059669` | Status stok aman, badge `Berhasil`, persentase pertumbuhan positif |
| `amberWarning` | `#D97706` | Peringatan stok menipis, kotak info kuning |
| `background` | `#F7F9FB` | Latar belakang kanvas halaman agar kartu putih kontras dan bersih |
| `onSurface` | `#191C1E` | Teks utama kontras tinggi |

### 4.2 Tipografi & Komponen Khas
- **Font Default:** `Poppins` (via `GoogleFonts.poppinsTextTheme` di `MaterialApp.theme`) untuk seluruh halaman.
- **Identitas Brand:** Judul `TOKO` (putih bold italic) + `MADURA` (kuning bold italic) dilengkapi ikon keranjang cepat (`MaduraSpeedCartLogo`) dan garis bawah melengkung kuning (`YellowSwooshUnderlinePainter`) di [madura_shared_widgets.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/widgets/madura_shared_widgets.dart).
- **Header & Pita Bawah Lengkung:** Komponen `TokoMaduraBannerHeader` dan `TokoMaduraBottomWavePainter` di [stok_screen.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/stok/stok_screen.dart) dipakai konsisten di Kelola Stok, Tambah/Edit Produk, Detail Transaksi, dan Kelola Role.
- **Bingkai Responsif Desktop:** [responsive_frame.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/widgets/responsive_frame.dart) otomatis memusatkan tampilan dalam frame ponsel `440px` saat dibuka pada layar desktop lebar (`> 900px`), dan layar penuh pada ponsel/tablet.

---

## 5. Struktur Direktori & Pemetaan Modul

```text
tokosaya/
├── assets/
│   └── images/                      # Banner, poster slider, 8 ikon kategori, ilustrasi hero, foto produk
├── android/                         # Konfigurasi Android (AGP 9.1.1, Gradle 9.5.0, google-services.json)
├── web/                             # index.html (Google Fonts + deferred ZXing), manifest, ikon web
└── lib/
    ├── main.dart                    # Entry point, Firebase init, AppScrollBehavior, AuthWrapper
    ├── firebase_options.dart        # Konfigurasi Firebase multi-platform (Web, Android, Windows)
    ├── theme/
    │   └── app_theme.dart           # Token warna AppColors & AppTheme.lightTheme (Poppins)
    ├── models/
    │   ├── app_user.dart            # Model akun & role ('owner' | 'kasir')
    │   ├── product.dart             # Model produk, HPP, margin, stok kritis, toleransi harga
    │   ├── cart_item.dart           # Item keranjang, subtotal, HPP & laba per item
    │   ├── transaction.dart         # Nota transaksi, metode bayar, kembalian, profit
    │   ├── store_profile.dart       # Identitas warung, alamat toko, nama kasir, footer struk
    │   └── printer_settings.dart    # Konfigurasi printer thermal (58mm/80mm, auto-print, MAC)
    ├── providers/
    │   └── pos_provider.dart        # State global POS, listener Firestore realtime, analitik omset
    ├── services/
    │   ├── auth_service.dart        # Firebase Auth, Google Sign-In, role sync, pembuatan akun oleh Owner
    │   └── firestore_service.dart   # Operasi CRUD Firestore & konversi foto produk Base64
    ├── utils/
    │   ├── formatters.dart          # Format Rupiah (id_ID), angka singkat, pecah kembalian, tanggal
    │   └── responsive.dart          # Helper deteksi layar kecil / tablet
    ├── widgets/
    │   ├── madura_shared_widgets.dart   # Logo, swoosh, kartu produk, modal detail, scaffold sub-layar
    │   ├── barcode_scanner_modal.dart   # Modal scanner barcode universal
    │   ├── product_image.dart           # Renderer gambar produk (Asset, Network, Base64 Data URI)
    │   ├── responsive_frame.dart        # Pembungkus responsif mobile/desktop
    │   ├── stock_alert_bottom_sheet.dart # Notifikasi stok kritis
    │   ├── thermal_receipt_widget.dart  # Komponen tampilan struk kertas thermal
    │   ├── google_logo.dart             # Ikon logo Google
    │   └── kantong_kresek_icon.dart     # Ikon kantong ramah lingkungan
    └── screens/
        ├── main_navigation_screen.dart  # Shell navigasi 5 tab (Owner) & 3 tab (Kasir)
        ├── home/home_catalog_screen.dart # Wrapper pemantau stream role pengguna aktif
        ├── auth/
        │   ├── login_screen.dart        # Halaman Login Toko Madura
        │   └── register_screen.dart     # Halaman Daftar + Pilihan Role (Kasir/Owner)
        ├── beranda/beranda_screen.dart  # Beranda Owner (Slider 3 poster, 8 kategori, produk terdekat)
        ├── kategori/kategori_screen.dart # Header menyatu + banner kuning + grid 4x2 kategori
        ├── scan/scan_barcode_screen.dart # Scanner barcode live kamera + input manual
        ├── keranjang/keranjang_screen.dart # Daftar belanja, stepper qty, lanjut checkout
        ├── checkout/checkout_screen.dart # Detail Transaksi, voucher, 4 metode pembayaran
        ├── receipt/receipt_screen.dart  # Halaman struk transaksi & cetak/bagikan
        ├── stok/
        │   ├── stok_screen.dart         # Kelola Stok (ringkasan, filter, restok cepat, scan)
        │   └── add_edit_product_dialog.dart # Layar penuh Tambah / Edit Produk + foto & scan
        ├── laporan/laporan_screen.dart  # Laporan Omset Keuangan (KPI, grafik garis, donut kategori)
        ├── akun/
        │   ├── akun_screen.dart         # Profil pengguna, badge role, menu Owner vs Kasir
        │   └── role_management_screen.dart # Kelola akun Owner & Kasir (khusus Owner)
        ├── pengaturan/pengaturan_screen.dart # Pengaturan identitas toko & printer thermal
        └── kasir/kasir_screen.dart      # Tampilan kasir alternatif
```

---

## 6. Spesifikasi Detail Tiap Halaman & Fitur

### 6.1 Autentikasi (`LoginScreen` & `RegisterScreen`)
- **[login_screen.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/auth/login_screen.dart):** Header merah lengkung dengan logo `TOKO MADURA`, judul *"Selamat Datang!"* (Poppins Bold Italic), foto toko asli (`toko_madura_store.jpg`), ilustrasi tengah, form Email & Password, tombol **Login →** dengan indikator loading inline (tanpa modal blocking), tombol **Google**, lupa password via email, dan gelombang merah-kuning bawah.
- **[register_screen.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/auth/register_screen.dart):** Pilihan role **Kasir** (*Scan barang*) atau **Owner** (*Kelola toko*), pendaftaran via Email/Password atau Akun Google, serta penyimpanan role langsung ke Firestore `users/{uid}`.

### 6.2 Beranda — Khusus Owner ([beranda_screen.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/beranda/beranda_screen.dart))
- **Header Merah:** Logo `TOKO MADURA` + slogan, pill *"Buka 24 Jam"* + alamat toko (ketuk untuk ubah **Alamat Toko**), ikon lonceng stok kritis, dan search bar putih dengan tombol scan merah.
- **Slider 3 Poster Dinamis:** Menggunakan `AnimatedBuilder` pada `PageController` sehingga tinggi bingkai otomatis mengikuti rasio asli tiap poster tanpa teks terpotong:
  1. `banner_beranda.jpg` (`804×344`) → ketuk untuk buka **Scan Barcode**.
  2. `poster_beranda.jpg` (`1024×576`) → ketuk untuk buka **Kategori**.
  3. `poster_beranda_3.jpg` (`1024×576`) → ketuk untuk filter **Minuman**.
- **Kategori Favorit (Geser Horizontal):** 8 ikon foto produk kustom (*Sembako*, *Minuman*, *Rokok*, *Makanan Instan*, *Perawatan Rumah*, *Snack*, *Perawatan Diri*, *Lampu Batre*) ditambah kategori dinamis dari Firestore, mendukung geser sentuh, trackpad, maupun drag mouse.
- **Produk Terdekat & Mini Cart:** Grid produk 2 kolom dengan badge diskon, harga merah tebal, tombol tambah keranjang, dan bar **Mini Cart** melayang menuju Checkout.

### 6.3 Kategori — Khusus Owner ([kategori_screen.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/kategori/kategori_screen.dart))
- **Header & Banner Menyatu:** AppBar merah (*Kategori* bold italic + ikon keranjang ber-badge), kolom pencarian putih, dan banner kuning `banner_kategori.jpg` (*"Lengkap dan Hemat! di Toko Madura"*) menyatu tanpa celah.
- **Grid 4×2 Kategori:** Memakai ke-8 ikon kategori yang sama dengan Beranda, diikuti daftar **Produk Populer** horizontal dan grid hasil filter.

### 6.4 Scan Barcode — Owner & Kasir ([scan_barcode_screen.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/scan/scan_barcode_screen.dart))
- Pemindai kamera langsung (`MobileScanner` di Android/iOS/Web dan `CameraController` + `flutter_zxing` di Windows Desktop).
- Dilengkapi tombol flash/ganti webcam, overlay sudut viewfinder + garis laser animasi, tombol **Cari Manual**, serta kartu hasil pindaian di bawah untuk langsung masuk ke keranjang.
- Pada **Mode Kasir**, header menampilkan judul *"Scan Barang (Kasir)"* dengan pintasan langsung ke **Keranjang**.

### 6.5 Keranjang & Detail Transaksi ([keranjang_screen.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/keranjang/keranjang_screen.dart), [checkout_screen.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/checkout/checkout_screen.dart))
- **Keranjang Belanja:** Daftar item dengan foto, harga subtotal, tombol hapus per item / hapus semua, stepper kuantitas `- / +`, dan bar total menuju Checkout.
- **Detail Transaksi (Checkout):** Header lengkung merah-kuning + tombol **Hapus Semua**, kartu rincian item, banner pill **Gunakan Voucher**, kartu **Ringkasan Belanja** (*Total Harga*, *Diskon*, *Biaya Layanan/Kantong*, *Total Pembayaran*), **4 Metode Pembayaran** (**Tunai**, **QRIS**, **Transfer Bank**, **E-Wallet**), dan tombol **Bayar Sekarang >** yang membuka sheet konfirmasi pembayaran (input uang diterima + tombol pecahan cepat + saran pecahan kembalian / kode QRIS / rekening BCA & Mandiri / E-Wallet).

### 6.6 Struk Thermal ([receipt_screen.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/receipt/receipt_screen.dart))
- Menampilkan nota digital bergaya kertas struk thermal (`ThermalReceiptWidget`) lengkap dengan nama warung, alamat, nomor invoice, daftar barang, metode pembayaran, uang tunai, kembalian, dan pesan penutup.

### 6.7 Kelola Stok & Tambah/Edit Produk — Khusus Owner ([stok_screen.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/stok/stok_screen.dart), [add_edit_product_dialog.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/stok/add_edit_product_dialog.dart))
- **Kelola Stok:** Header lengkung Toko Madura + latar depan toko, kolom pencarian, filter stok/kategori, tombol **+ Produk**, 3 kartu statistik (*Total Produk*, *Stok Aman*, *Stok Menipis*), daftar produk dengan badge status stok + tombol **Edit** & **+ Tambah** (restok cepat), serta tombol bawah **Scan Barcode Produk >** (otomatis membuka form Tambah Produk jika barcode belum terdaftar).
- **Tambah / Edit Produk (Full Screen):** Kartu kuning **Scan Barcode Produk**, kotak **Tambah Foto** (Galeri, Kamera, URL manual, atau preset warung, tersimpan sebagai Base64 Data URI), input *Nama Produk*, *Kategori*, *Harga Jual*, *Stok Barang*, *Deskripsi*, bagian lipat *Detail Tambahan* (*Harga Modal/HPP*, *Satuan*, *Barcode*, *Min. Alert*), tombol hapus saat Edit, serta tombol **Batal** & **Simpan Produk**.

### 6.8 Laporan Omset Keuangan — Khusus Owner ([laporan_screen.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/laporan/laporan_screen.dart))
- **Header Lengkung + Dropdown Periode:** `Hari Ini`, `7 Hari`, `30 Hari`, `90 Hari`, `Semua`.
- **Kartu Hero Total Omset:** Nominal omset besar, badge persentase pertumbuhan vs periode sebelumnya, ilustrasi kasir (`laporan_omset_hero.png`), dapat diketuk untuk membuka sheet rincian 3 tab (*Tabel Penjualan*, *Per Nota*, *Barang Terjual*).
- **Grid KPI 2×2:** *Jumlah Transaksi*, *Rata-rata Belanja*, *Produk Terjual*, dan *Laba Bersih*.
- **Grafik Omset:** Grafik garis & area merah (`CustomPaint`) dengan pilihan rentang `7 Hari`, `30 Hari`, `90 Hari` dan badge total omset.
- **Penjualan per Kategori:** Grafik donut 5 kelompok kategori (*Sembako*, *Minuman*, *Makanan*, *Perawatan*, *Lainnya*) lengkap dengan persentase dan nominal.
- **Transaksi Terbaru:** Header merah + daftar nota terakhir ber-badge hijau `Berhasil`, ketuk nota untuk membuka struk.

### 6.9 Akun, Pengaturan & Kelola Role ([akun_screen.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/akun/akun_screen.dart), [role_management_screen.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/akun/role_management_screen.dart), [pengaturan_screen.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/pengaturan/pengaturan_screen.dart))
- **Akun Owner:** Menampilkan badge emas `Role: Owner (Kelola Toko)`, ikon pengaturan di kanan atas, serta menu **Kelola Owner & Kasir**, **Alamat Toko**, **Kelola Stok & Tambah Produk**, **Laporan Omset & Keuangan**, **Bantuan & Pusat Layanan**, dan **Tentang Toko Madura**.
- **Akun Kasir:** Menampilkan badge `Role: Kasir (Scan Barang)`, kartu info pembatasan mode Kasir, **Bantuan & Pusat Layanan**, **Tentang Toko Madura**, dan tombol **Ganti Akun / Keluar**.

---

## 7. Skema Database & Model Data

Aplikasi menyimpan data utama di **Cloud Firestore** dengan 3 koleksi inti dan menyimpannya pula di cache lokal `SharedPreferences`.

### 7.1 Entity-Relationship Diagram (Firestore Collections)

```mermaid
erDiagram
    USERS {
        string uid PK
        string nama
        string email
        string fotoProfil
        string role "owner | kasir"
        string updatedAt
    }

    PRODUCTS {
        string id PK
        string name
        string barcode
        string category
        string unit
        double costPrice
        double sellPrice
        int stock
        int minStockAlert
        string imageUrl
        string supplier
    }

    TRANSAKSI {
        string id PK "TRX-YYYYMMDD-XXXX"
        string invoiceNumber "TR-YYYYMMDD-XXXX"
        string timestamp "ISO-8601"
        string cashierName
        double subtotal
        double plasticFee
        double totalAmount
        string paymentMethod "Tunai | QRIS | Transfer | E-Wallet"
        double cashPaid
        double changeAmount
        double totalCost
    }

    CART_ITEM {
        int quantity
        double subtotal
        double totalCost
    }

    TRANSAKSI ||--|{ CART_ITEM : "berisi items[]"
    PRODUCTS ||--o{ CART_ITEM : "direferensikan"
    USERS ||--o{ TRANSAKSI : "memproses"
```

### 7.2 Penyimpanan Lokal (`SharedPreferences`)

| Key Lokal | Isi Data | Tujuan |
| :--- | :--- | :--- |
| `user_role_<uid>` | `'owner'` atau `'kasir'` | Render instan halaman sesuai role pasca-login |
| `products_data` | JSON array `Product` | Cache katalog agar tampil seketika saat offline/startup |
| `transactions_data` | JSON array `PosTransaction` | Cache riwayat transaksi & laporan |
| `store_profile` | JSON `StoreProfile` | Nama toko, slogan, alamat toko, telepon, footer struk |
| `printer_settings` | JSON `PrinterSettings` | Ukuran kertas (`58mm`/`80mm`), auto-print, perangkat Bluetooth |
| `favorite_product_ids` | `List<String>` ID produk | Daftar produk favorit lokal |

---

## 8. Alur Transaksi End-to-End (Atomic Batch)

```mermaid
sequenceDiagram
    participant K as Owner / Kasir
    participant S as ScanBarcodeScreen
    participant P as PosProvider
    participant C as CheckoutScreen
    participant F as Cloud Firestore
    participant R as ReceiptScreen

    K->>S: Pindai Barcode / Cari Manual
    S->>P: addToCart(product)
    P-->>S: Update qty & badge keranjang
    K->>C: Buka Detail Transaksi -> Pilih Metode -> Bayar Sekarang
    C->>P: completeTransaction()
    P->>F: WriteBatch: set transaksi/{id} + increment(-qty) products/{id}
    F-->>P: Batch Commit Sukses
    P->>P: Potong stok lokal, simpan cache, kosongkan keranjang
    P-->>C: Return PosTransaction
    C->>R: Navigasi ke ReceiptScreen (Struk Thermal)
```

---

## 9. Konfigurasi Build, Platform & Deployment

### 9.1 Konfigurasi Android ([settings.gradle.kts](file:///c:/Users/axioo/Documents/tokosaya/android/settings.gradle.kts), [gradle-wrapper.properties](file:///c:/Users/axioo/Documents/tokosaya/android/gradle/wrapper/gradle-wrapper.properties))
- **Android Gradle Plugin (AGP):** `9.1.1`
- **Gradle Wrapper:** `9.5.0` (`gradle-9.5.0-all.zip`)
- **Kotlin Android Plugin:** `2.4.0`
- **Google Services Plugin:** `4.4.2` (`android/app/google-services.json`)
- **NDK & SDK:** Android NDK `28.2.13676358`, Android SDK Platform `34`/`35`/`36`, CMake `3.22.1`, Java Target `17`

### 9.2 Perintah Operasional Harian

```powershell
# 1. Unduh dependensi
flutter pub get

# 2. Analisis kode statis (verifikasi 0 error)
dart analyze lib

# 3. Jalankan di Web Chrome
flutter run -d chrome

# 4. Jalankan di perangkat Android (misal RMX3933)
flutter run -d 0E64C19G2710BF1D

# 5. Build paket produksi
flutter build apk --release
flutter build web
```

> [!TIP]
> Jika menjalankan di Flutter Web (`chrome`) lalu muncul error debug `WipError -32000 Cannot find context with specified id`, hentikan terminal (`Ctrl+C`), tutup tab debug lama, jalankan `flutter clean`, `flutter pub get`, lalu gunakan `R` di terminal untuk Hot Restart (hindari refresh `F5` langsung di browser).

---

## 10. Roadmap Pengembangan Lanjutan

1. **Firestore Security Rules Berbasis Role:** Terapkan aturan keamanan di Firebase Console agar penulisan ke koleksi `products` dan perubahan `users/{uid}.role` diverifikasi di sisi server hanya untuk pengguna dengan `users/{request.auth.uid}.role == 'owner'`.
2. **Cetak Printer Thermal Bluetooth Nyata:** Hubungkan [pengaturan_screen.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/pengaturan/pengaturan_screen.dart) dan [receipt_screen.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/receipt/receipt_screen.dart) dengan paket ESC/POS Bluetooth untuk cetak langsung ke printer 58mm/80mm.
3. **Ekspor Laporan Keuangan:** Tambahkan ekspor PDF/CSV/Excel dari halaman [laporan_screen.dart](file:///c:/Users/axioo/Documents/tokosaya/lib/screens/laporan/laporan_screen.dart) untuk pembukuan bulanan.
4. **Manajemen Shift & Audit Kasir:** Catat `cashierUid` pada setiap transaksi di `transaksi` untuk melihat performa penjualan per kasir dan rekap tutup kasir per shift.
5. **Login Nomor Handphone (OTP):** Aktifkan Firebase Phone Auth bila ke depan ingin mendukung login langsung menggunakan nomor HP selain Email & Google.
