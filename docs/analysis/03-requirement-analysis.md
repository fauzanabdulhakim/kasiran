# Analisis Kebutuhan - Aplikasi Kasir/Point of Sales

## 1. Gambaran Umum

### 1.1 Latar Belakang
Aplikasi kasir/point of sales (POS) dikembangkan untuk membantu pemilik usaha kecil dan menengah dalam mengelola transaksi penjualan, manajemen stok, pelanggan, dan laporan keuangan. Dengan semakin banyaknya UMKM yang beralih ke solusi digital, kebutuhan akan aplikasi kasir yang terjangkau, mudah digunakan, dan dapat diandalkan semakin meningkat.

### 1.2 Tujuan
Tujuan dari analisis kebutuhan ini adalah untuk:
1. Mengidentifikasi dan mendokumentasikan semua kebutuhan fungsional dan non-fungsional aplikasi
2. Memahami ekspektasi pengguna akhir
3. Menentukan batasan dan asumsi proyek
4. Menyediakan dasar untuk desain sistem dan pengembangan

## 2. Metodologi Analisis

### 2.1 Pendekatan
Analisis kebutuhan dilakukan dengan pendekatan kombinatif:
- **Studi literatur**: Analisis solusi POS yang ada di pasar
- **Wawancara pengguna**: Diskusi dengan pemilik toko kecil dan kasir
- **Analisis kompetitor**: Studi terhadap fitur-fitur aplikasi POS populer
- **Best practices**: Referensi terhadap prinsip desain dan pengembangan aplikasi mobile

### 2.2 Stakeholder
1. **Pengguna Utama**:
   - Pemilik toko kecil
   - Kasir toko
   - Staff administrasi toko

2. **Pengguna Sekunder**:
   - Pengembang aplikasi
   - Tim support
   - Administrator sistem

## 3. Kebutuhan Fungsional

### 3.1 Kebutuhan Transaksi

#### 3.1.1 Kasir dan Penjualan
- **FR-001**: Sistem harus memungkinkan pengguna untuk menambahkan barang ke keranjang belanja
- **FR-002**: Sistem harus dapat menghitung total harga secara otomatis
- **FR-003**: Sistem harus mendukung penerapan diskon per item
- **FR-004**: Sistem harus memungkinkan pengguna untuk memasukkan jumlah pembayaran
- **FR-005**: Sistem harus menghitung kembalian secara otomatis
- **FR-006**: Sistem harus memungkinkan pencetakan struk/nota melalui printer thermal Bluetooth

#### 3.1.2 Manajemen Barang
- **FR-007**: Sistem harus memungkinkan penambahan, pengeditan, dan penghapusan barang
- **FR-008**: Sistem harus mendukung kategori barang
- **FR-009**: Sistem harus melacak stok barang secara real-time
- **FR-010**: Sistem harus memberikan notifikasi ketika stok barang menipis
- **FR-011**: Sistem harus memungkinkan pengaturan harga dan diskon per barang

#### 3.1.3 Manajemen Pelanggan
- **FR-012**: Sistem harus memungkinkan penambahan, pengeditan, dan penghapusan pelanggan
- **FR-013**: Sistem harus menyimpan riwayat transaksi per pelanggan
- **FR-014**: Sistem harus memungkinkan pengguna memilih pelanggan dalam transaksi

#### 3.1.4 Laporan dan Riwayat
- **FR-015**: Sistem harus menyimpan riwayat semua transaksi
- **FR-016**: Sistem harus menyediakan laporan penjualan harian, mingguan, dan bulanan
- **FR-017**: Sistem harus menyediakan laporan keuangan sederhana (laba rugi)
- **FR-018**: Sistem harus memungkinkan filter laporan berdasarkan tanggal

#### 3.1.5 Pengaturan dan Personalisasi
- **FR-019**: Sistem harus memungkinkan kustomisasi nama toko, alamat, dan logo
- **FR-020**: Sistem harus menyediakan mode tampilan terang dan gelap
- **FR-021**: Sistem harus memungkinkan pengaturan tipe printer (58mm/80mm)
- **FR-022**: Sistem harus mendukung sinkronisasi data dengan akun Google

