# Desain Database - Aplikasi Kasir/Point of Sales

## 1. Gambaran Umum

### 1.1 Tujuan Dokumen
Dokumen ini menjelaskan desain database untuk aplikasi kasir/point of sales, mencakup struktur tabel, relasi, dan pertimbangan desain untuk mendukung fitur aplikasi.

### 1.2 Teknologi Database
- **Platform**: SQLite (dengan Room pada Android / CoreData pada iOS)
- **Tipe**: Relational Database
- **Storage**: Local storage pada perangkat pengguna

## 2. Entity Relationship Diagram

```
+----------------+       +----------------+       +----------------+
|   categories   |<------|   products     |<------| transaction_   |
+----------------+       +----------------+       | items          |
| id (PK)        |       | id (PK)        |       +----------------+
| name           |       | name           |       | id (PK)        |
| created_at     |       | category_id(FK)|       | transaction_id |
+----------------+       | category_name  |       | product_id     |
                         | price          |       | product_name   |
                         | stock          |       | quantity       |
                         | discount       |       | price          |
                         | created_at     |       | discount       |
                         | updated_at     |       |                |
                         +----------------+       +----------------+
                                                  |
                                                  |      +----------------+
                                                  +----->| transactions   |
                                                         +----------------+
                                                         | id (PK)        |
                                                         | transaction_id |
                                                         | subtotal       |
                                                         | discount       |
                                                         | total          |
                                                         | payment_amount |
                                                         | change_amount  |
                                                         | customer_id(FK)|
                                                         | timestamp      |
                                                         +----------------+
                                                                  |
                                                                  |
                         +----------------+                       |
                         |   customers    |<----------------------+
                         +----------------+
                         | id (PK)        |
                         | name           |
                         | phone          |
                         | email          |
                         | total_trans... |
                         | total_spent    |
                         | created_at     |
                         | updated_at     |
                         +----------------+

                         +----------------+
                         |   settings     |
                         +----------------+
                         | id (PK)        |
                         | store_name     |
                         | store_address  |
                         | store_logo     |
                         | theme_mode     |
                         | printer_type   |
                         | google_acc_id  |
                         | last_sync      |
                         +----------------+
```

## 3. Desain Tabel

### 3.1 Tabel categories
Menyimpan informasi kategori barang

```sql
CREATE TABLE categories (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Index
CREATE INDEX idx_categories_name ON categories(name);
```

**Kolom-kolom:**
- `id`: Identifier unik untuk kategori (UUID)
- `name`: Nama kategori (unik)
- `created_at`: Tanggal dan waktu kategori dibuat

### 3.2 Tabel products
Menyimpan informasi barang yang dijual

```sql
CREATE TABLE products (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  category_id TEXT,
  category_name TEXT,
  price REAL NOT NULL CHECK(price >= 0),
  stock INTEGER NOT NULL CHECK(stock >= 0),
  discount REAL DEFAULT 0 CHECK(discount >= 0 AND discount <= 100),
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL
);

-- Index
CREATE INDEX idx_products_name ON products(name);
CREATE INDEX idx_products_category ON products(category_id);
CREATE INDEX idx_products_price ON products(price);
```

**Kolom-kolom:**
- `id`: Identifier unik untuk produk (UUID)
- `name`: Nama produk
- `category_id`: Referensi ke tabel categories
- `category_name`: Nama kategori (denormalized untuk performa)
- `price`: Harga jual produk
- `stock`: Jumlah stok tersedia
- `discount`: Diskon dalam persen (0-100)
- `created_at`: Tanggal dan waktu produk dibuat
- `updated_at`: Tanggal dan waktu produk terakhir diubah

### 3.3 Tabel customers
Menyimpan informasi pelanggan

```sql
CREATE TABLE customers (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  phone TEXT,
  email TEXT,
  total_transactions INTEGER DEFAULT 0,
  total_spent REAL DEFAULT 0,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Index
CREATE INDEX idx_customers_name ON customers(name);
CREATE INDEX idx_customers_phone ON customers(phone);
CREATE INDEX idx_customers_email ON customers(email);
```

