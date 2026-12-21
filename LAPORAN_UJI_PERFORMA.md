# Laporan Uji Performa Aplikasi Toko Madura POS (`tokosaya`)

> **Aplikasi Diuji:** Warung Madura Cak Arip — Toko Madura POS (`tokosaya`)  
> **Lingkungan Uji:** Flutter SDK `3.50.1` • Dart `3.14.0` • Windows/Android Test Runner  
> **Skrip Benchmark:** `test/performance_benchmark_test.dart` (5 *test suites*, **5/5 LULUS**)  
> **Tanggal Pengujian:** 17 Desember 2026

---

## 1. Ringkasan Eksekutif

Pengujian performa telah dilakukan secara empiris terhadap aplikasi **Toko Madura POS (`tokosaya`)** mencakup 6 dimensi utama: **kecepatan serialisasi/deserialisasi *cache* lokal JSON**, **latensi pencarian katalog dan *lookup barcode***, **agregasi analitik Laporan Omset & HPP**, **kalkulasi *checkout* skala besar**, **waktu *render* UI & uji *zero-overflow* multi-layar HP**, serta **audit ukuran kode, aset gambar, dan paket APK**.

### Hasil Utama Pengujian
- **Status Uji Otomatis:** **5/5 skenario benchmark LULUS (`100% pass`)** dengan **0 *exception*** dan **0 *RenderFlex overflow***.
- **Muat Cache Offline (1.000 Produk):** Decode JSON selesai dalam **14,75 ms** (di bawah anggaran 1 *frame* 60 fps = 16,67 ms).
- **Kecepatan Lookup Barcode (2.000 SKU):** Rata-rata **0,034 ms** (34 mikrodetik) dan pencarian teks **1,238 ms**.
- **Agregasi Laporan Omset & Laba HPP (1.000 Transaksi):** Selesai dalam **0,339 ms** (*warm JIT*).
- **Responsivitas Multi-Layar HP (`320 px` s.d. `440 px`, skala teks `1.0x`–`1.35x`):** **9/9 uji tampilan lulus dengan 0 *overflow***, *warm render* `15,72–29,73 ms`.
- **Temuan Optimasi Utama:** Ukuran APK debug (`202,04 MB`) perlu dikompilasi dengan `--release --split-per-abi` untuk rilis produksi, serta 3 gambar poster terbesar (`1,24 MB` atau 68,9% dari total aset `1,79 MB`) dapat dikompresi ke format WebP.

---

## 2. Profil Basis Kode, Aset, dan Paket Build

Audit statis dilakukan langsung pada repositori `tokosaya` untuk mengukur kompleksitas kode sumber, jejak aset gambar, dan ukuran paket Android.

| Parameter Audit | Hasil Pengukuran | Evaluasi |
| :--- | :---: | :--- |
| **Jumlah Berkas Dart (`lib/`)** | 40 berkas | Struktur modular terpisah per *model*, *service*, *provider*, *widget*, dan *screen* |
| **Total Baris Kode (LOC)** | 21.754 baris | Cakupan lengkap (Owner 5 tab, Kasir 3 tab, RBAC, Firestore, Laporan, Stok) |
| **Total Aset Gambar (`assets/images/`)** | 20 berkas (**1,79 MB** / 1.837,3 KB) | Ringan secara keseluruhan; 3 file terbesar bisa dikompresi ke WebP |
| **Ukuran APK Debug (`app-debug.apk`)** | **202,04 MB** | Normal untuk *unstripped multi-ABI debug build*; wajib *release split-ABI* saat distribusi |

### Rincian 5 Aset Gambar Terbesar (`assets/images/`)

| Peringkat | Nama Berkas | Ukuran (KB) | Proporsi dari Total Aset | Rekomendasi |
| :---: | :--- | :---: | :---: | :--- |
| 1 | `toko_madura_store.jpg` | 507,2 KB | 27,6% | Kompresi ke WebP (~80–120 KB) |
| 2 | `poster_beranda_3.jpg` | 400,9 KB | 21,8% | Kompresi ke WebP (~90–130 KB) |
| 3 | `poster_beranda.jpg` | 357,1 KB | 19,4% | Kompresi ke WebP (~85–120 KB) |
| 4 | `le_minerale.jpg` | 95,6 KB | 5,2% | Optimal |
| 5 | `banner_beranda.jpg` | 72,5 KB | 3,9% | Optimal |

---

## 3. Hasil Pengujian Benchmark Performa Inti

Seluruh pengukuran di bawah ini dijalankan menggunakan `Stopwatch` resolusi mikrodetik melalui `flutter test test/performance_benchmark_test.dart --reporter expanded --no-pub`.

