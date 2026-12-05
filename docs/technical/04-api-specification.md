# Spesifikasi API - Aplikasi Kasir/Point of Sales

## 1. Gambaran Umum

### 1.1 Tujuan Dokumen
Dokumen ini menjelaskan spesifikasi API untuk aplikasi kasir/point of sales, mencakup endpoint, struktur data, dan protokol komunikasi yang digunakan dalam aplikasi.

### 1.2 Arsitektur API
Aplikasi menggunakan pendekatan hybrid:
- **Local API**: Interface untuk database lokal (SQLite)
- **Cloud API**: Google Drive API untuk sinkronisasi data
- **Bluetooth API**: Komunikasi dengan thermal printer

## 2. Local API Specification

### 2.1 Products API

#### GET /api/local/products
Mendapatkan daftar semua produk

**Request:**
```
GET /api/local/products
Query Parameters:
- page: number (optional, default: 1)
- limit: number (optional, default: 20)
- search: string (optional)
- category: string (optional)
```

**Response:**
```json
{
  "status": "success",
  "data": {
    "products": [
      {
        "id": "prod_12345",
        "name": "Indomie Goreng",
        "categoryId": "cat_67890",
        "categoryName": "Makanan",
        "price": 3000,
        "stock": 50,
        "discount": 0,
        "createdAt": "2023-01-15T10:30:00Z",
        "updatedAt": "2023-01-15T10:30:00Z"
      }
    ],
    "pagination": {
      "page": 1,
      "limit": 20,
      "total": 150,
      "totalPages": 8
    }
  }
}
```

#### POST /api/local/products
Menambahkan produk baru

**Request:**
```
POST /api/local/products
Content-Type: application/json

{
  "name": "Indomie Goreng",
  "categoryId": "cat_67890",
  "categoryName": "Makanan",
  "price": 3000,
  "stock": 50,
  "discount": 0
}
```

**Response:**
```json
{
  "status": "success",
  "data": {
    "id": "prod_12345",
    "name": "Indomie Goreng",
    "categoryId": "cat_67890",
    "categoryName": "Makanan",
    "price": 3000,
    "stock": 50,
    "discount": 0,
    "createdAt": "2023-01-15T10:30:00Z",
    "updatedAt": "2023-01-15T10:30:00Z"
  }
}
```

#### PUT /api/local/products/{id}
Memperbarui produk

**Request:**
```
PUT /api/local/products/prod_12345
Content-Type: application/json

{
  "name": "Indomie Goreng Special",
  "price": 3500,
  "stock": 45
}
```

**Response:**
```json
{
  "status": "success",
  "data": {
    "id": "prod_12345",
    "name": "Indomie Goreng Special",
    "categoryId": "cat_67890",
    "categoryName": "Makanan",
    "price": 3500,
    "stock": 45,
    "discount": 0,
    "createdAt": "2023-01-15T10:30:00Z",
    "updatedAt": "2023-01-15T11:45:00Z"
  }
}
```

#### DELETE /api/local/products/{id}
Menghapus produk

**Request:**
```
DELETE /api/local/products/prod_12345
```

**Response:**
```json
{
  "status": "success",
  "message": "Product deleted successfully"
}
```

### 2.2 Categories API

#### GET /api/local/categories
Mendapatkan daftar kategori

**Request:**
```
GET /api/local/categories
```

**Response:**
```json
{
  "status": "success",
  "data": [
    {
      "id": "cat_67890",
      "name": "Makanan",
      "createdAt": "2023-01-10T09:15:00Z"
    },
    {
      "id": "cat_54321",
      "name": "Minuman",
      "createdAt": "2023-01-10T09:15:00Z"
    }
  ]
}
```

#### POST /api/local/categories
Menambahkan kategori baru

**Request:**
```
POST /api/local/categories
Content-Type: application/json

{
  "name": "ATK"
}
```

**Response:**
```json
{
  "status": "success",
  "data": {
    "id": "cat_09876",
    "name": "ATK",
    "createdAt": "2023-01-15T12:00:00Z"
  }
}
```

### 2.3 Transactions API

#### GET /api/local/transactions
Mendapatkan daftar transaksi

**Request:**
```
GET /api/local/transactions
Query Parameters:
- startDate: string (ISO 8601, optional)
- endDate: string (ISO 8601, optional)
- page: number (optional, default: 1)
- limit: number (optional, default: 20)
```

**Response:**
```json
{
  "status": "success",
  "data": {
    "transactions": [
      {
        "id": "trx_00001",
        "transactionId": "TXN202301150001",
        "items": [
          {
            "productId": "prod_12345",
            "productName": "Indomie Goreng",
            "quantity": 2,
            "price": 3000,
            "discount": 0
          }
        ],
        "subtotal": 6000,
        "discount": 0,
        "total": 6000,
        "paymentAmount": 10000,
        "changeAmount": 4000,
        "customerId": null,
        "timestamp": "2023-01-15T10:45:00Z"
      }
    ],
    "pagination": {
      "page": 1,
      "limit": 20,
      "total": 150,
      "totalPages": 8
    }
  }
}
```

