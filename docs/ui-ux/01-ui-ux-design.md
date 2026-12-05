# Desain UI/UX - Aplikasi Kasir/Point of Sales

## 1. Prinsip Desain

### 1.1 Tujuan Desain
Menciptakan antarmuka yang intuitif, efisien, dan menyenangkan untuk digunakan oleh pemilik usaha kecil dan kasir dalam melakukan transaksi penjualan sehari-hari.

### 1.2 Prinsip Utama
1. **Simplicity**: Desain yang bersih dan tidak berbelit-belit
2. **Efficiency**: Proses transaksi yang cepat dan efisien
3. **Accessibility**: Mudah digunakan oleh pengguna dengan latar belakang teknologi yang berbeda
4. **Consistency**: Konsistensi dalam elemen desain dan interaksi
5. **Responsiveness**: Desain yang responsif untuk berbagai ukuran layar

## 2. Arsitektur Informasi

### 2.1 Struktur Navigasi Utama
```
Dashboard
├── Kasir (Transaksi)
├── Barang
│   ├── Daftar Barang
│   ├── Kategori
│   └── Stok
├── Pelanggan
├── Laporan
│   ├── Riwayat Penjualan
│   ├── Keuangan
│   └── Laba Rugi
├── Pengaturan
│   ├── Profil Toko
│   ├── Printer
│   ├── Akun
│   └── Tema
└── Sinkronisasi
```

### 2.2 User Flow
1. **Flow Transaksi**:
   - Dashboard → Kasir → Pilih Barang → Hitung Total → Pembayaran → Cetak Struk
2. **Flow Manajemen Barang**:
   - Dashboard → Barang → Tambah/Ubah/Hapus Barang
3. **Flow Laporan**:
   - Dashboard → Laporan → Pilih Jenis Laporan → Lihat Detail

## 3. Desain Komponen UI

### 3.1 Palet Warna
#### Mode Light
- **Primary**: #4361ee (Blue)
- **Secondary**: #3f37c9 (Indigo)
- **Success**: #4cc9f0 (Cyan)
- **Warning**: #f72585 (Pink)
- **Danger**: #e63946 (Red)
- **Background**: #ffffff (White)
- **Surface**: #f8f9fa (Light Gray)
- **Text**: #212529 (Dark Gray)

#### Mode Dark
- **Primary**: #4895ef (Blue)
- **Secondary**: #560bad (Purple)
- **Success**: #4cc9f0 (Cyan)
- **Warning**: #f72585 (Pink)
- **Danger**: #f28482 (Light Red)
- **Background**: #121212 (Dark)
- **Surface**: #1e1e1e (Darker Gray)
- **Text**: #e0e0e0 (Light Gray)

### 3.2 Tipografi
- **Font Family**: 
  - Primary: Inter (modern, bersih)
  - Fallback: System fonts
- **Font Sizes**:
  - Heading 1: 24px (judul utama)
  - Heading 2: 20px (judul section)
  - Body: 16px (teks utama)
  - Caption: 14px (keterangan)
  - Small: 12px (label kecil)

### 3.3 Elemen UI
1. **Tombol**
   - Primary Button: Latar warna primary, teks putih
   - Secondary Button: Border warna primary, teks primary
   - Danger Button: Latar warna danger, teks putih
   - Icon Button: Tombol dengan ikon saja

2. **Input Fields**
   - Rounded corners: 8px
   - Padding: 12px
   - Border: 1px solid #ced4da (light) / #495057 (dark)

3. **Cards**
   - Elevation: 2dp
   - Rounded corners: 12px
   - Padding: 16px

## 4. Desain Layar Utama

### 4.1 Dashboard
```
+--------------------------------------------------+
| [Logo Toko]               [Notifikasi] [Profil] |
|                                                  |
| Selamat Datang, [Nama]                           |
|                                                  |
| [Card Statistik] [Card Statistik] [Card Stok]    |
|                                                  |
| Transaksi Terbaru                                |
| [List transaksi terakhir]                        |
|                                                  |
| [Tombol Kasir Besar]                             |
+--------------------------------------------------+
```

### 4.2 Layar Kasir
```
+--------------------------------------------------+
| < Kembali        Kasir                [Keranjang]|
|                                                  |
| [Search Bar]                                     |
|                                                  |
| [Grid Kategori]                                  |
|                                                  |
| [List Barang]                                    |
|                                                  |
| [Keranjang Belanja]                              |
|                                                  |
| [Total: Rp0]         [Tombol Bayar]              |
+--------------------------------------------------+
```

### 4.3 Layar Pembayaran
```
+--------------------------------------------------+
| < Kembali        Pembayaran                      |
|                                                  |
| Ringkasan Belanja                                |
| [List item]                                      |
|                                                  |
| Subtotal:    RpXXX                               |
| Diskon:      RpXXX                               |
| Total:       RpXXX                               |
|                                                  |
| Jumlah Bayar: [Input Field]                      |
| Kembalian:    RpXXX                              |
|                                                  |
| [Tombol Cetak Struk] [Tombol Selesai]            |
+--------------------------------------------------+
```

