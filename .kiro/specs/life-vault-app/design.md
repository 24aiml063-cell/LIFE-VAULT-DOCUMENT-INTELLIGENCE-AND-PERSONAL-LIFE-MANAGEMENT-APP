# Design Document — LifeVault Flutter App

## Overview

LifeVault is an Android-first Flutter mobile application that serves as a secure, offline-capable personal life management system. It stores documents, tracks expiry dates, manages tasks and reminders, and offers AI-assisted natural language queries over the user's personal data.

The project is architected around five layers: UI (screens + widgets), State (Providers), Business Logic (Services), Data Access (Repositories), and Persistence (SQLite + local file storage). All data lives on-device by default; the Gemini cloud API is opt-in and consent-gated.

Key technology decisions:

- Flutter 3.x / Dart 3.3+ — single codebase targeting Android API 23+
- Material Design 3 with light/dark themes (Inter font, custom color scheme)
- sqflite for local SQLite persistence
- Provider + ChangeNotifier for reactive state management
- flutter_local_notifications + timezone for scheduled alerts
- google_generative_ai for Gemini cloud AI; deterministic local fallback always available
- SHA-256 password hashing via the `crypto` package (local auth prototype)
- flutter_image_compress for image optimization; private app-documents directory for file storage

---

## Architecture

### Layer Diagram

```
┌──────────────────────────────────────────────────────┐
│                      UI Layer                        │
│   Screens (StatefulWidget) + Core Widgets            │
│   Feature-based: auth / dashboard / documents /      │
│   reminders / life_manager / ai_assistant / profile  │
└──────────────┬───────────────────────────────────────┘
               │ context.watch / context.read
┌──────────────▼───────────────────────────────────────┐
│                   State Layer                        │
│   AuthProvider  DocumentProvider  ReminderProvider   │
│   TaskProvider  ThemeProvider  (ChangeNotifier)      │
└──────────────┬───────────────────────────────────────┘
               │ async method calls
┌──────────────▼───────────────────────────────────────┐
│                 Business Logic / Services            │
│   NotificationService  DocumentStorageService        │
│   AIService  (AIEngine — cloud / on-device / local)  │
└──────────────┬───────────────────────────────────────┘
               │ typed repository calls
┌──────────────▼───────────────────────────────────────┐
│                  Repository Layer                    │
│   UserRepository  DocumentRepository                 │
│   ReminderRepository  TaskRepository                 │
│   LifeManagerRepository                              │
└──────────────┬───────────────────────────────────────┘
               │ raw SQL via AppDatabase
┌──────────────▼───────────────────────────────────────┐
│                  Persistence Layer                   │
│   AppDatabase (sqflite singleton)                    │
│   Local file storage (app documents directory)       │
│   SharedPreferences (session + settings)             │
└──────────────────────────────────────────────────────┘
```

### Directory Structure

```
lib/
├── app/                     # App entry, routing, theming
│   ├── app.dart             # MaterialApp root
│   ├── routes.dart          # AppRoutes (all named routes)
│   └── theme.dart           # AppTheme (light + dark MD3)
├── core/
│   ├── constants/           # AppConstants
│   ├── utils/               # DateUtils, SecurityUtils, UiUtils
│   └── widgets/             # MainNavigation, shared widgets
├── database/
│   └── app_database.dart    # Singleton SQLite, table DDL, CRUD helpers
├── models/                  # Plain Dart data classes (immutable, copyWith)
│   ├── user_model.dart
│   ├── document_model.dart
│   ├── reminder_model.dart
│   └── task_model.dart      # also contains ImportantDateModel, NoteModel
├── repositories/            # Data-access layer
│   ├── user_repository.dart
│   ├── document_repository.dart
│   └── reminder_repository.dart  # also TaskRepository, LifeManagerRepository
├── providers/               # ChangeNotifier state objects
│   ├── auth_provider.dart
│   ├── document_provider.dart
│   ├── reminder_provider.dart
│   ├── task_provider.dart
│   └── theme_provider.dart
├── services/
│   ├── notification_service.dart  # flutter_local_notifications wrapper
│   ├── document_service.dart      # file copy, compression, delete
│   └── ai_service.dart            # Gemini cloud / Nano / local fallback
└── features/
    ├── authentication/screens/
    ├── dashboard/screens/
    ├── documents/screens/
    ├── reminders/screens/
    ├── life_manager/screens/
    ├── ai_assistant/screens/
    └── profile/screens/
```

### Navigation Flow

```
App Start
  └─ SplashScreen
       ├─ (first launch, no onboarding_done pref) → OnboardingScreen → Login/Register
       ├─ (no session) → LoginScreen
       │    └─ RegisterScreen
       └─ (valid session) → MainNavigation (IndexedStack)
            ├─ [0] DashboardScreen
            ├─ [1] DocumentListScreen
            │    ├─ DocumentCategoriesScreen
            │    ├─ AddDocumentScreen
            │    ├─ EditDocumentScreen
            │    └─ DocumentDetailScreen
            ├─ [2] ReminderDashboardScreen
            │    └─ AddReminderScreen
            ├─ [3] AiAssistantScreen
            └─ [4] ProfileScreen
                 ├─ EditProfileScreen
                 ├─ SettingsScreen
                 └─ AboutScreen
```

---

## Components and Interfaces

### Providers