#### POST /api/local/transactions
Membuat transaksi baru

**Request:**
```
POST /api/local/transactions
Content-Type: application/json

{
  "items": [
    {
      "productId": "prod_12345",
      "quantity": 2,
      "price": 3000,
      "discount": 0
    }
  ],
  "subtotal": 6000,
  "discount": 0,
  "total": 6000,
  "paymentAmount": 10000,
  "changeAmount": 4000,
  "customerId": null
}
```

**Response:**
```json
{
  "status": "success",
  "data": {
    "id": "trx_00001",
    "transactionId": "TXN202301150001",
    "items": [
      {
        "productId": "prod_12345",
        "productName": "Indomie Goreng",
        "quantity": 2,
        "price": 3000,
        "discount": 0
      }
    ],
    "subtotal": 6000,
    "discount": 0,
    "total": 6000,
    "paymentAmount": 10000,
    "changeAmount": 4000,
    "customerId": null,
    "timestamp": "2023-01-15T10:45:00Z"
  }
}
```

### 2.4 Customers API

#### GET /api/local/customers
Mendapatkan daftar pelanggan

**Request:**
```
GET /api/local/customers
Query Parameters:
- page: number (optional, default: 1)
- limit: number (optional, default: 20)
- search: string (optional)
```

**Response:**
```json
{
  "status": "success",
  "data": {
    "customers": [
      {
        "id": "cust_11111",
        "name": "Budi Santoso",
        "phone": "08123456789",
        "email": "budi@example.com",
        "totalTransactions": 5,
        "totalSpent": 150000,
        "createdAt": "2023-01-01T08:00:00Z",
        "updatedAt": "2023-01-15T10:00:00Z"
      }
    ],
    "pagination": {
      "page": 1,
      "limit": 20,
      "total": 45,
      "totalPages": 3
    }
  }
}
```

#### POST /api/local/customers
Menambahkan pelanggan baru

**Request:**
```
POST /api/local/customers
Content-Type: application/json

{
  "name": "Budi Santoso",
  "phone": "08123456789",
  "email": "budi@example.com"
}
```

**Response:**
```json
{
  "status": "success",
  "data": {
    "id": "cust_11111",
    "name": "Budi Santoso",
    "phone": "08123456789",
    "email": "budi@example.com",
    "totalTransactions": 0,
    "totalSpent": 0,
    "createdAt": "2023-01-15T12:30:00Z",
    "updatedAt": "2023-01-15T12:30:00Z"
  }
}
```

### 2.5 Settings API

#### GET /api/local/settings
Mendapatkan pengaturan

**Request:**
```
GET /api/local/settings
```

**Response:**
```json
{
  "status": "success",
  "data": {
    "id": "settings_001",
    "storeName": "Toko Budi",
    "storeAddress": "Jl. Merdeka No. 123",
    "storeLogo": "data:image/png;base64,iVBORw0KG...",
    "themeMode": "light",
    "printerType": "58mm",
    "googleAccountId": "123456789",
    "lastSync": "2023-01-15T10:00:00Z"
  }
}
```

#### PUT /api/local/settings
Memperbarui pengaturan

**Request:**
```
PUT /api/local/settings
Content-Type: application/json

{
  "storeName": "Toko Budi Jaya",
  "themeMode": "dark"
}
```

**Response:**
```json
{
  "status": "success",
  "data": {
    "id": "settings_001",
    "storeName": "Toko Budi Jaya",
    "storeAddress": "Jl. Merdeka No. 123",
    "storeLogo": "data:image/png;base64,iVBORw0KG...",
    "themeMode": "dark",
    "printerType": "58mm",
    "googleAccountId": "123456789",
    "lastSync": "2023-01-15T10:00:00Z"
  }
}
```

## 3. Cloud API Specification (Google Drive)

### 3.1 Authentication
Menggunakan OAuth 2.0 dengan Google Sign-In

**Scopes Required:**
- `https://www.googleapis.com/auth/drive.file`

### 3.2 Sync Data API

#### POST /api/cloud/sync/backup
Membuat backup data ke Google Drive

**Request:**
```
POST /api/cloud/sync/backup
Headers:
- Authorization: Bearer {access_token}
Content-Type: application/json

{
  "data": {
    "products": [...],
    "categories": [...],
    "transactions": [...],
    "customers": [...],
    "settings": {...}
  }
}
```

**Response:**
```json
{
  "status": "success",
  "data": {
    "fileId": "1a2b3c4d5e6f7g8h9i0j",
    "fileName": "kasir_backup_20230115.json",
    "createdAt": "2023-01-15T13:00:00Z"
  }
}
```

