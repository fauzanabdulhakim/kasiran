<div align="center">

<img src="assets/images/logo.png" alt="Kasiran POS Logo" width="110" />

# Kasiran POS

**A fast, privacy-first, offline-first Point of Sale (POS) application built with Flutter for small and medium businesses.**

[![Flutter CI](https://github.com/fauzanabdulhakim/kasiran/actions/workflows/ci.yml/badge.svg)](https://github.com/fauzanabdulhakim/kasiran/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/fauzanabdulhakim/kasiran?color=2563eb)](https://github.com/fauzanabdulhakim/kasiran/releases)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-%3E%3D3.50.0-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-%5E3.14.0-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Platform](https://img.shields.io/badge/Platform-Android%207.0%E2%80%9316%20(API%2024%2B)-3DDC84?logo=android&logoColor=white)](https://developer.android.com)

[Google Play](https://play.google.com/store/apps/details?id=com.zantech.kasiran) · [Documentation](docs/README.md) · [Privacy Policy](PRIVACY_POLICY.md) · [Security](SECURITY.md) · [Report a Bug](https://github.com/fauzanabdulhakim/kasiran/issues)

</div>

---

## Overview

**Kasiran POS** is a production-grade, **100% offline-first** Point of Sale application engineered with Flutter using an **MVVM + Provider** architecture and local **SQLite** storage. Designed for retail shops, F&B outlets, and growing small businesses, it operates completely without cloud lock-in, ads, or third-party tracking—keeping every transaction and financial record securely on the merchant's own device.

> **Current Version:** `1.3.0+11`  
> **Primary Production Target:** Android (API 24+ / Android 7.0 – Android 16, **16 KB page size** ready)

---

## Key Features

- **Fast Cashier & Checkout Workflow**
  - Intuitive cart management with real-time subtotal, product discounts, member discounts (percentage or fixed amount), price adjustments, and instant change calculation.
  - Built-in **Barcode & QR Code scanner** powered by `mobile_scanner`.
  - Optional screen wakelock on the cashier screen to keep registers active during peak hours.
- **Product, Category & Inventory Management**
  - Full CRUD for products and categories with optional product photography via Android Photo Picker.
  - Automatic stock deduction on checkout and consistent low-stock alerts.
- **Customer & Member Management**
  - Track customer profiles, purchase history, and per-member discount rules.
- **Bluetooth Thermal Receipt Printing**
  - Supports **58mm** and **80mm** ESC/POS thermal printers via `print_bluetooth_thermal` and `esc_pos_utils_plus`.
  - Print receipts immediately after payment or reprint historical receipts anytime from Sales Reports.
- **Sales Analytics & Financial Bookkeeping**
  - Daily, weekly, monthly, and custom date-range summaries with interactive charts (`fl_chart`).
  - Cash-flow bookkeeping for income and expense categories.
  - Export financial reports to **PDF** and **CSV** directly to `Download/KasiranPOS` (Scoped Storage compliant on Android 10–16, with **CSV Formula Injection** protection).
- **Security & Privacy by Design**
  - **100% Offline-First:** All business data lives locally in SQLite—zero analytics SDKs, zero ads, zero external data harvesting.
  - **Financial Lock:** Protect financial dashboards with an encrypted 6-digit **PIN** (16-byte random salt, 12,000-iteration HMAC-SHA256, constant-time comparison, exponential lockout, backed by `FlutterSecureStorage`) and **Biometric authentication** (`local_auth`).
  - **Hardened Android Manifest:** `allowBackup="false"`, `usesCleartextTraffic="false"`, `dataExtractionRules` excluding cloud backup & device transfer, scoped `FileProvider`, and strict parameterized SQLite queries.
- **Adaptive & Responsive UI**
  - Tailored layouts for both phones and tablets (7"–12") with Light and Dark themes.

---

## Tech Stack

| Layer | Technology |
|---|---|
| **Framework & Language** | Flutter (`>= 3.50.0`), Dart (`^3.14.0`) |
| **Architecture & State** | MVVM + `provider` |
| **Local Database** | SQLite (`sqflite`) + `sqflite_common_ffi` for tests |
| **Security & Auth** | `flutter_secure_storage`, `crypto` (HMAC-SHA256), `local_auth` |
| **Hardware & Peripherals** | `print_bluetooth_thermal`, `esc_pos_utils_plus`, `mobile_scanner` |
| **Reporting & Export** | `fl_chart`, `pdf`, `printing`, `share_plus`, `open_filex` |
| **Quality Assurance** | `flutter_lints`, `flutter_test`, `mockito` (298 automated tests) |

---

## Project Structure

```text
lib/
├── core/
│   ├── constants/     # App constants, versioning, support links, and thresholds
│   ├── database/      # SQLite schema definition and versioned migrations
│   ├── models/        # Immutable domain models (Product, Category, Customer, Transaction, etc.)
│   ├── platform/      # Platform MethodChannel wrappers (Scoped Storage exports)
│   ├── providers/     # MVVM ViewModels / ChangeNotifier providers
│   ├── services/      # Business logic, encrypted PIN/biometric security, printer & update services
│   ├── theme/         # Material Light & Dark theme definitions
│   ├── utils/         # Currency/date formatters, permissions, dialogs, and snackbars
│   └── widgets/       # Reusable UI components (scanner, PIN dialog, update gate)
└── features/
    ├── cashier/       # POS register, cart, barcode scanner, payment & receipt success
    ├── dashboard/     # Executive KPI overview and sales widgets
    ├── financial/     # Cash-flow bookkeeping, category breakdowns & PDF/CSV export
    ├── home/          # Adaptive navigation shell & automatic financial tab lock
    ├── members/       # Customer & member management screens
    ├── onboarding/    # Splash screen and initial setup flow
    ├── products/      # Product catalog, grid/list views, and category management
    ├── reports/       # Transaction history, filters, and receipt reprinting
    └── settings/      # Store profile, thermal printer setup, PIN/biometrics, and help center
```

---

## Getting Started

### Prerequisites

- **Flutter SDK:** `>= 3.50.0` (`stable` channel)
- **Dart SDK:** `^3.14.0`
- **Android Toolchain:** Android SDK (API 24–36) & JDK 17

### Installation & Local Development

1. **Clone the repository:**
   ```bash
   git clone https://github.com/fauzanabdulhakim/kasiran.git
   cd kasiran
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Run static analysis and the test suite:**
   ```bash
   flutter analyze
   flutter test
   ```

4. **Run on an Android device or emulator:**
   ```bash
   flutter run
   ```

---

## Building for Android Release

Release signing credentials (`android/key.properties` and `*.jks` / `*.keystore` files) are strictly excluded from version control.

1. Copy the signing template:
   ```bash
   cp android/key.properties.example android/key.properties
   ```
2. Place your release keystore at `android/app/kasiran-release-key.jks` and update `android/key.properties` with your signing credentials.
3. Build the release artifact:
   ```bash
   # Android App Bundle (recommended for Google Play)
   flutter build appbundle --release

   # Release APK
   flutter build apk --release
   ```

> **Note for Forks & Custom Distributions:**  
> In `--release` builds, the update service (`lib/core/services/app_update_service.dart`) checks `AppConstants.playStorePackageId` (`com.zantech.kasiran`). If you fork or distribute your own build, update `applicationId` in `android/app/build.gradle.kts` as well as `playStorePackageId`, `supportEmail`, and `supportUrl` in `lib/core/constants/app_constants.dart`.

---

## Documentation & Governance

- **Architecture & Technical Docs:** [docs/README.md](docs/README.md) *(written in Indonesian)*
- **Privacy Policy:** [PRIVACY_POLICY.md](PRIVACY_POLICY.md)
- **Security Policy:** [SECURITY.md](SECURITY.md)
- **Contributing Guidelines:** [CONTRIBUTING.md](CONTRIBUTING.md)

---

## License & Trademark Notice

Kasiran POS is licensed under the **GNU General Public License v3.0 (GPL-3.0)**. See [LICENSE](LICENSE) for the full license text. Any modified or redistributed version must remain open-source under a GPL-3.0-compatible license.

**Trademark Notice:**  
The GPL-3.0 license covers the source code of this project and does **not** grant rights to use the **"Kasiran POS"** or **"Zantech"** trademarks, or the official application logo (`assets/images/logo.png`), for third-party app store distributions. If you publish a modified version, please use your own application name, package identifier, and branding.