#### AuthProvider
```dart
// State: AuthState { initial, loading, authenticated, unauthenticated, error }
Future<bool> register({name, email, password, phone?})
Future<bool> login({email, password})
Future<bool> updateProfile(UserModel updatedUser)
Future<void> logout()
UserModel? currentUser
int?       currentUserId
bool       isAuthenticated
String?    errorMessage
```

#### DocumentProvider
```dart
// State: DocumentLoadState { initial, loading, loaded, error }
Future<void>  loadDocuments(int userId)
Future<bool>  addDocument(DocumentModel doc)
Future<bool>  updateDocument(DocumentModel doc)
Future<bool>  deleteDocument(int id, int userId)
void          setSearchQuery(String query)
void          setCategory(String category)
void          setSortBy(String sort)          // 'date' | 'name' | 'expiry'
List<DocumentModel> documents                 // filtered + sorted
List<DocumentModel> recentDocuments           // top 5 by date_added
List<DocumentModel> expiringDocuments         // expiry_status == expiringSoon
Map<String,int>     stats                     // total/active/expiring_soon/expired
```

#### ReminderProvider
```dart
Future<void>  loadReminders(int userId)
Future<bool>  addReminder(ReminderModel reminder)
Future<bool>  updateReminder(ReminderModel reminder)
Future<bool>  markCompleted(int id)
Future<bool>  deleteReminder(int id)
List<ReminderModel> upcoming    // isPast=false, isCompleted=false
List<ReminderModel> completed
```

#### TaskProvider
```dart
Future<void>  loadAll(int userId)           // loads tasks + dates + notes
Future<bool>  addTask(TaskModel)
Future<bool>  updateTask(TaskModel)
Future<bool>  toggleTask(TaskModel)
Future<bool>  deleteTask(int id)
Future<bool>  addDate(ImportantDateModel)
Future<bool>  updateDate(ImportantDateModel)
Future<bool>  deleteDate(int id)
Future<bool>  addNote(NoteModel)
Future<bool>  updateNote(NoteModel)
Future<bool>  deleteNote(int id)
List<TaskModel>         pendingTasks         // sorted by priority then deadline
List<ImportantDateModel> importantDates
List<NoteModel>          notes
```

#### ThemeProvider
```dart
ThemeMode themeMode                          // light | dark | system
Future<void> setThemeMode(ThemeMode mode)   // persists to SharedPreferences
```

### Services

#### NotificationService (singleton)
```dart
Future<void> initialize()
Future<void> scheduleReminder(ReminderModel reminder)
Future<void> cancelReminder(int id)
Future<void> cancelAll()
Future<void> showInstantNotification({id, title, body})
Future<List<PendingNotificationRequest>> getPendingNotifications()
```

#### DocumentStorageService (singleton)
```dart
Future<String>  saveFile(String sourcePath, String fileName)
Future<String?> saveCompressedImage(String sourcePath, String fileName)
Future<void>    deleteFile(String filePath)
Future<bool>    fileExists(String filePath)
static String?  getFileType(String filePath)   // 'pdf' | 'image' | null
```

#### AIService
```dart
Future<AIResponse> query(String userMessage, AIContext context)

class AIContext {
  final List<DocumentModel> documents
  final List<ReminderModel> reminders
  final List<TaskModel>     tasks
}

class AIResponse {
  final String       answer
  final AISource     source    // cloud | onDevice | local
}

enum AISource { cloud, onDevice, local }
```

---

## Data Models

### UserModel
| Field          | Dart Type   | DB Column      | Constraints              |
|----------------|-------------|----------------|--------------------------|
| id             | int?        | id             | PK AUTOINCREMENT         |
| name           | String      | name           | NOT NULL                 |
| email          | String      | email          | NOT NULL UNIQUE          |
| passwordHash   | String      | password_hash  | NOT NULL (SHA-256 hex)   |
| photoPath      | String?     | photo_path     | nullable                 |
| phone          | String?     | phone          | nullable                 |
| address        | String?     | address        | nullable                 |
| createdAt      | DateTime    | created_at     | NOT NULL ISO-8601        |

Computed: `initials` (first letter of each name part)

### DocumentModel
| Field       | Dart Type  | DB Column    | Constraints                |
|-------------|------------|--------------|----------------------------|
| id          | int?       | id           | PK AUTOINCREMENT           |
| userId      | int        | user_id      | FK → users(id) CASCADE     |
| name        | String     | name         | NOT NULL                   |
| category    | String     | category     | NOT NULL (enum value)      |
| description | String?    | description  | nullable                   |
| filePath    | String?    | file_path    | nullable                   |
| fileType    | String?    | file_type    | 'pdf' \| 'image' \| null   |
| issueDate   | DateTime?  | issue_date   | nullable, yyyy-MM-dd       |
| expiryDate  | DateTime?  | expiry_date  | nullable, yyyy-MM-dd       |
| dateAdded   | DateTime   | date_added   | NOT NULL yyyy-MM-dd        |
| tags        | String?    | tags         | comma-separated            |
| isDeleted   | bool       | is_deleted   | NOT NULL DEFAULT 0         |

Computed: `expiryStatus`, `daysUntilExpiry`, `tagList`, `hasFile`, `isPdf`, `isImage`