#### GET /api/cloud/sync/restore
Mengambil data backup dari Google Drive

**Request:**
```
GET /api/cloud/sync/restore
Headers:
- Authorization: Bearer {access_token}
Query Parameters:
- fileId: string (optional, jika tidak diisi akan menggunakan file terbaru)
```

**Response:**
```json
{
  "status": "success",
  "data": {
    "products": [...],
    "categories": [...],
    "transactions": [...],
    "customers": [...],
    "settings": {...}
  }
}
```

## 4. Bluetooth Printer API

### 4.1 Printer Connection API

#### GET /api/printer/devices
Mendapatkan daftar printer yang tersedia

**Request:**
```
GET /api/printer/devices
```

**Response:**
```json
{
  "status": "success",
  "data": [
    {
      "id": "00:11:22:33:44:55",
      "name": "Bluetooth Printer 58mm",
      "rssi": -55
    }
  ]
}
```

#### POST /api/printer/connect
Menghubungkan ke printer

**Request:**
```
POST /api/printer/connect
Content-Type: application/json

{
  "printerId": "00:11:22:33:44:55"
}
```

**Response:**
```json
{
  "status": "success",
  "message": "Connected to printer successfully"
}
```

### 4.2 Print API

#### POST /api/printer/print
Mencetak struk/nota

**Request:**
```
POST /api/printer/print
Content-Type: application/json

{
  "printerId": "00:11:22:33:44:55",
  "receiptData": {
    "storeName": "Toko Budi",
    "storeAddress": "Jl. Merdeka No. 123",
    "transactionId": "TXN202301150001",
    "items": [
      {
        "name": "Indomie Goreng",
        "quantity": 2,
        "price": 3000,
        "total": 6000
      }
    ],
    "subtotal": 6000,
    "total": 6000,
    "paymentAmount": 10000,
    "changeAmount": 4000,
    "timestamp": "2023-01-15T10:45:00Z"
  }
}
```

**Response:**
```json
{
  "status": "success",
  "message": "Receipt printed successfully"
}
```

## 5. Error Handling

### 5.1 Error Response Format
Semua error mengikuti format yang konsisten:

```json
{
  "status": "error",
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Validation failed",
    "details": [
      {
        "field": "name",
        "message": "Name is required"
      }
    ]
  }
}
```

### 5.2 Common Error Codes
| Code | HTTP Status | Description |
|------|-------------|-------------|
| VALIDATION_ERROR | 400 | Input validation failed |
| NOT_FOUND | 404 | Resource not found |
| UNAUTHORIZED | 401 | Authentication required |
| FORBIDDEN | 403 | Access denied |
| CONFLICT | 409 | Resource conflict |
| INTERNAL_ERROR | 500 | Internal server error |
| SERVICE_UNAVAILABLE | 503 | Service temporarily unavailable |

## 6. Rate Limiting

### 6.1 Local API
Tidak ada rate limiting untuk API lokal karena berjalan di perangkat pengguna.

### 6.2 Cloud API
Mengikuti rate limiting Google Drive API:
- 1000 requests per 100 seconds per user
- 10,000 requests per 100 seconds per project

## 7. Data Synchronization

### 7.1 Sync Strategy
Menggunakan pendekatan last-write-wins dengan timestamp:

```json
{
  "lastModified": "2023-01-15T14:30:00Z",
  "deviceId": "android_xxxxxxxxxxxxxxxx",
  "data": {
    // Data yang disinkronkan
  }
}
```

### 7.2 Conflict Resolution
1. Bandingkan timestamp `lastModified`
2. Data dengan timestamp terbaru menang
3. Jika sama, gunakan data dari device dengan ID lebih tinggi secara leksikografis

## 8. Security Considerations

### 8.1 Data Encryption
- Data di Google Drive dienkripsi sebelum upload
- Token autentikasi disimpan dengan aman menggunakan Android Keystore/iOS Keychain

### 8.2 Input Validation
- Semua input divalidasi di sisi client
- Sanitasi input untuk mencegah injection attacks

### 8.3 Secure Communication
- Semua komunikasi dengan cloud menggunakan HTTPS
- Bluetooth communication menggunakan pairing yang aman

## 9. API Versioning

### 9.1 Versioning Strategy
Menggunakan URL versioning:
```
/api/v1/local/products
/api/v1/cloud/sync/backup
```

### 9.2 Backward Compatibility
- Menjaga backward compatibility dalam minor releases
- Breaking changes hanya di major releases
- Deprecation notice diberikan 3 bulan sebelum penghapusan

## 10. Monitoring and Logging

### 10.1 API Logging
Setiap API call di-log dengan informasi:
- Timestamp
- Method dan endpoint
- Request ID
- User/device identifier (anonymized)
- Response time
- Status code

### 10.2 Performance Metrics
- Response time per endpoint
- Error rate per endpoint
- Usage patterns
- Sync success/failure rates