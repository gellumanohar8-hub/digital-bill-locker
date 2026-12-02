# 📱 Digital Bill Locker

> **"One place to store, organize and manage all your bills digitally."**

Digital Bill Locker is a modern, production-grade Flutter mobile application designed to replace the traditional physical box or paper file used to store household, farming, medical, utility, and business bills.

Users can capture high-resolution photographs of their physical bills, categorize them, track payment statuses (Unpaid, Partially Paid, Paid), manage outstanding balances, and safely store everything in private cloud storage powered by **Supabase PostgreSQL & Supabase Storage**.

---

## 📑 Table of Contents
1. [Key Features](#-key-features)
2. [Technology Stack](#-technology-stack)
3. [Architecture Overview](#-architecture-overview)
4. [Database & Security Setup (Supabase)](#-database--security-setup-supabase)
5. [Step-by-Step Installation & Setup](#-step-by-step-installation--setup)
6. [Generating the Release APK](#-generating-the-release-apk)
7. [Testing Scenarios](#-testing-scenarios)
8. [Important Implementation Decisions](#-important-implementation-decisions)

---

## 🌟 Key Features

- 🔐 **Secure Authentication**: Email & password authentication with persistent session state and password reset flow via Supabase Auth.
- 📸 **Camera & Gallery Capture**: Capture bill receipts directly from device camera or select from gallery with automatic compression and preview.
- ☁️ **Private Cloud Image Storage**: Bill photos are stored in a private Supabase bucket (`bill-images`) partitioned by `user_id/bill_id/filename.jpg`.
- 🛡️ **Row Level Security (RLS)**: Enforced on all database tables and storage objects so users can **only** read, edit, or delete their own data.
- 💰 **Payment Management**:
  - Automatically calculates remaining balance: `remaining_amount = total_amount - paid_amount`
  - Automatic status assignment: `UNPAID`, `PARTIALLY PAID`, or `PAID`.
  - In-place payment updater without complex accounting ledgers.
- 📁 **Categories**:
  - Default categories: Household, Farming, Medical, Shopping, Education, Electricity & Utilities, Transportation, Business, Others.
  - Custom categories: Create, edit, and delete user-defined categories. Deleting a category safely detaches bills to prevent data loss.
- 📊 **Home Dashboard**: Total bill count, total bill expenditure, paid amount, outstanding dues, category filters, and recently added bills.
- 🔍 **Search & Filters**: Search bills by name or vendor, filter by category and payment status, and sort by date or amount.
- 🔍 **Interactive Image Viewer**: Fullscreen pinch-to-zoom and pan for reading small receipts clearly.

---

## 🛠️ Technology Stack

| Component | Technology |
|---|---|
| **Mobile Framework** | Flutter 3.x with Dart 3.x |
| **Design Language** | Material Design 3 |
| **State Management** | Provider |
| **Backend / DB** | Supabase (PostgreSQL 15+) |
| **Authentication** | Supabase Auth (PKCE flow) |
| **Cloud Storage** | Supabase Storage (Private Bucket) |
| **Image Handling** | `image_picker`, `cached_network_image` |
| **Formatting** | `intl` (Indian Rupee ₹ formatting) |
| **Environment Config**| `flutter_dotenv` |

---

## 🏗️ Architecture Overview

The codebase strictly adheres to **Clean Architecture** and separation of concerns:

```
digital_bill_locker/
├── android/                   # Native Android configuration, manifest & permissions
├── assets/                    # Static image and icon assets
├── lib/
│   ├── main.dart              # App bootstrap & Supabase initialization
│   ├── app.dart               # MultiProvider & MaterialApp theme setup
│   ├── config/                # Environment & Supabase client config
│   │   ├── app_config.dart
│   │   └── supabase_config.dart
│   ├── models/                # Typed data models with JSON serialization
│   │   ├── user_model.dart
│   │   ├── bill_model.dart
│   │   └── category_model.dart
│   ├── services/              # Supabase API & Cloud Storage services
│   │   ├── auth_service.dart
│   │   ├── bill_service.dart
│   │   ├── category_service.dart
│   │   └── storage_service.dart
│   ├── providers/             # State management with ChangeNotifier
│   │   ├── auth_provider.dart
│   │   ├── bill_provider.dart
│   │   └── category_provider.dart
│   ├── screens/               # User interface screens
│   │   ├── splash/            # Session checker & branding
│   │   ├── auth/              # Login, Register, Forgot Password
│   │   ├── home/              # Dashboard with financial metrics
│   │   ├── bills/             # AllBills, AddBill, BillDetails, EditBill
│   │   ├── categories/        # Categories listing & AddCategory
│   │   └── profile/           # User profile & logout
│   ├── widgets/               # Reusable UI components
│   │   ├── custom_button.dart
│   │   ├── custom_textfield.dart
│   │   ├── bill_card.dart
│   │   ├── payment_status_badge.dart
│   │   ├── empty_state_widget.dart
│   │   └── loading_widget.dart
│   ├── utils/                 # Theme, colors, formatters, and validators
│   │   ├── app_colors.dart
│   │   ├── app_constants.dart
│   │   ├── formatters.dart
│   │   └── validators.dart
│   └── routes/                # Named route generator
│       └── app_routes.dart
├── supabase/
│   └── migrations/            # Ready-to-run PostgreSQL SQL scripts
│       ├── 001_initial_schema.sql
│       ├── 002_rls_policies.sql
│       └── 003_storage_policies.sql
├── test/                      # Unit & business logic test suite
└── pubspec.yaml               # Dependencies and asset declarations
```

---

## 🗄️ Database & Security Setup (Supabase)

To link your application to Supabase:

### 1. Create a Supabase Project
1. Go to [https://supabase.com](https://supabase.com) and create an account.
2. Click **New Project**, choose a project name (e.g., `digital-bill-locker`), set a database password, and choose your preferred region.

### 2. Execute SQL Migrations
In your Supabase project dashboard, navigate to the **SQL Editor** on the left menu:
1. Open [`supabase/migrations/001_initial_schema.sql`](file:///c:/Users/gellu/ram/digital_bill_locker/supabase/migrations/001_initial_schema.sql) from this project, copy the content, paste it into the SQL Editor, and click **Run**. This creates:
   - `profiles` table
   - `categories` table (seeded with default categories)
   - `bills` table (with check constraints for non-negative balances)
   - Profile auto-creation trigger on new user signup
2. Open [`supabase/migrations/002_rls_policies.sql`](file:///c:/Users/gellu/ram/digital_bill_locker/supabase/migrations/002_rls_policies.sql), paste into SQL Editor, and click **Run**. This enables Row Level Security (RLS) on all user data.
3. Open [`supabase/migrations/003_storage_policies.sql`](file:///c:/Users/gellu/ram/digital_bill_locker/supabase/migrations/003_storage_policies.sql), paste into SQL Editor, and click **Run**. This creates the private `bill-images` bucket and restricts read/write access to folder paths matching the authenticated user's ID.

### 3. Verify Storage Bucket
- Navigate to **Storage** in the Supabase Dashboard.
- Ensure the `bill-images` bucket exists and is marked **Private** (Public: OFF).

---

## 🚀 Step-by-Step Installation & Setup

### Prerequisites
1. **Flutter SDK** installed (version 3.10.0 or higher). If not installed on your computer, follow the [Official Flutter Installation Guide](https://docs.flutter.dev/get-started/install/windows).
2. **Android Studio** or **Android Command Line Tools** for Android SDK and building APKs.
3. **VS Code** with Flutter and Dart extensions.

### Environment Setup
1. In the `digital_bill_locker` directory, open `.env` (or copy `.env.example` to `.env`):
   ```env
   SUPABASE_URL=https://your-project-id.supabase.co
   SUPABASE_ANON_KEY=your-supabase-publishable-anon-key
   ```
2. You can find these values in your **Supabase Dashboard > Project Settings > API**.
   - **Project URL**: `https://<project-ref>.supabase.co`
   - **Project API Keys**: Copy `anon` / `public` key (**Never use `service_role` key in Flutter!**).

### Install Dependencies
Open a terminal in `digital_bill_locker/` and run:
```bash
flutter pub get
```

### Run the Application
Connect an Android device or start an Android Emulator, then run:
```bash
flutter run
```

---

## 📦 Generating the Release APK

To distribute the APK via WhatsApp, Telegram, or Google Drive without uploading to Google Play Store:

1. Open a terminal in `digital_bill_locker/`.
2. Run the release build command:
   ```bash
   flutter build apk --release
   ```
3. Once completed, your installable release APK will be located at:
   ```
   digital_bill_locker/build/app/outputs/flutter-apk/app-release.apk
   ```
4. **Installing on Android devices**:
   - Transfer `app-release.apk` to any Android phone via WhatsApp, Telegram, USB, or Google Drive.
   - Tap the APK file on the phone to install.
   - If prompted with *"Install Unknown Apps"*, toggle permission to Allow and proceed with installation.

---

## 🧪 Testing Scenarios

Run the automated logic tests with:
```bash
flutter test
```

### Manual Acceptance Tests:
1. **Authentication**:
   - Register a new account `test1@example.com`. Confirm profile creation.
   - Log out and log in again. Check session persistence across app restarts.
   - Test "Forgot Password" to receive a password recovery email.
2. **Adding & Viewing a Bill**:
   - Click "Add Bill" -> select Camera or Gallery -> capture photo -> fill fields -> click "Save Bill to Locker".
   - Verify upload progress and that the bill card displays thumbnail, amount, and category.
   - Tap bill card -> tap image to test pinch-to-zoom viewer.
3. **Payment Management**:
   - Create a bill with Total = ₹10,000, Paid = ₹0 -> Status is `UNPAID`.
   - Tap "Update Payment" -> set Paid = ₹4,000 -> Status automatically changes to `PARTIALLY PAID`, Due is ₹6,000.
   - Set Paid = ₹10,000 -> Status automatically updates to `PAID`, Due is ₹0.
   - Validation test: Try entering ₹12,000 -> Form blocks input with error *"Paid amount cannot exceed total bill amount"*.
4. **Security & RLS**:
   - Log in with User A -> create bills.
   - Log out and register User B.
   - Verify User B's dashboard shows 0 bills and cannot see User A's receipts or storage files.

---

## 💡 Important Implementation Decisions

1. **Supabase Signed URLs for Image Privacy**:
   Bill photographs often contain sensitive personal data (names, bank details, addresses). The bucket is kept completely **private**. The application calls `createSignedUrl` to fetch time-limited secure tokens for image display, preventing unauthorized public access.
2. **Direct Payment Field Instead of Heavy Ledgers**:
   Ordinary users (such as farmers and household managers) benefit from a straightforward "Paid" amount input rather than complex double-entry accounting ledgers.
3. **Safe Category Deletion**:
   When a custom category is deleted, foreign keys in `bills` are updated to `NULL` (unassigned) first, ensuring no bills are accidentally deleted when removing a category.
4. **Image Compression**:
   The `image_picker` is configured with `imageQuality: 85` and max dimensions `1600x1600` before upload, saving user mobile data and optimizing storage bandwidth while preserving receipt legibility.