**Kolom-kolom:**
- `id`: Identifier unik untuk pelanggan (UUID)
- `name`: Nama pelanggan
- `phone`: Nomor telepon pelanggan
- `email`: Alamat email pelanggan
- `total_transactions`: Jumlah transaksi yang dilakukan pelanggan
- `total_spent`: Total uang yang telah dibelanjakan pelanggan
- `created_at`: Tanggal dan waktu pelanggan dibuat
- `updated_at`: Tanggal dan waktu pelanggan terakhir diubah

### 3.4 Tabel transactions
Menyimpan informasi transaksi

```sql
CREATE TABLE transactions (
  id TEXT PRIMARY KEY,
  transaction_id TEXT UNIQUE NOT NULL,
  subtotal REAL NOT NULL,
  discount REAL DEFAULT 0,
  total REAL NOT NULL,
  payment_amount REAL NOT NULL,
  change_amount REAL NOT NULL,
  customer_id TEXT,
  timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE SET NULL
);

-- Index
CREATE INDEX idx_transactions_timestamp ON transactions(timestamp);
CREATE INDEX idx_transactions_customer ON transactions(customer_id);
CREATE INDEX idx_transactions_transaction_id ON transactions(transaction_id);
```

**Kolom-kolom:**
- `id`: Identifier unik untuk transaksi (UUID)
- `transaction_id`: ID unik untuk struk/nota (format: TXNYYYYMMDDNNNN)
- `subtotal`: Total harga sebelum diskon
- `discount`: Total diskon pada transaksi
- `total`: Total harga setelah diskon
- `payment_amount`: Jumlah uang yang dibayar
- `change_amount`: Jumlah kembalian
- `customer_id`: Referensi ke tabel customers
- `timestamp`: Tanggal dan waktu transaksi

### 3.5 Tabel transaction_items
Menyimpan detail item dalam transaksi

```sql
CREATE TABLE transaction_items (
  id TEXT PRIMARY KEY,
  transaction_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  product_name TEXT NOT NULL,
  quantity INTEGER NOT NULL CHECK(quantity > 0),
  price REAL NOT NULL,
  discount REAL DEFAULT 0,
  FOREIGN KEY (transaction_id) REFERENCES transactions(transaction_id) ON DELETE CASCADE
);

-- Index
CREATE INDEX idx_transaction_items_transaction ON transaction_items(transaction_id);
CREATE INDEX idx_transaction_items_product ON transaction_items(product_id);
```

**Kolom-kolom:**
- `id`: Identifier unik untuk item transaksi (UUID)
- `transaction_id`: Referensi ke tabel transactions
- `product_id`: Referensi ke tabel products
- `product_name`: Nama produk (denormalized untuk histori)
- `quantity`: Jumlah barang yang dibeli
- `price`: Harga per unit pada saat transaksi
- `discount`: Diskon per item dalam persen

### 3.6 Tabel settings
Menyimpan pengaturan aplikasi

```sql
CREATE TABLE settings (
  id TEXT PRIMARY KEY DEFAULT 'default',
  store_name TEXT,
  store_address TEXT,
  store_logo TEXT, -- Base64 encoded image
  theme_mode TEXT DEFAULT 'light' CHECK(theme_mode IN ('light', 'dark')),
  printer_type TEXT DEFAULT '58mm' CHECK(printer_type IN ('58mm', '80mm')),
  google_account_id TEXT,
  last_sync DATETIME
);

-- Constraint to ensure only one settings row
CREATE TRIGGER ensure_single_settings_row 
  BEFORE INSERT ON settings
  WHEN (SELECT COUNT(*) FROM settings) >= 1
BEGIN
  SELECT RAISE(FAIL, 'Only one settings row allowed');
END;
```

**Kolom-kolom:**
- `id`: Identifier tetap ('default') untuk memastikan hanya ada satu baris
- `store_name`: Nama toko
- `store_address`: Alamat toko
- `store_logo`: Logo toko dalam format base64
- `theme_mode`: Preferensi tema ('light' atau 'dark')
- `printer_type`: Tipe printer ('58mm' atau '80mm')
- `google_account_id`: ID akun Google untuk sinkronisasi
- `last_sync`: Tanggal dan waktu terakhir sinkronisasi

