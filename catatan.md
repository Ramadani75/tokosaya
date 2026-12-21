# Catatan Penelitian — Research Gap, Novelty, dan Solusi Permasalahan

- **Judul Jurnal:** *Rancang Bangun Aplikasi Toko Madura Berbasis Android Menggunakan Flutter dan Firebase*
- **Target Publikasi:** Jurnal Ilmiah Terakreditasi **SINTA 2** (*JTIIK — Jurnal Teknologi Informasi dan Ilmu Komputer*)
- **Naskah Jurnal:** [JURNAL_SINTA2_TOKO_MADURA_JTIIK.docx](file:///c:/Users/axioo/Documents/tokosaya/penelitian/JURNAL_SINTA2_TOKO_MADURA_JTIIK.docx)
- **Artikel Acuan Utama (*Gap Reference*):** Mulyani, N.S. & Najiyah, I. (2022), *"Rancang Bangun Aplikasi Penjualan Menggunakan Barcode Scanner Berbasis Android"*, *Jurnal Responsif: Riset Sains dan Informatika*, Vol. 4 No. 1, pp. 49–55.

---

## 1. Research Gap (Celah Penelitian)

Berdasarkan telaah mendalam terhadap artikel acuan utama (**Mulyani & Najiyah, 2022**) serta 26 literatur jurnal bereputasi lainnya (2017–2026), ditemukan **5 celah penelitian utama** yang belum terpecahkan secara terpadu pada penelitian sebelumnya:

1. **Model Aktor Tunggal (*Single-Actor*) Tanpa Pemisahan Hak Akses (RBAC)**

   - Pada penelitian **Mulyani & Najiyah (2022)**, sistem secara eksplisit hanya dirancang untuk **1 aktor tunggal** (*user* memiliki akses penuh atas seluruh fitur toko). Kondisi yang sama juga ditemukan pada studi POS UMKM lainnya (Alda, 2021; Fadhilah et al., 2023; Hanifah & Salsabilah, 2025).
   - **Celah:** Pada operasional nyata **Toko Madura yang buka 24 jam dengan sistem bergantian (*shift*)**, tidak adanya pemisahan wewenang antara pemilik (*Owner*) dan penjaga kasir (*Kasir*) membuka risiko manipulasi stok, pengubahan harga, maupun kebocoran data omset/laba toko.
2. **Ketergantungan Basis Data Relasional Konvensional Tanpa *Offline-First Cache* & Transaksi Atomik**

   - Penelitian acuan (Mulyani & Najiyah, 2022) masih memakai MySQL konvensional yang membutuhkan *server* API terpisah serta belum memiliki mekanisme *local caching* saat koneksi internet terganggu.
   - Penelitian berbasis *cloud* NoSQL (Kot & Smołka, 2023; Semma et al., 2023) menunjukkan bahwa pembacaan *cloud* langsung memiliki latensi jaringan dan risiko ketidaksinkronan jika penyimpanan nota dan pemotongan stok dilakukan terpisah.
   - **Celah:** Belum banyak aplikasi POS UMKM berbasis Flutter–Firebase yang menggabungkan **transaksi atomik (`Firestore WriteBatch`)** dengan **lapisan *offline-first caching* (`SharedPreferences` + *in-memory role cache*)** agar transisi pasca-login tetap instan (0–5 ms) sekaligus menjamin stok selalu sinkron.
3. **Keterbatasan Ekosistem Pembayaran Non-Tunai (QRIS, Transfer, E-Wallet)**

   - Sistem POS pada artikel acuan dan sebagian besar studi terdahulu masih berfokus pada pencatatan pembayaran tunai sederhana.
   - **Celah:** Padahal berbagai studi empiris terbaru membuktikan bahwa adopsi pembayaran digital **QRIS** berpengaruh signifikan terhadap efisiensi transaksi dan peningkatan pendapatan UMKM di Indonesia (Wardhani et al., 2023; Alifia et al., 2024; Balqis et al., 2024), termasuk adaptasi modern Warung Madura (Pritanjaya & Legawa, 2025).
4. **Minimnya Analitik Keuangan Berbasis HPP dan Laba Bersih**

   - Laporan pada penelitian acuan (Mulyani & Najiyah, 2022) baru menampilkan grafik batang pemasukan/pengeluaran sederhana tanpa perhitungan **Harga Pokok Penjualan (HPP)**, **laba bersih**, **rata-rata nilai belanja (AOV)**, **persentase pertumbuhan omset antar-periode**, maupun proporsi penjualan per kategori.
   - **Celah:** Pemilik toko kesulitan mengambil keputusan bisnis berbasis data (seperti evaluasi margin produk dan penentuan prioritas restok).
5. **Kedalaman Verifikasi Sistem yang Masih Terbatas pada Uji Fungsional Dasar**

   - Pengujian pada artikel acuan hanya mencakup 10 skenario *Black-Box* kualitatif tanpa validasi batas keamanan antar-peran (*RBAC boundary testing*), konsistensi pengurangan stok atomik, maupun formulasi matematis kinerja POS.

### Ringkasan Matriks Perbandingan *Research Gap*

| Aspek                           | Mulyani & Najiyah (2022) *(Acuan)* | Studi POS Firebase Lain (2025–2026) | Penelitian Ini (`tokosaya`)                                                                   |
| :------------------------------ | :----------------------------------- | :----------------------------------- | :---------------------------------------------------------------------------------------------- |
| **Hak Akses (RBAC)**      | 1 Aktor (*Single-Actor*)           | Umumnya tanpa RBAC / khusus bengkel  | **RBAC Dinamis (`Owner` & `Kasir`) + Secondary `FirebaseApp`**                      |
| **Arsitektur Data**       | MySQL Konvensional                   | Cloud Firestore / RTDB standar       | **Cloud Firestore `WriteBatch` Atomik + *Offline-First Cache***                       |
| **Kecepatan Pasca-Login** | Tergantung respons server            | Menunggu kueri *cloud*             | **Instan (*In-Memory* + `SharedPreferences` Role Cache 0–5 ms)**                     |
| **Metode Pembayaran**     | Tunai dasar                          | Tunai / struk dasar                  | **4 Metode (Tunai + saran kembalian, QRIS dinamis, Transfer, E-Wallet)**                  |
| **Analitik Keuangan**     | Grafik batang sederhana              | Rekap transaksi dasar                | **Omset, Pertumbuhan %, AOV, Laba Bersih HPP, Grafik Tren & Donut 5 Kategori**            |
| **Pengujian**             | 10 uji *Black-Box* dasar           | *Black-Box* / SUS                  | **14 uji *Black-Box* + Isolasi RBAC + Konsistensi Atomik + `dart analyze` (0 error)** |

---

## 2. Novelty Utama (1 Kebaruan Inti yang Fokus & Tajam)

Agar selaras dengan standar *reviewer* jurnal SINTA 2 (JTIIK), penelitian ini difokuskan pada **1 *Novelty* Utama** yang menyatukan konteks masalah nyata Toko Madura dengan solusi arsitektur teknisnya:

> **Novelty Utama:** *Arsitektur pencegahan kecurangan operasional khusus pada **Toko Madura 24 jam yang dijaga pegawai secara bergantian siang–malam (*shift*)** — skenario nyata yang belum dibahas oleh Mulyani & Najiyah (2022) — melalui **isolasi hak akses dua peran (`RBAC Dual-Mode`)** di mana akun **Kasir dikunci ketat hanya pada 3 tab operasional** (`Scan Barang`, `Keranjang`, `Akun`) sedangkan **Owner memegang kontrol penuh 5 tab manajemen** (termasuk pembuatan akun staf melalui `Secondary FirebaseApp` / `OwnerUserCreator` tanpa memutus sesi, *bootstrap* Owner pertama, dan proteksi anti-*downgrade* Owner terakhir), yang dipadukan dengan **sinkronisasi Firebase *real-time*** berupa pencatatan nota dan pemotongan stok atomik (`Cloud Firestore WriteBatch`).*

### Fitur Pendukung Sistem (Bukan Diklaim sebagai *Novelty* Terpisah)
Untuk melengkapi operasional toko secara menyeluruh, aplikasi turut dilengkapi fitur pendukung berikut:
- ***Offline-First Caching*:** `SharedPreferences` + *in-memory role cache* (0–5 ms) dengan *timeout* sinkronisasi 4 detik agar transisi pasca-login responsif.
- **4 Kanal Pembayaran & Struk *Thermal*:** Tunai (dengan saran pecahan kembalian), QRIS dinamis, Transfer Bank, E-Wallet, dan pratinjau struk kertas *thermal* 58 mm/80 mm.
- **Dasbor Analitik Omset & Laba Bersih HPP:** Formulasi matematis Total Pembayaran ($T$), Laba Bersih ($L$), AOV, pertumbuhan omset ($G\%$), serta grafik tren & *donut* 5 kategori.
- **UI/UX Responsif Khas Toko Madura 24 Jam:** Desain responsif lintas perangkat (*Android/Web/Desktop*) dengan identitas visual merah–kuning dan tipografi *Poppins*.

---

## 3. Solusi Permasalahan

Pemetaan menyeluruh dari permasalahan operasional nyata di Toko Madura menuju solusi teknis yang diimplementasikan serta dampaknya:

| No | Permasalahan di Lapangan                                                                                                      | Solusi Teknis yang Diimplementasikan                                                                                                                                                                                      | Dampak / Hasil Terukur                                                                                                                                                     |
| :-: | :---------------------------------------------------------------------------------------------------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | Pencatatan penjualan manual lambat dan rawan salah hitung (*human error*) saat antrean ramai 24 jam.                        | Pemindai *barcode* kamera langsung (`mobile_scanner`) + pencarian manual + kalkulasi subtotal, diskon, dan kembalian otomatis di `PosProvider`.                                                                     | Proses *input* barang ke keranjang dan penghitungan kembalian instan serta bebas salah hitung (100% lulus uji T07–T09).                                                 |
| 2 | Penjaga kasir memiliki akses ke data sensitif (harga modal, omset, edit stok) bila memakai sistem satu akun.                  | Penerapan **RBAC (`owner` vs `kasir`)** pada `AuthService`, `HomeCatalogScreen`, `MainNavigationScreen`, dan `RoleManagementScreen`.                                                                    | *Kasir* terisolasi penuh pada 3 tab operasional (*Scan*, *Keranjang*, *Akun*); menu Stok, Laporan, Pengaturan, dan Kelola Role diblokir (100% lulus uji T02–T06). |
| 3 | Pemotongan stok sering tidak sinkron dengan nota penjualan saat koneksi internet warung tidak stabil.                         | Penggunaan **Cloud Firestore `WriteBatch`** (simpan `transaksi` + `increment(-qty)` pada `products` secara atomik) + **cache `SharedPreferences`**.                                                 | Menjamin integritas stok (tidak negatif / tidak selisih) dan katalog tetap termuat saat jaringan lambat (lulus uji T11 & T14).                                             |
| 4 | Aplikasi terasa lambat/macet (*loading* lama) setelah login karena menunggu respons jaringan Firestore.                     | Penghapusan dialog modal pemblokir pasca-login, penambahan ***in-memory role cache***, cache `SharedPreferences`, serta *timeout* sinkronisasi 4 detik.                                                       | Transisi dari halaman Login ke halaman utama sesuai peran berlangsung responsif (~0–5 ms dari *cache*, lulus uji T01).                                                  |
| 5 | Konsumen modern semakin sering bertransaksi non-tunai, sementara warung belum memiliki pencatatan pembayaran digital terpadu. | Penyediaan **4 metode pembayaran** (**Tunai**, **QRIS dinamis**, **Transfer Bank**, **E-Wallet**) dan struk digital *thermal* pada `CheckoutScreen` & `ReceiptScreen`.                | Seluruh transaksi tunai maupun non-tunai tercatat otomatis dalam satu sistem dan menghasilkan bukti struk rapi (lulus uji T10).                                            |
| 6 | Pemilik toko kesulitan mengetahui stok yang hampir habis serta besaran laba bersih harian/bulanan.                            | Fitur **Kelola Stok** (indikator stok aman/menipis, notifikasi lonceng, restok cepat, scan tambah produk) & **Laporan Omset Keuangan** (omset, pertumbuhan %, AOV, laba bersih HPP, grafik tren & *donut*). | Pemilik memperoleh visibilitas penuh atas persediaan kritis dan profitabilitas toko secara *real-time* (lulus uji T12–T13).                                             |
