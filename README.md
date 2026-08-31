# Souq Live (سوق لايف) — Supermarket Management & POS System

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore-FFCA28?logo=firebase)](https://firebase.google.com)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

**Souq Live** is an enterprise-grade, real-time supermarket management ecosystem built with Flutter and Firebase. It provides three dedicated flavor-targeted applications powered by a single scalable backend: **Cashier POS**, **Warehouse Manager**, and **Owner Dashboard**.

---

## 📱 Three Specialized App Flavors

### 1. Cashier (`--flavor cashier`)
- **Fast POS Checkout**: Real-time barcode scanning via device camera and name/code search.
- **Cart & Pricing Engine**: Subtotal calculations, line totals, item discounts, and grand totals stored as integer piastres ($1\text{ EGP} = 100\text{ piastres}$).
- **Strict Stock Validation**: Real-time pre-checkout and atomic transactional validation preventing sales exceeding available warehouse stock.
- **Payment Methods**: Cash and Card transaction records.
- **Printable / Shareable Receipts**: Instant monospaced digital receipts with invoice sharing.
- **Shift Summary & Handover**: Live sales totals, cash-in-hand, and shift reconciliation.
- **View-Only Product Details**: Safe read-only product preview without write permissions.

### 2. Warehouse (`--flavor warehouse`)
- **Interactive Snapshot Dashboard**: Live statistics for Total Active Products, Low Stock Alerts, Today's Receipts, and Total Inventory Cost Valuation.
- **Stock Inward / Receiving**: Receive vendor shipments, record unit purchase costs, supplier details, and optional expiry dates with real-time **Weighted Average Cost** recalculation.
- **Product Catalog Management**: Create new products and edit barcode, Arabic title, category, selling price, and minimum stock alert limits.
- **Low Stock Alerts**: Real-time notifications and filtered list of items at or below minimum threshold.
- **Physical Stock Take & Discrepancies**: Physical counting with automatic overage/shortage calculations and stock adjustment logging.
- **Today's Receipts Log**: Filterable chronological stream of all items received today.

### 3. Owner (`--flavor owner`)
- **Executive KPI Dashboard**: Live real-time today's revenue and gross profit metrics.
- **Monthly Financial Reports**: Revenue, cost of goods sold (COGS), gross product profit, operating expenses, and net profit.
- **Sales Trend Visualizations**: Interactive monthly revenue curve graphs using `fl_chart`.
- **Expense Logging**: Operational expense tracker categorized by Rent, Utilities, Salaries, and Others.
- **Product Analytics**: Top 5 best sellers, least performing items, and cashier sales/revenue leaderboards.
- **Dedicated Products Catalog**: Complete inventory overview with deep linking, sharing, and RBAC-authorized product editing.
- **Summary Rebuild Tool**: Administrative on-demand reconstruction of daily aggregate reports directly from raw sales streams.

---

## 🌟 Core Features & Technical Highlights

- **Clean Architecture**: Clear separation of concerns into `Core`, `Domain` (Entities & Repository contracts), `Data` (Models & Firestore implementations), and `Features` (Presentation & Providers).
- **Complete Number & Currency Localization**:
  - Dynamically formats all numbers, quantities, currency (`EGP` / `ج.م`), percentages, and counts based on the active locale (`en` vs `ar`) using `package:intl/intl.dart`.
  - Zero hardcoded digit substitutions or duplicate string trees.
- **Bilingual (English & Arabic RTL/LTR)**: Complete UI flipping and layout adaptation between LTR and RTL.
- **Theme System (Light & Dark Modes)**: High-contrast palette designed with WCAG standards for maximum readability in both bright supermarkets and low-light environments.
- **Biometric Authentication**: Fingerprint and Face Unlock login via `local_auth` with automatic prompt gating.
- **Product Deep Linking & Sharing**: Universal link routing (`https://souqlive.app/product/{PRODUCT_ID}`) allowing cross-app sharing and instant navigation.
- **Role-Based Access Control (RBAC)**: Strict role separation ensuring cashiers cannot alter prices or stock levels, while warehouse managers and owners maintain full administrative control.

---

## 🛠 Technology Stack

| Layer | Technology |
|---|---|
| **Framework** | Flutter (Dart 3.x) |
| **Backend & Database** | Firebase Cloud Firestore (Real-time streams & Atomic Transactions) |
| **Authentication** | Firebase Authentication + Local Biometrics (`local_auth`) |
| **State Management** | `provider` (ChangeNotifier & MultiProvider) |
| **Dependency Injection** | `get_it` Service Locator |
| **Localization** | `intl` & Custom `AppLocalizations` |
| **Barcode Scanning** | `mobile_scanner` |
| **Charts** | `fl_chart` |
| **Deep Links & Sharing** | `app_links` & `share_plus` |

---

## 🚀 How to Run & Build

### Prerequisites
- Flutter SDK `^3.11.0` or higher
- Android SDK with API Level 21+ / Xcode for iOS
- Firebase project configured (`google-services.json` in `android/app/`)

### Setup
```bash
# Clone the repository
git clone https://github.com/your-username/souq_live_app.git
cd souq_live_app

# Install dependencies
flutter pub get
```

### Running Specific Flavors

```bash
# Run Cashier Flavor
flutter run --flavor cashier -t lib/main_cashier.dart

# Run Warehouse Flavor
flutter run --flavor warehouse -t lib/main_warehouse.dart

# Run Owner Flavor
flutter run --flavor owner -t lib/main_owner.dart
```

### Building Release / Debug APKs

```bash
# Cashier Debug APK
flutter build apk --debug --flavor cashier -t lib/main_cashier.dart

# Warehouse Debug APK
flutter build apk --debug --flavor warehouse -t lib/main_warehouse.dart

# Owner Debug APK
flutter build apk --debug --flavor owner -t lib/main_owner.dart
```

---

## 🧪 Testing & Code Quality

```bash
# Run static analysis
flutter analyze

# Run unit and widget tests
flutter test
```

---

## 📄 License
This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
