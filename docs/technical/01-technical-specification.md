# Spesifikasi Teknis - Aplikasi Kasir/Point of Sales

## 1. Spesifikasi Umum

### 1.1 Tujuan Dokumen
Dokumen ini menjelaskan spesifikasi teknis detail untuk pengembangan aplikasi kasir/point of sales yang akan dikembangkan menggunakan React Native untuk platform Android dan iOS.

### 1.2 Ruang Lingkup
Dokumen ini mencakup:
- Arsitektur teknis aplikasi
- Spesifikasi API dan integrasi
- Struktur database
- Komponen dan layar utama
- Alur kerja sistem

## 2. Arsitektur Teknis

### 2.1 Stack Teknologi
- **Framework**: React Native 0.72+
- **Bahasa**: TypeScript
- **State Management**: Redux Toolkit
- **Navigasi**: React Navigation v6
- **Database**: SQLite (dengan Room pada Android / CoreData pada iOS)
- **Networking**: Axios
- **Bluetooth**: react-native-bluetooth-serial
- **Storage**: @react-native-async-storage/async-storage
- **Autentikasi**: @react-native-google-signin/google-signin

### 2.2 Struktur Folder
```
src/
├── assets/                  # Gambar, font, dan aset statis
├── components/              # Komponen UI reusable
│   ├── common/              # Komponen umum (button, input, etc)
│   ├── layout/              # Komponen layout (header, footer, etc)
│   └── specific/            # Komponen spesifik fitur
├── constants/               # Konstanta aplikasi
├── hooks/                   # Custom hooks
├── navigation/              # Konfigurasi navigasi
├── screens/                 # Layar aplikasi
├── services/                # Service API dan integrasi
├── store/                   # Redux store dan reducers
├── utils/                   # Fungsi utilitas
├── validators/              # Fungsi validasi
└── types/                   # Type definitions
```

## 3. Komponen Inti

### 3.1 State Management
Menggunakan Redux Toolkit dengan struktur berikut:

```typescript
// store/index.ts
import { configureStore } from '@reduxjs/toolkit';
import productsReducer from './slices/productsSlice';
import transactionsReducer from './slices/transactionsSlice';
import customersReducer from './slices/customersSlice';
import settingsReducer from './slices/settingsSlice';

export const store = configureStore({
  reducer: {
    products: productsReducer,
    transactions: transactionsReducer,
    customers: customersReducer,
    settings: settingsReducer,
  },
});

export type RootState = ReturnType<typeof store.getState>;
export type AppDispatch = typeof store.dispatch;
```

### 3.2 Navigasi
Menggunakan React Navigation dengan struktur tab dan stack:

```typescript
// navigation/AppNavigator.tsx
const AppNavigator = () => {
  return (
    <NavigationContainer>
      <Tab.Navigator>
        <Tab.Screen name="Dashboard" component={DashboardScreen} />
        <Tab.Screen name="Kasir" component={CashierScreen} />
        <Tab.Screen name="Barang" component={ProductsScreen} />
        <Tab.Screen name="Laporan" component={ReportsScreen} />
        <Tab.Screen name="Pengaturan" component={SettingsScreen} />
      </Tab.Navigator>
    </NavigationContainer>
  );
};
```

## 4. Model Data

### 4.1 Product (Barang)
```typescript
interface Product {
  id: string;
  name: string;
  categoryId: string;
  categoryName: string;
  price: number;
  stock: number;
  discount: number; // dalam persen
  createdAt: Date;
  updatedAt: Date;
}

interface Category {
  id: string;
  name: string;
  createdAt: Date;
}
```

### 4.2 Transaction (Transaksi)
```typescript
interface Transaction {
  id: string;
  transactionId: string; // ID unik untuk struk
  items: TransactionItem[];
  subtotal: number;
  discount: number;
  total: number;
  paymentAmount: number;
  changeAmount: number;
  customerId?: string;
  timestamp: Date;
}

interface TransactionItem {
  productId: string;
  productName: string;
  quantity: number;
  price: number;
  discount: number;
}
```