### 3.2 Kebutuhan Non-Transaksi

#### 3.2.1 Autentikasi dan Otorisasi
- **FR-023**: Sistem harus memungkinkan login menggunakan akun Google
- **FR-024**: Sistem harus dapat digunakan tanpa login (mode offline)
- **FR-025**: Sistem harus melindungi data pengguna dengan enkripsi

#### 3.2.2 Sinkronisasi Data
- **FR-026**: Sistem harus menyinkronkan data antar perangkat ketika online
- **FR-027**: Sistem harus menyimpan data secara lokal ketika offline
- **FR-028**: Sistem harus menangani konflik data saat sinkronisasi

## 4. Kebutuhan Non-Fungsional

### 4.1 Kebutuhan Kinerja
- **NFR-001**: Waktu respons aplikasi tidak boleh lebih dari 2 detik untuk operasi dasar
- **NFR-002**: Aplikasi harus dapat menyimpan hingga 50.000 transaksi secara lokal
- **NFR-003**: Waktu startup aplikasi tidak boleh lebih dari 3 detik
- **NFR-004**: Penggunaan memori aplikasi tidak boleh lebih dari 200MB dalam kondisi normal

### 4.2 Kebutuhan Keandalan
- **NFR-005**: Aplikasi harus memiliki uptime 99% dalam mode offline
- **NFR-006**: Sistem harus memiliki mekanisme recovery dari crash
- **NFR-007**: Data tidak boleh hilang dalam kondisi normal penggunaan

### 4.3 Kebutuhan Keamanan
- **NFR-008**: Data pengguna harus disimpan secara aman di perangkat
- **NFR-009**: Data yang disinkronkan harus dienkripsi
- **NFR-010**: Aplikasi harus melindungi terhadap akses tidak sah

### 4.4 Kebutuhan Ketersediaan
- **NFR-011**: Aplikasi harus dapat berjalan sepenuhnya dalam mode offline
- **NFR-012**: Sinkronisasi data hanya dilakukan saat koneksi internet tersedia
- **NFR-013**: Backup otomatis ke akun Google (jika login)

### 4.5 Kebutuhan Kompatibilitas
- **NFR-014**: Aplikasi harus kompatibel dengan Android 5.0+ dan iOS 12.0+
- **NFR-015**: Aplikasi harus mendukung berbagai merek printer thermal Bluetooth
- **NFR-016**: Aplikasi harus responsif untuk smartphone dan tablet

### 4.6 Kebutuhan Usability
- **NFR-017**: Antarmuka harus intuitif untuk pengguna awam
- **NFR-018**: Proses transaksi harus dapat diselesaikan dalam < 30 detik
- **NFR-019**: Aplikasi harus menyediakan tutorial atau help section
- **NFR-020**: Aplikasi harus mendukung aksesibilitas (screen reader, kontras tinggi)

## 5. Batasan Sistem

### 5.1 Batasan Teknis
- **CTR-001**: Aplikasi hanya akan tersedia untuk platform mobile (Android dan iOS)
- **CTR-002**: Tidak mendukung integrasi dengan sistem pembayaran online
- **CTR-003**: Hanya mendukung printer thermal Bluetooth
- **CTR-004**: Tidak mendukung multi-user dengan level akses berbeda

### 5.2 Batasan Fungsional
- **CTR-005**: Hanya mendukung satu toko per akun
- **CTR-006**: Tidak mendukung integrasi dengan marketplace
- **CTR-007**: Tidak mendukung fitur akuntansi lanjutan
- **CTR-008**: Tidak mendukung multi-bahasa (hanya Bahasa Indonesia)

### 5.3 Batasan Operasional
- **CTR-009**: Pengguna bertanggung jawab atas backup data lokal
- **CTR-010**: Sinkronisasi data tergantung pada kuota Google Drive pengguna
- **CTR-011**: Tidak menyediakan support hardware printer

## 6. Asumsi dan Ketergantungan