### ReminderModel
| Field        | Dart Type | DB Column     | Constraints                    |
|--------------|-----------|---------------|--------------------------------|
| id           | int?      | id            | PK AUTOINCREMENT               |
| userId       | int       | user_id       | FK → users(id) CASCADE         |
| documentId   | int?      | document_id   | FK → documents(id) SET NULL    |
| title        | String    | title         | NOT NULL                       |
| notes        | String?   | notes         | nullable                       |
| remindAt     | DateTime  | remind_at     | NOT NULL ISO-8601              |
| isCompleted  | bool      | is_completed  | NOT NULL DEFAULT 0             |
| reminderType | String    | reminder_type | 'document_expiry' \| 'custom'  |
| createdAt    | DateTime  | created_at    | NOT NULL ISO-8601              |

Computed: `isPast`, `isUpcoming`

### TaskModel
| Field       | Dart Type | DB Column  | Constraints                  |
|-------------|-----------|------------|------------------------------|
| id          | int?      | id         | PK AUTOINCREMENT             |
| userId      | int       | user_id    | FK → users(id) CASCADE       |
| title       | String    | title      | NOT NULL                     |
| description | String?   | description| nullable                     |
| deadline    | DateTime? | deadline   | nullable, yyyy-MM-dd         |
| priority    | String    | priority   | 'Low' \| 'Medium' \| 'High'  |
| isCompleted | bool      | is_completed| NOT NULL DEFAULT 0          |
| createdAt   | DateTime  | created_at | NOT NULL                     |

Computed: `isOverdue`, `priorityOrder`

### ImportantDateModel
| Field               | Dart Type | DB Column             | Constraints            |
|---------------------|-----------|-----------------------|------------------------|
| id                  | int?      | id                    | PK AUTOINCREMENT       |
| userId              | int       | user_id               | FK → users(id) CASCADE |
| title               | String    | title                 | NOT NULL               |
| type                | String    | type                  | NOT NULL               |
| date                | DateTime  | date                  | NOT NULL               |
| notes               | String?   | notes                 | nullable               |
| isRecurringAnnually | bool      | is_recurring_annually | DEFAULT 1              |
| createdAt           | DateTime  | created_at            | NOT NULL               |

Computed: `nextOccurrence`, `daysUntilNext`

### NoteModel
| Field     | Dart Type | DB Column  | Constraints            |
|-----------|-----------|------------|------------------------|
| id        | int?      | id         | PK AUTOINCREMENT       |
| userId    | int       | user_id    | FK → users(id) CASCADE |
| title     | String    | title      | NOT NULL               |
| content   | String    | content    | NOT NULL               |
| createdAt | DateTime  | created_at | NOT NULL               |
| updatedAt | DateTime  | updated_at | NOT NULL               |

---

## Database Schema

### Tables and Indexes

```sql
-- users
CREATE TABLE IF NOT EXISTS users (
  id              INTEGER PRIMARY KEY AUTOINCREMENT,
  name            TEXT    NOT NULL,
  email           TEXT    NOT NULL UNIQUE,
  password_hash   TEXT    NOT NULL,
  photo_path      TEXT,
  phone           TEXT,
  address         TEXT,
  created_at      TEXT    NOT NULL
);

-- documents
CREATE TABLE IF NOT EXISTS documents (
  id              INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id         INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name            TEXT    NOT NULL,
  category        TEXT    NOT NULL,
  description     TEXT,
  file_path       TEXT,
  file_type       TEXT,
  issue_date      TEXT,
  expiry_date     TEXT,
  date_added      TEXT    NOT NULL,
  tags            TEXT,
  is_deleted      INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX idx_documents_user     ON documents(user_id);
CREATE INDEX idx_documents_category ON documents(category);
CREATE INDEX idx_documents_expiry   ON documents(expiry_date);

-- reminders
CREATE TABLE IF NOT EXISTS reminders (
  id              INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id         INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  document_id     INTEGER REFERENCES documents(id) ON DELETE SET NULL,
  title           TEXT    NOT NULL,
  notes           TEXT,
  remind_at       TEXT    NOT NULL,
  is_completed    INTEGER NOT NULL DEFAULT 0,
  reminder_type   TEXT    NOT NULL DEFAULT 'custom',
  created_at      TEXT    NOT NULL
);
CREATE INDEX idx_reminders_user ON reminders(user_id);

-- tasks
CREATE TABLE IF NOT EXISTS tasks (
  id              INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id         INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title           TEXT    NOT NULL,
  description     TEXT,
  deadline        TEXT,
  priority        TEXT    NOT NULL DEFAULT 'Medium',
  is_completed    INTEGER NOT NULL DEFAULT 0,
  created_at      TEXT    NOT NULL
);
CREATE INDEX idx_tasks_user ON tasks(user_id);

-- important_dates
CREATE TABLE IF NOT EXISTS important_dates (
  id                    INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id               INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title                 TEXT    NOT NULL,
  type                  TEXT    NOT NULL,
  date                  TEXT    NOT NULL,
  notes                 TEXT,
  is_recurring_annually INTEGER NOT NULL DEFAULT 1,
  created_at            TEXT    NOT NULL
);

-- notes
CREATE TABLE IF NOT EXISTS notes (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id     INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title       TEXT    NOT NULL,
  content     TEXT    NOT NULL,
  created_at  TEXT    NOT NULL,
  updated_at  TEXT    NOT NULL
);
```