## 4. Trigger dan Constraints

### 4.1 Trigger untuk Update Timestamp
```sql
-- Trigger untuk memperbarui updated_at di tabel products
CREATE TRIGGER update_products_updated_at 
  AFTER UPDATE ON products
BEGIN
  UPDATE products SET updated_at = CURRENT_TIMESTAMP WHERE id = NEW.id;
END;

-- Trigger untuk memperbarui updated_at di tabel customers
CREATE TRIGGER update_customers_updated_at 
  AFTER UPDATE ON customers
BEGIN
  UPDATE customers SET updated_at = CURRENT_TIMESTAMP WHERE id = NEW.id;
END;
```

### 4.2 Trigger untuk Update Customer Statistics
```sql
-- Trigger untuk memperbarui statistik pelanggan setelah transaksi
CREATE TRIGGER update_customer_stats_after_transaction
  AFTER INSERT ON transactions
  WHEN NEW.customer_id IS NOT NULL
BEGIN
  UPDATE customers 
  SET 
    total_transactions = total_transactions + 1,
    total_spent = total_spent + NEW.total,
    updated_at = CURRENT_TIMESTAMP
  WHERE id = NEW.customer_id;
END;
```

### 4.3 Trigger untuk Update Stok
```sql
-- Trigger untuk mengurangi stok setelah transaksi
CREATE TRIGGER update_stock_after_transaction
  AFTER INSERT ON transaction_items
BEGIN
  UPDATE products 
  SET stock = stock - NEW.quantity
  WHERE id = NEW.product_id;
END;
```

## 5. View untuk Reporting

### 5.1 View untuk Laporan Penjualan Harian
```sql
CREATE VIEW daily_sales_report AS
SELECT 
  DATE(timestamp) as sale_date,
  COUNT(*) as transaction_count,
  SUM(total) as total_sales,
  SUM(discount) as total_discount,
  AVG(total) as average_transaction_value
FROM transactions
GROUP BY DATE(timestamp)
ORDER BY sale_date DESC;
```

### 5.2 View untuk Laporan Produk Terlaris
```sql
CREATE VIEW best_selling_products AS
SELECT 
  p.id,
  p.name,
  SUM(ti.quantity) as total_sold,
  SUM(ti.quantity * ti.price) as total_revenue
FROM products p
JOIN transaction_items ti ON p.id = ti.product_id
GROUP BY p.id, p.name
ORDER BY total_sold DESC;
```

### 5.3 View untuk Laporan Pelanggan Terbaik
```sql
CREATE VIEW top_customers AS
SELECT 
  c.id,
  c.name,
  c.total_transactions,
  c.total_spent,
  c.total_spent / c.total_transactions as average_spent
FROM customers c
WHERE c.total_transactions > 0
ORDER BY c.total_spent DESC;
```

## 6. Index untuk Performa

### 6.1 Index Utama
```sql
-- Index untuk pencarian produk
CREATE INDEX idx_products_search ON products(name, category_id, price);

-- Index untuk filter transaksi
CREATE INDEX idx_transactions_filter ON transactions(timestamp, customer_id, total);

-- Index untuk item transaksi
CREATE INDEX idx_transaction_items_lookup ON transaction_items(transaction_id, product_id);

-- Index untuk pencarian pelanggan
CREATE INDEX idx_customers_search ON customers(name, phone, email);
```

## 7. Migrasi Database

### 7.1 Migrasi dari v1 ke v2
```sql
-- Migration script untuk menambahkan kolom discount di tabel products
ALTER TABLE products ADD COLUMN discount REAL DEFAULT 0 CHECK(discount >= 0 AND discount <= 100);

-- Migration script untuk menambahkan kolom discount di tabel transaction_items
ALTER TABLE transaction_items ADD COLUMN discount REAL DEFAULT 0;
```

