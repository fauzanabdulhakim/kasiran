# Product Requirements Document - Aplikasi Kasir/Point of Sales

## 1. Gambaran Produk

### 1.1 Nama Produk
Aplikasi Kasir/Point of Sales (POS)

### 1.2 Deskripsi Produk
Aplikasi kasir atau Point of Sales (POS) yang dirancang untuk membantu pemilik usaha kecil dan menengah dalam mengelola transaksi penjualan, manajemen stok, pelanggan, dan laporan keuangan. Aplikasi ini dapat berjalan secara offline dengan penyimpanan lokal dan memiliki kemampuan sinkronisasi data dengan akun Google untuk backup dan akses multi-device.

### 1.3 Tujuan Produk
- Memudahkan pengelolaan transaksi penjualan harian
- Memberikan kemampuan manajemen stok barang yang efektif
- Menyediakan riwayat penjualan dan laporan keuangan
- Memungkinkan sinkronisasi data antar perangkat melalui akun Google
- Menyediakan fitur pencetakan struk/nota menggunakan thermal printer Bluetooth

## 2. Fitur Utama

### 2.1 Fitur Transaksi
- Kasir lengkap dengan kemampuan menambahkan barang, menghitung total, dan menerima pembayaran
- Pencetakan struk/nota menggunakan thermal printer Bluetooth (58mm dan 80mm)
- Pengaturan diskon per barang
- Pembayaran tunai dengan fitur kalkulasi kembalian

### 2.2 Manajemen Stok
- Penambahan dan pengelolaan barang dengan kategori
- Pelacakan stok masuk dan keluar
- Notifikasi stok minimum

### 2.3 Manajemen Pelanggan
- Penyimpanan informasi member/pelanggan tetap
- Riwayat transaksi per pelanggan

### 2.4 Laporan dan Riwayat
- Riwayat penjualan harian, mingguan, bulanan
- Histori uang masuk, keluar, dan laba rugi
- Laporan keuangan sederhana

### 2.5 Pengaturan dan Personalisasi
- Custom nama toko, alamat, dan logo untuk struk/nota
- Mode dark dan light
- Sinkronisasi data dengan akun Google
- Akses dengan atau tanpa login Google (mode offline)

### 2.6 Platform Support
- Android (minimum API 21)
- iOS (minimum iOS 12)
- Responsif untuk smartphone dan tablet

## 3. User Stories

### 3.1 Pengguna Tanpa Login (Mode Offline)
Sebagai pengguna tanpa akun Google, saya ingin:
- Menggunakan aplikasi kasir tanpa perlu login
- Menyimpan semua data secara lokal di perangkat
- Mencetak struk/nota menggunakan thermal printer Bluetooth
- Mengelola stok barang dan kategori
- Melihat riwayat penjualan dan laporan keuangan

### 3.2 Pengguna Dengan Login (Mode Sync)
Sebagai pengguna dengan akun Google, saya ingin:
- Login menggunakan akun Google untuk mengakses fitur sinkronisasi
- Menyinkronkan data antar perangkat (Android/iOS)
- Backup data ke akun Google
- Mengakses semua fitur mode offline ditambah kemampuan sinkronisasi

## 4. User Personas

### 4.1 Pemilik Toko Kecil
- Usia: 25-50 tahun
- Latar belakang: Pemilik toko kelontong, warung, atau usaha kecil
- Tujuan: Mencari solusi kasir yang mudah digunakan dan terjangkau
- Kebutuhan: Manajemen stok, pencatatan penjualan, dan pencetakan struk

### 4.2 Kasir Toko
- Usia: 18-35 tahun
- Latar belakang: Karyawan toko yang menangani transaksi penjualan
- Tujuan: Memproses transaksi dengan cepat dan akurat
- Kebutuhan: Antarmuka yang intuitif dan proses transaksi yang efisien

## 5. Persyaratan Non-Fungsional

### 5.1 Kinerja
- Waktu respons aplikasi maksimal 2 detik untuk operasi dasar
- Kemampuan menyimpan hingga 10.000 transaksi secara lokal
- Kompatibilitas dengan berbagai merek thermal printer Bluetooth

### 5.2 Keamanan
- Data pengguna disimpan secara aman di perangkat
- Enkripsi data saat sinkronisasi dengan Google
- Perlindungan terhadap akses tidak sah

### 5.3 Ketersediaan
- Aplikasi dapat berjalan sepenuhnya dalam mode offline
- Sinkronisasi data hanya dilakukan saat koneksi internet tersedia
- Backup otomatis ke akun Google (jika login)

### 5.4 Kompatibilitas
- Android 5.0 (API 21) dan versi di atasnya
- iOS 12.0 dan versi di atasnya
- Mendukung berbagai ukuran layar (smartphone dan tablet)

## 6. Batasan Produk

### 6.1 Batasan Teknis
- Tidak mendukung printer selain thermal printer Bluetooth
- Tidak mendukung platform desktop (hanya mobile)
- Tidak mendukung integrasi dengan sistem pembayaran online

### 6.2 Batasan Fungsional
- Hanya mendukung satu toko per akun
- Tidak mendukung multi-user dengan level akses berbeda
- Tidak mendukung integrasi dengan marketplace

## 7. Kriteria Keberhasilan

### 7.1 Metrik Utama
- Jumlah transaksi yang diproses per hari
- Jumlah pengguna aktif bulanan
- Rating rata-rata di toko aplikasi
- Jumlah data yang berhasil disinkronkan

### 7.2 Target Kinerja
- Minimal 100 transaksi per hari per pengguna aktif
- Rating minimal 4.0 dari 5.0 di toko aplikasi
- Waktu sinkronisasi data kurang dari 5 detik untuk 1000 transaksi