### Expiry Statistics Query

The `DocumentRepository.getDocumentStatsByUser()` uses a single SQL query to compute all four stats at once, avoiding N+1 queries:

```sql
SELECT
  COUNT(*) as total,
  SUM(CASE WHEN expiry_date IS NULL
            OR expiry_date >= date('now', '+30 days') THEN 1 ELSE 0 END) as active,
  SUM(CASE WHEN expiry_date IS NOT NULL
           AND expiry_date >= date('now')
           AND expiry_date < date('now', '+30 days') THEN 1 ELSE 0 END) as expiring_soon,
  SUM(CASE WHEN expiry_date IS NOT NULL
           AND expiry_date < date('now') THEN 1 ELSE 0 END) as expired
FROM documents
WHERE user_id = ? AND is_deleted = 0
```

---

## Repository Layer Design

Each repository wraps the `AppDatabase` singleton and exposes typed async methods. No raw SQL escapes the repository boundary.

### UserRepository
```
createUser(UserModel)      → Future<int>       (returns new id)
getUserById(int)           → Future<UserModel?>
getUserByEmail(String)     → Future<UserModel?>
emailExists(String)        → Future<bool>
updateUser(UserModel)      → Future<int>
deleteUser(int)            → Future<int>
```

### DocumentRepository
```
addDocument(DocumentModel)                  → Future<int>
getDocumentsByUser(int userId)              → Future<List<DocumentModel>>
getDocumentById(int id)                     → Future<DocumentModel?>
getDocumentsByCategory(int, String)         → Future<List<DocumentModel>>
getExpiringDocuments(int, {withinDays=30})  → Future<List<DocumentModel>>
getExpiredDocuments(int)                    → Future<List<DocumentModel>>
searchDocuments(int userId, String query)   → Future<List<DocumentModel>>
updateDocument(DocumentModel)               → Future<int>
softDeleteDocument(int id)                  → Future<int>
hardDeleteDocument(int id)                  → Future<int>
getDocumentStatsByUser(int)                 → Future<Map<String,int>>
```

### ReminderRepository
```
addReminder(ReminderModel)          → Future<int>
getRemindersByUser(int)             → Future<List<ReminderModel>>
getUpcomingReminders(int)           → Future<List<ReminderModel>>
updateReminder(ReminderModel)       → Future<int>
markCompleted(int id)               → Future<int>
deleteReminder(int id)              → Future<int>
```

### TaskRepository
```
addTask(TaskModel)          → Future<int>
getTasksByUser(int)         → Future<List<TaskModel>>
getPendingTasks(int)        → Future<List<TaskModel>>
updateTask(TaskModel)       → Future<int>
toggleComplete(TaskModel)   → Future<int>
deleteTask(int id)          → Future<int>
```

### LifeManagerRepository
```
-- Important Dates
addDate(ImportantDateModel)          → Future<int>
getDatesByUser(int)                  → Future<List<ImportantDateModel>>
updateDate(ImportantDateModel)       → Future<int>
deleteDate(int id)                   → Future<int>

-- Notes
addNote(NoteModel)           → Future<int>
getNotesByUser(int)          → Future<List<NoteModel>>
updateNote(NoteModel)        → Future<int>
deleteNote(int id)           → Future<int>
```

---

## Provider / State Management Design

### Provider Registration (main.dart)

```dart
MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => ThemeProvider()),
    ChangeNotifierProvider(create: (_) => AuthProvider()),
    ChangeNotifierProvider(create: (_) => DocumentProvider()),
    ChangeNotifierProvider(create: (_) => ReminderProvider()),
    ChangeNotifierProvider(create: (_) => TaskProvider()),
  ],
  child: const LifeVaultApp(),
)
```

### Data Loading Strategy

When `MainNavigation.initState()` fires, it calls `loadAll()` on all three data providers in parallel via `Future.wait()`. This happens after the session is confirmed in `AuthProvider`. Providers expose loading booleans so screens can show shimmer/loading states via `FutureBuilder` or `AnimatedSwitcher`.

### State Lifecycle

```
App Start → AuthProvider._checkExistingSession()
  └─ authenticated → MainNavigation.initState()
       └─ Future.wait([
             DocumentProvider.loadDocuments(userId),
             ReminderProvider.loadReminders(userId),
             TaskProvider.loadAll(userId),
           ])

Logout → AuthProvider.logout()
  └─ clear SharedPreferences session
     DocumentProvider.clear()
     ReminderProvider.clear()
     TaskProvider.clear()
     navigate → /login
```

### Error Handling in Providers

All public mutating methods return `bool` (true = success). On failure they set an error flag and the calling screen observes the state change to show a `SnackBar` via `ScaffoldMessenger`.

---

## Service Layer Design

### NotificationService

Singleton initialized in `main()` before `runApp()`. Wraps `FlutterLocalNotificationsPlugin`. Uses `tz.TZDateTime` for timezone-aware scheduling (required by `zonedSchedule`). Notification payload encodes `reminder_{id}` for deep-link routing when the user taps the notification.

Notification Channel (Android):
- ID: `lifevault_reminders`
- Importance: `Importance.high`
- Created on first init via `AndroidFlutterLocalNotificationsPlugin.createNotificationChannel()`

