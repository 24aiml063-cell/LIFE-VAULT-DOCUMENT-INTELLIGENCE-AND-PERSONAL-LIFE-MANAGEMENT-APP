# LifeVault – Personal Life Management & Document Intelligence App

A Flutter application for Android that helps users store, manage, and get AI-assisted insights into their personal documents, reminders, tasks, and important life events. All data is stored locally on-device; Gemini cloud AI is opt-in and consent-gated.

---

## Features

- 🔐 **Secure Authentication** – SHA-256 password hashing, session persistence via SharedPreferences
- 📄 **Document Vault** – Store PDFs and images across 7 document categories with expiry tracking
- ⏰ **Smart Reminders** – Local push notifications with timezone-aware scheduling
- ✅ **Task Manager** – Priority-sorted tasks (High / Medium / Low) with deadline tracking
- 📅 **Important Dates** – Annual recurring dates (birthdays, anniversaries) with next-occurrence calculation
- 📝 **Notes** – Quick personal notes with full-text search
- 🤖 **AI Assistant** – Google Gemini 1.5 Flash (cloud) with deterministic local keyword engine fallback
- 🌙 **Dark / Light Theme** – Material Design 3 with persistent user preference

---

## Requirements

| Tool | Version |
|------|---------|
| Flutter SDK | `>=3.22.0` |
| Dart SDK | `>=3.3.0 <4.0.0` |
| Android SDK | minSdk 23 (Android 6.0), targetSdk 34 |
| Java | 17+ (for Gradle) |

---

## Dependencies

### Runtime

| Package | Version | Purpose |
|---------|---------|---------|
| `sqflite` | ^2.3.3+1 | Local SQLite database |
| `shared_preferences` | ^2.3.2 | Session & settings persistence |
| `path` | ^1.9.0 | File path manipulation |
| `path_provider` | ^2.1.4 | App documents directory |
| `provider` | ^6.1.2 | State management (ChangeNotifier) |
| `http` | ^1.2.2 | HTTP requests |
| `file_picker` | ^8.1.2 | Pick PDF files |
| `image_picker` | ^1.1.2 | Pick images from gallery/camera |
| `flutter_pdfview` | ^1.3.2 | In-app PDF viewer |
| `open_file` | ^3.5.8 | Open files with system viewer |
| `flutter_local_notifications` | ^17.2.4 | Local push notifications |
| `timezone` | ^0.9.4 | Timezone-aware notification scheduling |
| `flutter_secure_storage` | ^9.2.2 | Secure key/value storage |
| `flutter_image_compress` | ^2.3.0 | Image compression on upload |
| `permission_handler` | ^11.3.1 | Android runtime permissions |
| `intl` | ^0.19.0 | Date/time formatting and localization |
| `google_fonts` | ^6.2.1 | Inter font family |
| `shimmer` | ^3.0.0 | Loading skeleton animations |
| `cached_network_image` | ^3.4.1 | Network image caching |
| `flutter_svg` | ^2.0.10+1 | SVG asset rendering |
| `google_generative_ai` | ^0.4.6 | Gemini AI API client |
| `uuid` | ^4.5.1 | Unique identifier generation |
| `crypto` | ^3.0.5 | SHA-256 password hashing |
| `cupertino_icons` | ^1.0.8 | Cupertino-style icons |

### Dev / Test

| Package | Version | Purpose |
|---------|---------|---------|
| `flutter_test` | SDK | Flutter widget/unit testing |
| `flutter_lints` | ^4.0.0 | Dart/Flutter lint rules |
| `mockito` | ^5.4.4 | Mock generation for unit tests |
| `build_runner` | ^2.4.12 | Code generation (mock classes) |
| `glados` | ^1.1.7 | Property-based testing |

---

## Setup

### 1. Clone the repository

```bash
git clone <repository-url>
cd life_vault
```

### 2. Install dependencies

```bash
flutter pub get
```

### 3. Run on a connected device or emulator (debug mode)

```bash
flutter run
```

To pass the Gemini API key at runtime:

```bash
flutter run --dart-define=GEMINI_API_KEY=your_api_key_here
```

### 4. Run all tests

```bash
flutter test
```

### 5. Analyze code

```bash
flutter analyze
```

---

## Build

### Debug APK