### 4.3 Customer (Pelanggan)
```typescript
interface Customer {
  id: string;
  name: string;
  phone?: string;
  email?: string;
  totalTransactions: number;
  totalSpent: number;
  createdAt: Date;
  updatedAt: Date;
}
```

### 4.4 Settings (Pengaturan)
```typescript
interface Settings {
  storeName: string;
  storeAddress: string;
  storeLogo?: string; // base64
  themeMode: 'light' | 'dark';
  printerType: '58mm' | '80mm';
  googleAccountId?: string;
  lastSync: Date;
}
```

## 5. Database Schema

### 5.1 Tabel Products
```sql
CREATE TABLE products (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  category_id TEXT,
  category_name TEXT,
  price REAL NOT NULL,
  stock INTEGER NOT NULL,
  discount REAL DEFAULT 0,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);
```

### 5.2 Tabel Categories
```sql
CREATE TABLE categories (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);
```

### 5.3 Tabel Transactions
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
  timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
);
```

### 5.4 Tabel TransactionItems
```sql
CREATE TABLE transaction_items (
  id TEXT PRIMARY KEY,
  transaction_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  product_name TEXT NOT NULL,
  quantity INTEGER NOT NULL,
  price REAL NOT NULL,
  discount REAL DEFAULT 0,
  FOREIGN KEY (transaction_id) REFERENCES transactions(transaction_id)
);
```

### 5.5 Tabel Customers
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
```

### 5.6 Tabel Settings
```sql
CREATE TABLE settings (
  id TEXT PRIMARY KEY,
  store_name TEXT,
  store_address TEXT,
  store_logo TEXT,
  theme_mode TEXT DEFAULT 'light',
  printer_type TEXT DEFAULT '58mm',
  google_account_id TEXT,
  last_sync DATETIME
);
```

## 6. API dan Integrasi

### 6.1 Google Sign-In
```typescript
// services/googleAuth.ts
import { GoogleSignin } from '@react-native-google-signin/google-signin';

GoogleSignin.configure({
  scopes: ['https://www.googleapis.com/auth/drive.file'],
  webClientId: 'YOUR_WEB_CLIENT_ID',
});

export const signIn = async () => {
  try {
    await GoogleSignin.hasPlayServices();
    const userInfo = await GoogleSignin.signIn();
    return userInfo;
  } catch (error) {
    console.error(error);
    throw error;
  }
};
```

### 6.2 Google Drive Sync
```typescript
// services/driveSync.ts
import { google } from '@googleapis/drive';

export const syncToDrive = async (data: any, accessToken: string) => {
  const drive = google.drive({
    version: 'v3',
    auth: accessToken,
  });

  // Upload data sebagai file JSON
  const response = await drive.files.create({
    requestBody: {
      name: `kasir_backup_${new Date().toISOString()}.json`,
      mimeType: 'application/json',
    },
    media: {
      mimeType: 'application/json',
      body: JSON.stringify(data),
    },
  });

  return response.data;
};
```

### 6.3 Bluetooth Printer
```typescript
// services/bluetoothPrinter.ts
import BluetoothSerial from 'react-native-bluetooth-serial';

export const printReceipt = async (receiptData: string, printerId: string) => {
  try {
    await BluetoothSerial.connect(printerId);
    await BluetoothSerial.write(receiptData);
    await BluetoothSerial.disconnect();
    return true;
  } catch (error) {
    console.error('Print error:', error);
    throw error;
  }
};
```

## 7. Layar Utama dan Fungsionalitas

### 7.1 Layar Kasir (CashierScreen)
Fungsi utama:
- Pencarian barang
- Penambahan barang ke keranjang
- Perhitungan total otomatis
- Diskon per item
- Pembayaran dan kalkulasi kembalian