Routing from tap: `_onNotificationTap` receives the payload. A global `NavigatorKey` registered on `MaterialApp` enables navigation without a `BuildContext`. The payload is parsed and the appropriate route is pushed.

### DocumentStorageService

Stores all user files in `getApplicationDocumentsDirectory()/lifevault_docs/`. This directory is private to the app and not accessible to other apps or the system file browser (Android scoped storage). Filenames are prefixed with `millisecondsSinceEpoch` to prevent collisions.

Image compression pipeline:
1. Pick image via `image_picker` → original path
2. `saveCompressedImage()` calls `FlutterImageCompress.compressAndGetFile()` with `quality: 80`, `minWidth: 1080`, `minHeight: 1080`
3. Store compressed file path in `DocumentModel.filePath`
4. Original source file is not retained

On soft-delete: the caller (DocumentProvider.deleteDocument) invokes `DocumentStorageService.instance.deleteFile(doc.filePath)` after the DB soft-delete succeeds.

### AIService

```
AIService.query(message, context)
  ├─ Step 1: Check SharedPreferences for ai_consent_given
  │    └─ if not given → return consent prompt (handled by UI layer)
  ├─ Step 2: Check device capability for Gemini Nano
  │    └─ if available + query is supported → use on-device inference
  ├─ Step 3: Check network + api key presence
  │    └─ if available → call Gemini API (gemini-1.5-flash)
  └─ Step 4: Fallback → LocalAIEngine.query(message, context)
```

#### Local AI Fallback Engine

The local engine uses keyword/regex matching to handle common query patterns without any network call:

| Query Pattern             | Response Source          |
|---------------------------|--------------------------|
| "how many documents"      | documents.length         |
| "expiring soon"           | expiringDocuments list   |
| "expired"                 | expiredDocuments list    |
| "pending tasks"           | pendingTasks count/list  |
| "upcoming reminders"      | upcoming reminders       |
| "document named X"        | search documents by name |

Each response includes the `AISource.local` tag displayed in the chat bubble.

#### Gemini Cloud Integration

Uses `google_generative_ai` package with model `gemini-1.5-flash`. The context object is serialized into a prompt prefix that describes the user's current data (document counts, expiry stats, upcoming reminders, pending tasks). Sensitive file contents are never included. The API key is stored in a Dart compile-time constant or environment variable and never logged.

Consent flow: on first AI query, if `ai_consent_given` pref is absent, the UI shows an `AlertDialog` explaining what data is sent to Google. User must tap "I Agree" before any cloud call is made. `AIService` checks this flag before every cloud request.

---

## Navigation / Routing Design

All routes are declared as named strings in `AppRoutes`. Navigation uses `Navigator.pushNamed()` with typed arguments passed via `settings.arguments`. Route generation is centralized in `AppRoutes.onGenerateRoute()`.

### Route Guard

`SplashScreen` performs the initial routing decision:
1. Load session via `AuthProvider._checkExistingSession()`
2. If `onboarding_done` pref missing → push `/onboarding`
3. Else if not authenticated → push `/login`
4. Else → push `/home` (MainNavigation)

### Transition

All routes use `FadeTransition` with 220ms duration via `PageRouteBuilder`, providing smooth navigation without jarring slide animations.

### Deep Link from Notification

When a notification is tapped, `NotificationService._onNotificationTap` extracts the payload (`reminder_<id>` or `document_<id>`) and uses the global navigator key to push the relevant route with the ID as an argument.

---

## UI Component Structure

### MainNavigation (IndexedStack)
Five tabs, each a full screen:
- [0] DashboardScreen
- [1] DocumentListScreen
- [2] ReminderDashboardScreen
- [3] AiAssistantScreen
- [4] ProfileScreen

Uses `NavigationBar` (MD3) with 68dp height. The `IndexedStack` keeps all tabs alive, avoiding re-loads when switching.

### DashboardScreen
```
Scaffold
├── AppBar (greeting + profile avatar button)
└── SingleChildScrollView
    ├── ExpiryWarningBanner (visible only if expiring_soon > 0)
    ├── StatsRow (4 stat cards: total / active / expiring / expired)
    ├── Section: "Recent Documents" (ListView, max 5 DocumentListTile)
    ├── Section: "Upcoming Reminders" (ListView, max 5 ReminderListTile)
    └── QuickActions Row (Add Document / Scan / View All / Add Reminder)
```

### DocumentListScreen
```
Scaffold
├── AppBar + SearchBar (TextField, real-time filter)
├── FilterChips Row (All + 7 categories)
├── SortMenu (PopupMenuButton)
└── ListView.builder → DocumentListTile
     ├── leading: category icon (colored)
     ├── title: document name
     ├── subtitle: category + expiry text
     └── trailing: ExpiryStatusBadge (colored chip)
```

### DocumentDetailScreen
```
Scaffold
├── AppBar (Edit + Delete actions)
└── SingleChildScrollView
    ├── ExpiryStatusBadge (large)
    ├── Info rows: name, category, issue date, expiry date
    ├── TagsRow (Wrap of FilterChip widgets)
    ├── Description block
    └── FileViewer:
         ├── PDF → FlutterPdfView
         └── Image → InteractiveViewer > Image.file
```