### 7.2 Migrasi dari v2 ke v3
```sql
-- Migration script untuk menambahkan constraint theme_mode
CREATE TABLE settings_new (
  id TEXT PRIMARY KEY DEFAULT 'default',
  store_name TEXT,
  store_address TEXT,
  store_logo TEXT,
  theme_mode TEXT DEFAULT 'light' CHECK(theme_mode IN ('light', 'dark')),
  printer_type TEXT DEFAULT '58mm' CHECK(printer_type IN ('58mm', '80mm')),
  google_account_id TEXT,
  last_sync DATETIME
);

INSERT INTO settings_new SELECT * FROM settings;
DROP TABLE settings;
ALTER TABLE settings_new RENAME TO settings;
```

## 8. Backup dan Recovery

### 8.1 Export Data
```sql
-- Export seluruh data ke format JSON
.output backup.json
.dump categories products customers transactions transaction_items settings
```

### 8.2 Import Data
```sql
-- Import data dari file
.read backup.sql
```

## 9. Optimasi Performa

### 9.1 Query Optimization
```sql
-- Query untuk mendapatkan transaksi terbaru dengan pelanggan
SELECT 
  t.transaction_id,
  t.total,
  t.timestamp,
  c.name as customer_name
FROM transactions t
LEFT JOIN customers c ON t.customer_id = c.id
ORDER BY t.timestamp DESC
LIMIT 20;

-- Query untuk mendapatkan detail transaksi
SELECT 
  ti.product_name,
  ti.quantity,
  ti.price,
  ti.discount,
  (ti.quantity * ti.price * (1 - ti.discount/100)) as line_total
FROM transaction_items ti
WHERE ti.transaction_id = 'trx_12345'
ORDER BY ti.id;
```

### 9.2 Pagination
```sql
-- Query dengan pagination untuk daftar produk
SELECT * FROM products
ORDER BY name
LIMIT 20 OFFSET 40; -- Page 3 dengan limit 20
```

## 10. Data Integrity

### 10.1 Constraint untuk Validasi Data
```sql
-- Constraint untuk memastikan harga tidak negatif
ALTER TABLE products ADD CONSTRAINT chk_price_positive CHECK(price >= 0);

-- Constraint untuk memastikan stok tidak negatif
ALTER TABLE products ADD CONSTRAINT chk_stock_non_negative CHECK(stock >= 0);

-- Constraint untuk memastikan diskon dalam range yang valid
ALTER TABLE products ADD CONSTRAINT chk_discount_range CHECK(discount >= 0 AND discount <= 100);
```

### 10.2 Foreign Key Constraints
```sql
-- Memastikan integritas referensi
PRAGMA foreign_keys = ON;

-- Constraint foreign key sudah didefinisikan di CREATE TABLE
```

## 11. Scalability Considerations

### 11.1 Partitioning (Jika Diperlukan)
Untuk aplikasi dengan data sangat besar, dapat dipertimbangkan partitioning berdasarkan tanggal:

```sql
-- Contoh partitioning berdasarkan bulan untuk tabel transactions
CREATE TABLE transactions_2023_01 (
  -- sama dengan struktur transactions
);

CREATE TABLE transactions_2023_02 (
  -- sama dengan struktur transactions
);
```

### 11.2 Archiving Data Lama
```sql
-- Memindahkan data lama ke tabel archive
CREATE TABLE transactions_archive AS 
SELECT * FROM transactions WHERE timestamp < DATE('now', '-1 year');

-- Menghapus data yang sudah diarsipkan
DELETE FROM transactions WHERE timestamp < DATE('now', '-1 year');
```

## 12. Security Considerations

### 12.1 Enkripsi Data
- Database file dapat dienkripsi menggunakan SQLCipher
- Data sensitif seperti pengaturan akun dienkripsi sebelum disimpan

### 12.2 SQL Injection Prevention
- Menggunakan prepared statements untuk semua query
- Validasi dan sanitasi input pengguna

### 12.3 Access Control
- Aplikasi memiliki akses eksklusif ke database
- Tidak ada akses langsung dari luar aplikasi