```typescript
// screens/CashierScreen.tsx
const CashierScreen = () => {
  const [cart, setCart] = useState<CartItem[]>([]);
  const [searchQuery, setSearchQuery] = useState('');
  
  const addToCart = (product: Product, quantity: number = 1) => {
    // Logika penambahan ke keranjang
  };
  
  const calculateTotal = () => {
    // Logika perhitungan total
  };
  
  const processPayment = (paymentAmount: number) => {
    // Logika pemrosesan pembayaran
  };
  
  return (
    // JSX untuk layar kasir
  );
};
```

### 7.2 Layar Manajemen Barang (ProductsScreen)
Fungsi utama:
- Menampilkan daftar barang
- Menambah, mengedit, menghapus barang
- Mengelola kategori
- Mengatur stok

### 7.3 Layar Laporan (ReportsScreen)
Fungsi utama:
- Menampilkan riwayat transaksi
- Filter berdasarkan tanggal
- Menampilkan laporan keuangan
- Menampilkan statistik penjualan

### 7.4 Layar Pengaturan (SettingsScreen)
Fungsi utama:
- Mengatur informasi toko
- Mengatur preferensi tema
- Mengatur tipe printer
- Mengelola akun Google
- Melakukan sinkronisasi data

## 8. Fitur Offline-first

### 8.1 Strategi Offline
- Semua data disimpan secara lokal menggunakan SQLite
- Sinkronisasi hanya dilakukan saat ada koneksi internet
- Conflict resolution menggunakan timestamp

### 8.2 Deteksi Koneksi
```typescript
// utils/network.ts
import NetInfo from '@react-native-netinfo';

export const isOnline = async (): Promise<boolean> => {
  const state = await NetInfo.fetch();
  return state.isConnected ?? false;
};

export const subscribeToConnectionChanges = (callback: (isConnected: boolean) => void) => {
  return NetInfo.addEventListener(state => {
    callback(state.isConnected ?? false);
  });
};
```

## 9. Keamanan

### 9.1 Penyimpanan Data Sensitif
- Menggunakan Android Keystore / iOS Keychain untuk token
- Enkripsi data sebelum disimpan di local storage

### 9.2 Validasi Input
- Validasi di sisi client menggunakan Yup atau Zod
- Sanitasi input sebelum disimpan ke database

```typescript
// validators/productValidator.ts
import * as Yup from 'yup';

export const productSchema = Yup.object().shape({
  name: Yup.string().required('Nama barang wajib diisi'),
  price: Yup.number().required('Harga wajib diisi').min(0),
  stock: Yup.number().required('Stok wajib diisi').min(0),
  discount: Yup.number().min(0).max(100),
});
```

## 10. Testing Strategy

### 10.1 Unit Testing
- Jest untuk testing fungsi utilitas dan logika bisnis
- React Native Testing Library untuk testing komponen

### 10.2 Integration Testing
- Detox untuk end-to-end testing
- Testing alur transaksi lengkap

### 10.3 Testing Offline Functionality
- Mocking koneksi internet
- Testing sinkronisasi data

## 11. Performance Optimization

### 11.1 Optimasi Database
- Indexing pada kolom yang sering diquery
- Pagination untuk data yang besar
- Query batching

### 11.2 Optimasi UI
- Virtualized lists untuk daftar panjang
- Memoization untuk komponen yang kompleks
- Image caching

### 11.3 Optimasi Network
- Request batching untuk sinkronisasi
- Compression data sebelum upload
- Caching response API

## 12. Error Handling

### 12.1 Global Error Boundary
```typescript
// components/ErrorBoundary.tsx
class ErrorBoundary extends React.Component<Props, State> {
  constructor(props: Props) {
    super(props);
    this.state = { hasError: false };
  }

  static getDerivedStateFromError(error: Error) {
    return { hasError: true };
  }

  componentDidCatch(error: Error, errorInfo: ErrorInfo) {
    // Log error ke monitoring service
    console.error('Error caught by boundary:', error, errorInfo);
  }

  render() {
    if (this.state.hasError) {
      return <ErrorScreen />;
    }

    return this.props.children;
  }
}
```

### 12.2 Error Logging
- Integrasi dengan Sentry atau Crashlytics
- Logging error ke file lokal
- User feedback mechanism