### AddDocumentScreen / EditDocumentScreen
```
Scaffold
└── Form
    ├── TextFormField: name (required)
    ├── DropdownButtonFormField: category
    ├── TextFormField: description
    ├── DatePickerField: issue_date
    ├── DatePickerField: expiry_date
    ├── TagInputField (custom chip input)
    ├── FileAttachmentCard (pick PDF or image)
    └── ElevatedButton: Save
```

### ReminderDashboardScreen
```
Scaffold
├── AppBar + FAB (Add Reminder)
└── DefaultTabController (Upcoming | History)
    ├── TabBar
    └── TabBarView
         ├── UpcomingTab → ListView of ReminderCard
         └── HistoryTab → ListView of completed/past reminders
```

### LifeManagerScreen
```
Scaffold
└── DefaultTabController (Tasks | Dates | Notes)
    ├── TabBar
    └── TabBarView
         ├── TaskManagementScreen
         ├── ImportantDatesScreen
         └── NotesScreen
```

### AiAssistantScreen
```
Scaffold
├── AppBar (shows "Powered by [source]")
└── Column
    ├── Expanded → ListView (chat bubbles)
    │    ├── UserBubble
    │    └── AiBubble (includes source badge)
    └── ChatInputBar (TextField + Send button)
```

### ProfileScreen
```
Scaffold
└── ListView
    ├── ProfileHeader (avatar, name, email)
    ├── ListTile: Edit Profile → /edit-profile
    ├── ListTile: Settings → /settings
    ├── ListTile: About → /about
    └── ListTile: Logout (red)
```

---

## AI Assistant Architecture

### Decision Tree

```
User submits query
       │
       ▼
Consent check (SharedPreferences: ai_consent_given)
  No consent? → Show ConsentDialog → on accept, set flag
       │
       ▼
Check Gemini Nano availability
  (google_generative_ai GeminiNano.isAvailable or equivalent flag)
  ├─ Available + query supported → run on-device → AISource.onDevice
  └─ Not available ──────────────────────────────────────────────────┐
                                                                     │
       ▼                                                             │
Check Gemini API conditions:                                         │
  apiKey != null && await _hasInternetConnection()                   │
  ├─ Yes → call Gemini 1.5 Flash → AISource.cloud                   │
  └─ No ──────────────────────────────────────────────────────────→ │
                                                                     │
       ▼                                                             ▼
LocalAIEngine.query(message, context) → AISource.local ─────────────┘
```

### Context Serialization (Cloud / On-Device)

The prompt prefix sent to Gemini includes:
- Document count, per-category counts
- Expiry stats (active / expiring_soon / expired)
- Names + categories + expiry dates of expiring/expired documents
- Pending task count + high-priority task titles
- Upcoming reminder count + titles + dates

Sensitive content (description, notes, file paths, tags) is excluded from the context unless the user explicitly references a document by name.

---

## Security Design

### Password Storage
Passwords are hashed with SHA-256 before storage. The plain-text password is never written to the database, SharedPreferences, or any log. This is a client-side local-auth prototype; a production deployment would use a salted key derivation function (e.g., Argon2id) with a backend.

### File Storage Isolation
All document files are stored under `getApplicationDocumentsDirectory()/lifevault_docs/`. On Android 10+, this directory is app-private and inaccessible to other apps. No files are written to shared external storage.

### Credential Handling
- `flutter_secure_storage` is available for any tokens that require OS-level keystore protection
- No passwords, hashes, or sensitive field values are written to logcat or Dart dev-tools logs
- The Gemini API key is injected as a Dart compile-time constant (e.g., `const String.fromEnvironment('GEMINI_API_KEY')`) and is never embedded in SharedPreferences or local DB

### Permissions
Requested at runtime via `permission_handler` before accessing device resources:
- `READ_MEDIA_IMAGES` (Android 13+) / `READ_EXTERNAL_STORAGE` (API < 33) for image picker
- `CAMERA` for camera capture
- `POST_NOTIFICATIONS` (Android 13+) for local notification scheduling
- Permissions are checked before use; if denied, a rationale dialog is shown and the feature gracefully degrades

### AI Data Consent
Before any network call to Gemini, the app checks `ai_consent_given` in SharedPreferences. On first use, a modal dialog explains exactly what data is sent. Consent is never assumed. The user can revoke consent in Settings, which clears the flag.

---

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system — essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### Property 1: DocumentModel serialization round-trip

*For any* valid `DocumentModel` instance, calling `DocumentModel.fromMap(doc.toMap())` shall produce an instance that is field-for-field equivalent to the original.

**Validates: Requirements 18.1**

---

### Property 2: Expiry status classification exhaustiveness and boundary correctness

*For any* `DateTime?` expiry value, `DateUtils.expiryStatus()` shall return exactly one of `{active, expiringSoon, expired, noExpiry}`, and the boundary conditions shall hold: null → noExpiry, days < 0 → expired, 0 ≤ days ≤ 30 → expiringSoon, days > 30 → active.

**Validates: Requirements 6.1, 18.2**

---

### Property 3: Registration persists hashed credentials

*For any* valid (name, email, password) triple where email does not exist in the database, calling `AuthProvider.register()` shall result in the database containing a user record for that email with a password_hash that is not equal to the original password.

**Validates: Requirements 1.1**

---

### Property 4: Password length validation rejects short passwords

*For any* password string with fewer than 8 characters, `AuthProvider.register()` shall return false and no new user record shall be inserted in the database.