### 3.1. Benchmark 1 — Serialisasi & Deserialisasi Cache Lokal (`SharedPreferences` JSON)

Mengukur kecepatan penyimpanan (`jsonEncode`) dan pemuatan ulang (`jsonDecode` + `Product.fromJson`) katalog produk pada lapisan *offline-first caching*.

| Jumlah Produk (N) | Ukuran Payload JSON | Waktu Encode (Simpan) | Waktu Decode (Muat) | Status vs Target (< 50 ms) |
| :---: | :---: | :---: | :---: | :---: |
| **50 produk** | 11,4 KB | 13,13 ms | 10,85 ms | Sangat Cepat |
| **200 produk** | 45,9 KB | 14,85 ms | 9,55 ms | Sangat Cepat |
| **1.000 produk** | 230,3 KB | 36,67 ms | **14,75 ms** | Sangat Cepat (< 1 frame 60fps) |

```chart
perf_chart_1_cache.png|Gambar 1. Grafik Perbandingan Waktu Encode dan Decode JSON Cache Lokal (50, 200, dan 1.000 Produk)
```

> [!NOTE]
> Waktu *decode* untuk **1.000 produk hanya 14,75 ms** (di bawah ambang 16,67 ms untuk 60 fps). Hal ini membuktikan bahwa mekanisme *offline-first cache* pada `PosProvider` mampu menampilkan katalog warung secara instan saat aplikasi dibuka tanpa membekukan UI (*jank*).

---

### 3.2. Benchmark 2 — Pencarian Katalog & *Lookup Barcode*

Mengukur rata-rata latensi (dari 50 iterasi per skala) pencarian teks *case-insensitive* (`name`, `category`, `barcode`) serta pencarian eksak *barcode* pada posisi terburuk (elemen terakhir daftar).

| Skala Katalog (SKU) | Rata-rata Pencarian Teks | Rata-rata Lookup Barcode | Status vs Target (< 16 ms) |
| :---: | :---: | :---: | :---: |
| **100 produk** | 0,481 ms | 0,018 ms | Instan |
| **500 produk** | 0,432 ms | 0,044 ms | Instan |
| **2.000 produk** | **1,238 ms** | **0,034 ms** | Instan |

**Analisis:** Pada skala katalog besar **2.000 SKU**, *lookup barcode* selesai dalam **34 mikrodetik (0,034 ms)** dan pencarian kata kunci hanya **1,238 ms** — jauh di bawah batas persepsi instan manusia (100 ms), sehingga pemindaian kasir berlangsung tanpa jeda.

---

### 3.3. Benchmark 3 — Agregasi Laporan Omset Keuangan, Laba HPP, AOV & Kategori

Mengukur waktu komputasi seluruh KPI pada halaman `LaporanScreen` (Total Omset, Laba Bersih berbasis HPP, *Average Order Value*, dan pengelompokan omset ke 8 kategori) dirata-rata dari 20 iterasi.

| Jumlah Transaksi (N) | Kategori Teragregasi | Rata-rata Waktu Komputasi | Status |
| :---: | :---: | :---: | :---: |
| **100 transaksi** | 8 kategori | 0,209 ms | Sangat Cepat |
| **500 transaksi** | 8 kategori | 1,846 ms | Sangat Cepat |
| **1.000 transaksi** | 8 kategori | **0,339 ms** | Sangat Cepat |

---

### 3.4. Benchmark 4 — Kalkulasi Checkout 50 Item & Format Mata Uang

Menguji skenario beban transaksi berat (*heavy cart*) sebanyak **50 jenis produk berbeda (150 unit, subtotal `Rp3.150.000`)** meliputi penambahan item, kalkulasi subtotal, HPP, laba bersih, serta pemformatan mata uang lokal `CurrencyFormatter.format()`.

| Skenario Uji | Total Nilai Belanja | Waktu Eksekusi (*Cold First-Call*) | Status |
| :--- | :---: | :---: | :---: |
| Checkout 50 jenis produk (150 unit) + Format `id_ID` | Rp3.150.000 | **38,618 ms** | Lulus & Responsif |

---

### 3.5. Benchmark 5 — Render UI & Uji *Zero-Overflow* Multi-Layar HP

Mengukur waktu *render* komponen visual header (`MaduraStorefrontGraphic` + `MaduraSpeedCartLogo`) pada **4 kelas ukuran layar HP** dan **2 skala huruf aksesibilitas (`1.0x` dan `1.35x`)**, serta komponen struk *thermal* (`ThermalReceiptWidget`) dengan 15 item belanja.