```bash
flutter build apk --debug
```

### Release APK (requires signing — see below)

```bash
flutter build apk --release --dart-define=GEMINI_API_KEY=your_key
```

### Release App Bundle for Google Play (recommended)

```bash
flutter build appbundle --release --dart-define=GEMINI_API_KEY=your_key
```

---

## Environment Variables

| Variable | Description | Required |
|----------|-------------|----------|
| `GEMINI_API_KEY` | Google Gemini API key for cloud AI features | No — falls back to local engine if absent |

The key is injected at compile time via `--dart-define`. It is **never** stored in source code, `.env` files, or logs.

```bash
# Development
flutter run --dart-define=GEMINI_API_KEY=AIza...

# Release build
flutter build appbundle --release --dart-define=GEMINI_API_KEY=AIza...
```

If no key is provided, the AI Assistant automatically falls back to the deterministic local keyword engine (`AISource.local`).

---

## Release Signing

Create `android/key.properties` (this file is excluded from version control via `.gitignore`):

```properties
storePassword=<store_password>
keyPassword=<key_password>
keyAlias=lifevault
storeFile=lifevault-release.jks
```

Place the keystore file (`lifevault-release.jks`) inside `android/app/`.

---

## CI/CD (GitHub Actions)

The pipeline in `.github/workflows/build.yml` runs on every push to `main`:

1. Checks out code and sets up Flutter 3.22.x
2. Runs `flutter analyze` and `flutter test`
3. Decodes the release keystore from a GitHub secret
4. Builds the release AAB (`flutter build appbundle --release`)
5. Uploads the AAB as a build artifact (retained 30 days)

On pull requests (non-`main` branches), only tests run and a debug APK is built.

### Required GitHub Secrets

Configure these in **Settings → Secrets and variables → Actions**:

| Secret | Description |
|--------|-------------|
| `KEYSTORE_BASE64` | Base64-encoded release keystore (`.jks` file) |
| `STORE_PASSWORD` | Keystore store password |
| `KEY_PASSWORD` | Key alias password |
| `GEMINI_API_KEY` | Gemini API key for production AI features |

To encode your keystore:

```bash
base64 android/app/lifevault-release.jks | pbcopy   # macOS
base64 android/app/lifevault-release.jks             # Linux (copy output)
```

---

## Project Structure

```
lib/
├── app/           # MaterialApp root, named routes, AppTheme (light + dark MD3)
├── core/
│   ├── constants/ # AppConstants: SharedPreferences keys, category lists, thresholds
│   ├── utils/     # DateUtils, SecurityUtils, UiUtils
│   └── widgets/   # Shared reusable widgets (DocumentListTile, ExpiryStatusBadge, …)
├── database/      # AppDatabase singleton — SQLite DDL, CRUD helpers
├── features/      # Feature modules:
│   ├── authentication/  # Splash, Onboarding, Login, Register
│   ├── dashboard/       # DashboardScreen
│   ├── documents/       # List, Categories, Add, Edit, Detail
│   ├── reminders/       # ReminderDashboard, AddReminder
│   ├── life_manager/    # Tasks, Important Dates, Notes
│   ├── ai_assistant/    # AiAssistantScreen
│   └── profile/         # Profile, EditProfile, Settings, About
├── models/        # Immutable data classes with copyWith (DocumentModel, TaskModel, …)
├── providers/     # ChangeNotifier state (Auth, Document, Reminder, Task, Theme)
├── repositories/  # Data-access layer (User, Document, Reminder, Task, LifeManager)
└── services/      # NotificationService, DocumentStorageService, AIService
```

---

## Architecture

| Layer | Technology |
|-------|-----------|
| UI | Flutter widgets — StatelessWidget / StatefulWidget |
| State | Provider + ChangeNotifier |
| Business Logic | Services (AI, Notifications, Document Storage) |
| Data Access | Repository pattern over AppDatabase |
| Persistence | SQLite via sqflite + SharedPreferences |
| AI | Google Gemini 1.5 Flash → Local fallback engine |

---

## Testing

All 297 tests pass across 11 test files. Run with:

```bash
flutter test
```

See [BUGS_AND_TESTS.md](BUGS_AND_TESTS.md) for the full test results and known issues.

---

## License

Academic portfolio project — not for commercial distribution.