**Validates: Requirements 1.3**

---

### Property 5: Login-logout session round-trip

*For any* registered user, after a successful `login()` call, `AuthProvider.isAuthenticated` shall be true and the user ID shall be present in SharedPreferences; after a subsequent `logout()` call, `isAuthenticated` shall be false and SharedPreferences shall contain no user ID.

**Validates: Requirements 1.4, 1.8**

---

### Property 6: Session persistence across provider re-initialization

*For any* authenticated session, constructing a new `AuthProvider` instance (simulating app restart) shall restore `AuthState.authenticated` and the same `currentUser` without any login action.

**Validates: Requirements 1.7**

---

### Property 7: Profile update round-trip

*For any* `UserModel` with a non-empty name, calling `AuthProvider.updateProfile()` followed by `UserRepository.getUserById()` shall return a user with the updated fields.

**Validates: Requirements 2.2, 2.4**

---

### Property 8: Document persistence round-trip

*For any* valid `DocumentModel`, calling `DocumentProvider.addDocument()` followed by `DocumentRepository.getDocumentsByUser()` shall include a document equal to the added one; calling `updateDocument()` followed by `getDocumentById()` shall return the updated fields.

**Validates: Requirements 4.1, 4.3**

---

### Property 9: Soft delete removes document from active list

*For any* document that has been added to the database, calling `DocumentProvider.deleteDocument()` shall result in that document being absent from `DocumentRepository.getDocumentsByUser()` and having `is_deleted = 1` in the raw database row.

**Validates: Requirements 4.4**

---

### Property 10: Filter correctness

*For any* document list and any non-empty search query, every item in `DocumentProvider.documents` (after applying the query) shall contain the query string (case-insensitive) in at least one of `name`, `category`, `tags`, or `description`; and clearing the query shall restore the full unfiltered count.

**Validates: Requirements 4.6, 11.1, 11.2**

---

### Property 11: Sort order invariant

*For any* document list sorted by `name`, consecutive pairs shall satisfy `a.name ≤ b.name`; sorted by `expiry_date`, documents with null expiry appear last and non-null values are ascending.

**Validates: Requirements 4.7**

---

### Property 12: Dashboard list length bounds

*For any* `DocumentProvider` state, `recentDocuments.length` shall be ≤ 5; and for any `ReminderProvider` state, the count of upcoming reminders displayed on the Dashboard shall be ≤ 5.

**Validates: Requirements 3.2, 3.3**

---

### Property 13: Expiry warning banner visibility

*For any* `DocumentProvider` stats where `expiring_soon > 0`, the Dashboard widget tree shall contain the `ExpiryWarningBanner`; where `expiring_soon == 0`, the banner shall be absent.

**Validates: Requirements 3.5, 3.6**

---

### Property 14: Reminder scheduling side effect

*For any* `ReminderModel` with `remindAt` in the future, calling `ReminderProvider.addReminder()` shall invoke `NotificationService.scheduleReminder()` exactly once with that reminder; calling `markCompleted()` shall invoke `NotificationService.cancelReminder()` exactly once.

**Validates: Requirements 7.1, 7.3**

---

### Property 15: Past reminder validation rejects scheduling

*For any* `DateTime` value in the past, attempting to save a reminder with that `remindAt` shall return a validation error and no reminder record shall be inserted in the database.

**Validates: Requirements 7.8**

---

### Property 16: Task sort order

*For any* list of pending tasks, the sorted order shall place High-priority tasks before Medium before Low; within the same priority, tasks with earlier deadlines appear first; completed tasks appear after all pending tasks.

**Validates: Requirements 8.3**

---

### Property 17: Task overdue flag

*For any* `TaskModel` where `deadline < DateTime.now()` and `isCompleted == false`, `task.isOverdue` shall be true; for any completed task, `isOverdue` shall be false regardless of deadline.

**Validates: Requirements 8.4**

---

### Property 18: Important date next-occurrence invariant

*For any* `ImportantDateModel`, `nextOccurrence` shall always be ≥ today's date (i.e., it is never in the past).

**Validates: Requirements 9.1**

---

### Property 19: AI response source is always declared

*For any* `AIService.query()` call, the returned `AIResponse.source` shall be one of `{AISource.cloud, AISource.onDevice, AISource.local}` — never null.

**Validates: Requirements 12.5**

---

## Error Handling

| Scenario                              | Handling                                                          |
|---------------------------------------|-------------------------------------------------------------------|
| DB write failure                      | Provider sets error state; screen shows SnackBar with message     |
| File copy/compress failure            | `DocumentStorageService` returns null; UI shows error SnackBar    |
| Notification permission denied        | Feature degrades; no crash; Settings screen shows rationale       |
| Gemini API error / timeout            | Falls back to local AI engine; `AISource.local` shown             |
| Gemini API network unavailable        | Falls back to local AI engine; `AISource.local` shown             |
| Login with unknown email              | AuthProvider sets errorMessage "No account found with this email."|
| Login with wrong password             | AuthProvider sets errorMessage "Incorrect password."              |
| Register with duplicate email         | AuthProvider sets errorMessage "An account with this email already exists." |
| Register with password < 8 chars      | Client-side `TextFormField` validator; never reaches DB           |
| File picker cancelled                 | No-op; no state change                                            |
| Past reminder date submitted          | Form validator rejects before Provider call                       |
| Empty task/note/document name         | Form validator rejects before Provider call                       |