### 6.1 Asumsi
- **AS-001**: Pengguna memiliki perangkat smartphone/tablet dengan sistem operasi yang didukung
- **AS-002**: Pengguna memiliki printer thermal Bluetooth jika ingin menggunakan fitur cetak
- **AS-003**: Pengguna memiliki akun Google untuk menggunakan fitur sinkronisasi
- **AS-004**: Pengguna memiliki koneksi internet untuk sinkronisasi data (opsional)

### 6.2 Ketergantungan Eksternal
- **DEP-001**: Google Sign-In API untuk autentikasi
- **DEP-002**: Google Drive API untuk penyimpanan cloud
- **DEP-003**: Bluetooth API untuk komunikasi dengan printer
- **DEP-004**: App stores (Google Play, App Store) untuk distribusi

## 7. Prioritas Fitur

### 7.1 Must Have (Essential)
1. Sistem kasir dasar
2. Manajemen barang dan stok
3. Penyimpanan data lokal
4. Pencetakan struk/nota
5. Mode offline penuh

### 7.2 Should Have (Important)
1. Manajemen pelanggan
2. Laporan penjualan dasar
3. Pengaturan toko (nama, alamat, logo)
4. Mode terang/gelap
5. Login dengan Google

### 7.3 Could Have (Nice to Have)
1. Sinkronisasi data dengan Google Drive
2. Laporan keuangan lanjutan
3. Statistik penjualan
4. Notifikasi stok menipis
5. Backup otomatis

### 7.4 Won't Have (Future Release)
1. Integrasi pembayaran digital
2. Multi-user dengan permission
3. Integrasi marketplace
4. Fitur akuntansi lanjutan
5. Multi-bahasa

## 8. User Personas dan Use Cases

### 8.1 Persona 1: Bapak Surya (Toko Kelontong)
**Profil**: Pemilik toko kelontong berumur 45 tahun, pendidikan SMP, pengalaman teknologi dasar

**Goals**:
- Mencatat penjualan harian dengan cepat
- Mengelola stok barang
- Mencetak struk untuk pelanggan
- Melihat omzet harian

**Pain Points**:
- Sering lupa stok barang
- Kesulitan menghitung omzet harian
- Buku catatan sering hilang/rusak

**Use Cases**:
1. Membuka aplikasi dan langsung ke layar kasir
2. Menambahkan barang ke keranjang dengan pencarian cepat
3. Menghitung total dan menerima pembayaran
4. Mencetak struk untuk pelanggan
5. Melihat laporan penjualan harian

### 8.2 Persona 2: Mbak Rina (Warung Makan)
**Profil**: Pengelola warung makan berumur 30 tahun, pendidikan SMA, pengalaman teknologi menengah

**Goals**:
- Mencatat transaksi dengan cepat saat sibuk
- Mengelola menu harian
- Mencatat pelanggan tetap
- Melihat penghasilan mingguan

**Pain Points**:
- Kesulitan menghitung penghasilan harian
- Sering terjadi kesalahan perhitungan
- Tidak ada catatan pelanggan tetap

**Use Cases**:
1. Menggunakan mode cepat untuk transaksi
2. Mengelola kategori menu makanan
3. Menambahkan pelanggan tetap
4. Melihat riwayat transaksi pelanggan
5. Mencetak laporan mingguan

## 9. User Journey Maps

### 9.1 Journey: Proses Transaksi Dasar
1. **Awal**: Pengguna membuka aplikasi
2. **Navigasi**: Menuju layar kasir
3. **Pencarian**: Mencari barang dengan nama atau barcode
4. **Penambahan**: Menambahkan barang ke keranjang
5. **Perhitungan**: Sistem menghitung total otomatis
6. **Pembayaran**: Memasukkan jumlah uang pembayaran
7. **Kembalian**: Sistem menghitung kembalian
8. **Cetak**: Mencetak struk/nota
9. **Selesai**: Transaksi selesai dan disimpan