### 4.4 Layar Daftar Barang
```
+--------------------------------------------------+
| < Kembali        Barang               [Tambah +] |
|                                                  |
| [Tab Kategori]                                   |
|                                                  |
| [Search Bar]                                     |
|                                                  |
| [List Barang]                                    |
| - Nama Barang                                    |
| - Kategori | Stok | Harga                       |
| - [Edit] [Hapus]                                 |
+--------------------------------------------------+
```

### 4.5 Layar Tambah/Edit Barang
```
+--------------------------------------------------+
| < Kembali        Tambah Barang                   |
|                                                  |
| [Input Nama Barang]                              |
| [Input Kategori]                                 |
| [Input Harga]                                    |
| [Input Stok]                                     |
| [Input Diskon]                                   |
|                                                  |
| [Tombol Simpan]                                  |
+--------------------------------------------------+
```

## 5. Desain Responsif

### 5.1 Smartphone (Portrait)
- Lebar layar: 320px - 480px
- Satu kolom utama
- Tombol besar untuk sentuhan mudah
- Navigasi bottom bar

### 5.2 Smartphone (Landscape)
- Lebar layar: 481px - 768px
- Dua kolom jika memungkinkan
- Tetap menggunakan bottom bar

### 5.3 Tablet
- Lebar layar: 769px+
- Multi-kolom untuk efisiensi ruang
- Side navigation drawer
- Tombol aksi mengambang (FAB)

## 6. Interaksi dan Animasi

### 6.1 Transisi
- Navigasi antar layar: Slide horizontal
- Dialog dan modal: Fade in/out
- Perubahan state: Smooth color transitions

### 6.2 Feedback
- Tombol: Ripple effect saat ditekan
- Input: Highlight saat fokus
- Aksi: Snackbar untuk konfirmasi

### 6.3 Loading States
- Skeleton screens untuk konten yang sedang dimuat
- Progress bar untuk proses yang memakan waktu
- Spinner untuk aksi instan

## 7. Aksesibilitas

### 7.1 Kontras Warna
- Rasio kontras minimum 4.5:1 untuk teks
- Mode high contrast untuk pengguna dengan gangguan penglihatan

### 7.2 Navigasi Keyboard
- Tab order yang logis
- Indikator fokus yang jelas
- Shortcut keyboard untuk aksi umum

### 7.3 Screen Reader
- Label yang deskriptif untuk elemen UI
- ARIA attributes untuk komponen kustom
- Pengumuman perubahan konten

## 8. Desain Struk/Nota

### 8.1 Format Struk 58mm
```
      NAMA TOKO
     Alamat Toko
   Telp: 08123456789

  Tanggal: DD/MM/YYYY HH:MM
  No. Nota: XXXXXXXX

----------------------------
NAMA BARANG     QTY  HARGA
----------------------------
Barang A        2    20.000
Barang B        1    15.000
----------------------------
Diskon:         0
Subtotal:       35.000
----------------------------
TOTAL:          35.000
BAYAR:          50.000
KEMBALI:        15.000

     Terima kasih!
  Barang yang sudah dibeli
   tidak dapat ditukar/dikembalikan
```

### 8.2 Format Struk 80mm
```
                 NAMA TOKO
                Alamat Toko
              Telp: 08123456789

         Tanggal: DD/MM/YYYY HH:MM
              No. Nota: XXXXXXXX

----------------------------------------
NAMA BARANG              QTY     HARGA
----------------------------------------
Barang A                 2       20.000
Barang B                 1       15.000
----------------------------------------
Diskon:                          0
Subtotal:                        35.000
----------------------------------------
TOTAL:                           35.000
BAYAR:                           50.000
KEMBALI:                         15.000

              Terima kasih!
         Barang yang sudah dibeli
          tidak dapat ditukar/dikembalikan
```

## 9. Prototipe dan Wireframe

### 9.1 Tools yang Digunakan
- Figma untuk desain dan prototipe interaktif
- Sketch (alternatif)
- Adobe XD (alternatif)

### 9.2 Deliverables
1. **Wireframes** untuk semua layar utama
2. **High-fidelity mockups** untuk layar kunci
3. **Interactive prototype** untuk user testing
4. **Design system** dokumentasi komponen

## 10. Pedoman Implementasi

### 10.1 Komponen Reusable
- Button: Komponen tombol dengan berbagai varian
- InputField: Komponen input dengan validasi
- Card: Komponen card untuk konten
- ListItem: Komponen untuk item dalam list
- Header: Komponen header dengan navigasi

### 10.2 Responsive Breakpoints
- xs: 0px - 480px (Smartphone kecil)
- sm: 481px - 768px (Smartphone besar/Tablet kecil)
- md: 769px - 1024px (Tablet)
- lg: 1025px+ (Tablet besar/Desktop kecil)

### 10.3 Spacing System
- xs: 4px
- sm: 8px
- md: 16px
- lg: 24px
- xl: 32px
- xxl: 48px