All async Provider methods catch exceptions, log to debug console (never to production logs), and return false to the caller. The UI layer is responsible for reading the error state and presenting it.

---

## Testing Strategy

### Dual Approach

Unit tests cover specific examples, edge cases, model logic, and repository contracts with an in-memory SQLite database. Property-based tests verify universal invariants across large randomized input spaces.

**Property-based testing library**: [`fast_check`](https://pub.dev/packages/fast_check) (Dart port of fast-check) or alternatively `dart_test` with a custom arbitraries helper. Each property test runs a minimum of **100 iterations**.

Each property-based test is tagged with a comment referencing its design property:
```dart
// Feature: life-vault-app, Property 1: DocumentModel serialization round-trip
```

### Unit Tests (`test/unit/`)

| Test File                              | Covers                                           |
|----------------------------------------|--------------------------------------------------|
| `document_model_test.dart`             | Property 1 (round-trip), toMap/fromMap edge cases|
| `expiry_status_test.dart`              | Property 2 (boundary values: null, past, 0-30, >30)|
| `auth_provider_test.dart`              | Properties 3–6 (register/login/session/logout)   |
| `document_provider_test.dart`          | Properties 8–11 (CRUD, filter, sort)             |
| `reminder_provider_test.dart`          | Properties 14–15 (schedule, cancel, past-date)   |
| `task_model_test.dart`                 | Properties 16–17 (sort, isOverdue)               |
| `important_date_test.dart`             | Property 18 (nextOccurrence invariant)            |
| `local_ai_engine_test.dart`            | Requirement 18.5 (local fallback query coverage)  |
| `ai_service_test.dart`                 | Property 19 (source always declared)              |

### Widget Tests (`test/widget/`)

| Test File                     | Covers                                                      |
|-------------------------------|-------------------------------------------------------------|
| `dashboard_screen_test.dart`  | Properties 12–13 (list bounds, expiry banner visibility)    |
| `document_list_test.dart`     | Filter chips, search interaction, category navigation       |
| `reminder_dashboard_test.dart`| Tab rendering, overdue indicator display                    |

### Integration / Repository Tests

Repository tests use an in-memory sqflite database (`openDatabase(':memory:')`) to verify SQL queries without mocking:
- `document_repository_test.dart`: CRUD, search, stats query
- `user_repository_test.dart`: email uniqueness constraint
- `task_repository_test.dart`: sort order from DB query

### Mocking Strategy

`mockito` + `build_runner` generates mocks for:
- `UserRepository`, `DocumentRepository` — for Provider unit tests
- `NotificationService` — for reminder scheduling tests
- `AIService` — for UI-level AI tests

### Property Test Configuration

```dart
// Minimum 100 iterations per property (default for fast_check)
// Each test references its design property via comment tag

// Feature: life-vault-app, Property 1: DocumentModel serialization round-trip
test('round-trip: fromMap(toMap()) is identity', () {
  forAll(documentModelArbitrary, (doc) {
    expect(DocumentModel.fromMap(doc.toMap()), equalsDocument(doc));
  });
});
```

---

## Deployment / CI-CD Design

### Android Configuration

- `minSdkVersion`: 23 (Android 6.0)
- `targetSdkVersion`: 34
- Portrait-only: `setPreferredOrientations([portraitUp, portraitDown])` in `main()`
- Notification channel `lifevault_reminders` created on first `NotificationService.initialize()`

### Signing

Release builds use a keystore defined in `android/key.properties` (excluded from VCS via `.gitignore`):

```properties
storePassword=<store_password>
keyPassword=<key_password>
keyAlias=lifevault
storeFile=lifevault-release.jks
```

`android/app/build.gradle` references these properties in the `signingConfigs.release` block:

```gradle
signingConfigs {
    release {
        keyAlias keystoreProperties['keyAlias']
        keyPassword keystoreProperties['keyPassword']
        storeFile file(keystoreProperties['storeFile'])
        storePassword keystoreProperties['storePassword']
    }
}
```

### GitHub Actions CI

`.github/workflows/build.yml` — triggers on push to `main`:

```yaml
name: Build AAB
on:
  push:
    branches: [main]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.22.x'
      - name: Install dependencies
        run: flutter pub get
      - name: Run tests
        run: flutter test
      - name: Decode keystore
        run: |
          echo "${{ secrets.KEYSTORE_BASE64 }}" | base64 -d > android/app/lifevault-release.jks
      - name: Write key.properties
        run: |
          echo "storePassword=${{ secrets.STORE_PASSWORD }}" > android/key.properties
          echo "keyPassword=${{ secrets.KEY_PASSWORD }}" >> android/key.properties
          echo "keyAlias=lifevault" >> android/key.properties
          echo "storeFile=lifevault-release.jks" >> android/key.properties
      - name: Build AAB
        run: flutter build appbundle --release
      - name: Upload AAB artifact
        uses: actions/upload-artifact@v4
        with:
          name: lifevault-release
          path: build/app/outputs/bundle/release/app-release.aab
```

CI secrets required: `KEYSTORE_BASE64`, `STORE_PASSWORD`, `KEY_PASSWORD`.

Signed APK can be generated with `flutter build apk --release` for direct device distribution.