### 9.2 Journey: Manajemen Barang
1. **Awal**: Pengguna membuka menu barang
2. **Lihat**: Melihat daftar barang yang ada
3. **Tambah**: Menambah barang baru dengan detail
4. **Kategori**: Memilih atau membuat kategori baru
5. **Simpan**: Menyimpan informasi barang
6. **Konfirmasi**: Barang berhasil ditambahkan

## 10. Gap Analysis

### 10.1 Gap Terhadap Solusi yang Ada
| Fitur | Solusi Kompetitor | Aplikasi Kita | Gap |
|-------|-------------------|---------------|-----|
| Mode Offline | Sebagian besar memerlukan internet | Full offline support | + |
| Harga | Kebanyakan berbayar bulanan | Gratis tanpa biaya berlangganan | + |
| Sinkronisasi | Terbatas atau berbayar | Gratis dengan Google Drive | + |
| UI/UX | Banyak yang kompleks | Sederhana dan intuitif | + |
| Printer Support | Terbatas pada merek tertentu | Kompatibel dengan banyak merek | + |

### 10.2 Gap Terhadap Kebutuhan Pengguna
| Kebutuhan | Solusi Saat Ini | Aplikasi Kita | Gap |
|-----------|-----------------|---------------|-----|
| Kemudahan Penggunaan | Kurang intuitif | Desain berfokus pengguna awam | + |
| Harga Terjangkau | Biaya berlangganan | Gratis | + |
| Fleksibilitas | Terbatas | Hybrid (online/offline) | + |
| Backup Data | Manual atau berbayar | Otomatis dengan Google Drive | + |
| Dukungan Hardware | Terbatas | Kompatibel dengan banyak printer | + |

## 11. Risk Analysis

### 11.1 Risiko Teknis
| Risiko | Probabilitas | Dampak | Mitigasi |
|--------|--------------|--------|----------|
| Kompatibilitas printer | Tinggi | Tinggi | Testing dengan berbagai merek |
| Performa pada device low-end | Sedang | Tinggi | Optimasi kode dan database |
| Sinkronisasi data gagal | Rendah | Sedang | Implementasi retry mechanism |
| Crash aplikasi | Sedang | Tinggi | Testing menyeluruh dan monitoring |

### 11.2 Risiko Bisnis
| Risiko | Probabilitas | Dampak | Mitigasi |
|--------|--------------|--------|----------|
| Adopsi pengguna rendah | Sedang | Tinggi | User testing dan feedback |
| Persaingan pasar | Tinggi | Sedang | Fokus pada diferensiasi unik |
| Perubahan kebutuhan pengguna | Rendah | Sedang | Fleksibilitas dalam desain |
| Kebijakan platform berubah | Rendah | Tinggi | Monitoring dan adaptasi cepat |

## 12. Success Criteria

### 12.1 Metrik Teknis
- Waktu startup aplikasi < 2 detik
- Waktu respons transaksi < 1 detik
- Crash rate < 0.1%
- Coverage testing > 80%

### 12.2 Metrik Bisnis
- Jumlah download mingguan > 1000
- Retention rate 7 hari > 40%
- Jumlah transaksi per pengguna aktif > 10/hari
- Rating rata-rata di store > 4.0

### 12.3 Metrik Pengguna
- NPS (Net Promoter Score) > 50
- Waktu untuk menyelesaikan transaksi < 30 detik
- Jumlah fitur yang digunakan per sesi > 5
- Feedback positif dari user testing > 80%

## 13. Kesimpulan

Analisis kebutuhan ini telah mengidentifikasi bahwa aplikasi kasir/POS yang akan dikembangkan harus fokus pada:
1. **Kemudahan penggunaan** untuk pengguna awam
2. **Fungsionalitas offline penuh** sebagai diferensiator utama
3. **Integrasi yang fleksibel** dengan Google services
4. **Kompatibilitas hardware** dengan berbagai printer thermal
5. **Performa yang optimal** bahkan di device dengan spesifikasi rendah

Dengan memenuhi kebutuhan ini, aplikasi diharapkan dapat menjadi solusi yang efektif dan efisien bagi UMKM kecil dalam mengelola operasional penjualan mereka.