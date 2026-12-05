# Kebijakan Privasi — Kasiran POS

**Tanggal Berlaku:** 14 Desember 2024  
**Terakhir Diperbarui:** 5 Desember 2026  
**Versi Aplikasi:** 1.3.0

---

## 1. Pengantar

Selamat datang di **Kasiran POS** ("kami" atau "Aplikasi"). Kebijakan Privasi ini menjelaskan bagaimana Kasiran POS menangani, menyimpan, dan melindungi informasi Anda saat menggunakan aplikasi kasir ini.

> **PENTING:** Kasiran POS dirancang dengan prinsip **100% offline-first**. Seluruh data bisnis (produk, kategori, pelanggan, transaksi, dan pembukuan keuangan) disimpan secara lokal di perangkat Anda. Kami tidak mengumpulkan, memantau, atau mengirimkan data bisnis Anda ke server pihak mana pun.

---

## 2. Data yang Disimpan Secara Lokal di Perangkat

Aplikasi hanya menyimpan data yang Anda masukkan secara langsung untuk menjalankan operasional kasir:
- **Profil Toko:** Nama toko, alamat, logo, mode bisnis, dan pengaturan cetak struk (58mm/80mm).
- **Produk & Kategori:** Nama produk, harga, stok, diskon, kode barcode/QR, dan foto produk (opsional).
- **Pelanggan (Opsional):** Nama, kontak, dan pengaturan diskon member yang Anda catat sendiri.
- **Transaksi & Keuangan:** Riwayat penjualan, potongan harga, metode pembayaran, catatan pemasukan/pengeluaran, dan laporan ekspor (PDF/CSV) yang Anda buat sendiri.
- **Keamanan Lokal:** Hash PIN terenkripsi (menggunakan *salted HMAC-SHA256* di *secure storage* perangkat) serta preferensi autentikasi biometrik (diproses sepenuhnya oleh sistem operasi perangkat; kami tidak pernah mengakses data biometrik mentah Anda).

---

## 3. Penggunaan Koneksi Internet & Izin Perangkat

Aplikasi dapat meminta izin berikut sesuai fitur yang Anda gunakan:
- **Bluetooth (`BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`):** Hanya untuk menghubungkan dan mencetak struk pada printer thermal Bluetooth.
- **Kamera (`CAMERA`):** Hanya untuk memindai barcode/QR produk dan mengambil foto produk.
- **Penyimpanan / Ekspor:** Hanya untuk menyimpan laporan PDF/CSV yang Anda ekspor ke folder `Download/KasiranPOS` atau memilih foto produk melalui *Android Photo Picker*.
- **Biometrik (`USE_BIOMETRIC`):** Hanya untuk membuka kunci menu Keuangan apabila Anda mengaktifkan kunci PIN/Biometrik.
- **Internet (`INTERNET`, `ACCESS_NETWORK_STATE`):** Hanya digunakan untuk memeriksa ketersediaan pembaruan aplikasi di Google Play Store dan membuka tautan bantuan saat Anda menekannya. Tidak ada data bisnis atau data pribadi pengguna yang dikirimkan.

---

## 4. Keamanan & Kontrol Data

- Seluruh data bisnis berada di penyimpanan lokal perangkat Anda (`SQLite`).
- Pencadangan otomatis ke cloud Android dinonaktifkan (`allowBackup="false"` dan `dataExtractionRules`) guna mencegah data bisnis keluar dari perangkat tanpa sepengetahuan Anda.
- Aplikasi **tidak menampilkan iklan** dan **tidak menyertakan SDK analitik/pelacakan pihak ketiga**.
- Anda memiliki kendali penuh untuk mengubah, mengekspor (PDF/CSV), atau menghapus seluruh data kapan saja melalui pengaturan aplikasi atau dengan menghapus data aplikasi pada perangkat Anda.

---

## 5. Hubungi Kami

Jika Anda memiliki pertanyaan terkait Kebijakan Privasi ini, silakan hubungi kami melalui:
- **Email (Contoh/Dummy):** support@example.com
- **Repositori & Dukungan:** https://github.com/fauzanabdulhakim/kasiran
- **Pengembang:** Kasiran POS Contributors