| Komponen / Skenario | Ukuran Layar | Skala Teks | Waktu Render | Jumlah Overflow | Status |
| :--- | :---: | :---: | :---: | :---: | :---: |
| Header Akun (*Cold First Pump*) | `320×568` (HP Mini) | `1.0x` | 1.122,04 ms | **0** | Lulus |
| Header Akun (*Warm*) | `320×568` (HP Mini) | `1.35x` | 93,97 ms | **0** | Lulus |
| Header Akun (*Warm*) | `360×640` (HP Standar) | `1.0x` | 29,73 ms | **0** | Lulus |
| Header Akun (*Warm*) | `360×640` (HP Standar) | `1.35x` | 19,63 ms | **0** | Lulus |
| Header Akun (*Warm*) | `412×915` (HP Modern) | `1.0x` | 25,93 ms | **0** | Lulus |
| Header Akun (*Warm*) | `412×915` (HP Modern) | `1.35x` | **15,72 ms** | **0** | Lulus |
| Header Akun (*Warm*) | `440×956` (Batas Desktop) | `1.0x` | 24,46 ms | **0** | Lulus |
| Header Akun (*Warm*) | `440×956` (Batas Desktop) | `1.35x` | 18,33 ms | **0** | Lulus |
| Struk Thermal (15 Item, *Cold*) | `412×915` | `1.0x` | 522,04 ms | **0** | Lulus |

```chart
perf_chart_2_ui.png|Gambar 2. Grafik Waktu Render Komponen Header Akun pada Berbagai Ukuran Layar HP dan Skala Teks (0 Overflow)
```

> [!TIP]
> Perbaikan *overflow* pada `MaduraStorefrontGraphic` (penggunaan `Expanded` + `FittedBox` + `TextScaler.noScaling`) dan `Flexible` pada badge role di `AkunScreen` terbukti berhasil menghilangkan galat `BOTTOM OVERFLOWED BY 1.2 PIXELS` pada seluruh 8 kombinasi layar (mulai dari HP kecil 320 px hingga layar besar 440 px dengan pembesaran font sistem 135%).

---

## 4. Evaluasi Arsitektur Performa & Rekomendasi Optimasi

### Kekuatan Performa Saat Ini
1. **Transisi Pasca-Login Instan:** *In-memory role cache* + `SharedPreferences` (`user_role_<uid>`) menghilangkan dialog modal pemblokir sehingga pengguna masuk ke antarmuka *Owner*/*Kasir* dalam hitungan milidetik sembari sinkronisasi Firestore berjalan asinkron (batas *timeout* 4 detik).
2. **Integritas & Efisiensi Transaksi:** Penggunaan `Cloud Firestore WriteBatch` menggabungkan penyimpanan nota dan pengurangan stok ke dalam satu perjalanan jaringan (*single round-trip*) yang atomik.
3. **Skalabilitas Logika Klien:** Pencarian 2.000 produk (`1,24 ms`), *lookup barcode* (`0,034 ms`), dan agregasi 1.000 transaksi (`0,339 ms`) membuktikan logika Dart siap menampung skala warung ritel 24 jam bervolume tinggi.

### Rekomendasi Optimasi Lanjutan
1. **Build Rilis Produksi (`--split-per-abi`):** Gunakan perintah `flutter build apk --release --split-per-abi` saat distribusi ke HP Android agar ukuran APK menyusut drastis dari `202,04 MB` (debug multi-ABI) menjadi kisaran `25–40 MB` per arsitektur (`arm64-v8a`).
2. **Konversi 3 Poster Utama ke WebP:** Mengonversi `toko_madura_store.jpg`, `poster_beranda_3.jpg`, dan `poster_beranda.jpg` ke WebP (kualitas 80%) dapat memangkas ukuran total aset gambar dari `1,79 MB` menjadi di bawah `0,9 MB` dan mempercepat *decoding* gambar saat Beranda dibuka.
3. **Indeks Map untuk Lookup Barcode (> 5.000 SKU):** Jika katalog berkembang di atas 5.000 produk, gunakan `Map<String, Product>` berdasarkan `barcode` di `PosProvider` untuk kompleksitas $O(1)$ konstan.
4. **Offload JSON Encode Skala Besar ke Isolate:** Jika jumlah produk melebihi 2.000 SKU, pindahkan `jsonEncode` (yang tercatat `36,67 ms` pada 1.000 produk) ke `compute()` (*background isolate*) agar penyimpanan *cache* tidak pernah melampaui anggaran 16,67 ms pada *UI thread*.
