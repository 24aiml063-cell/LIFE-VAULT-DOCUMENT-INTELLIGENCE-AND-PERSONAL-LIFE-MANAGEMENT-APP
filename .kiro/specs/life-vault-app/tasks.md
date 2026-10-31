# Implementation Plan: LifeVault Flutter App

## Overview

Implement the LifeVault Flutter app for Android by filling in all stub screens, widgets, and services following the feature-based modular architecture (UI → Provider → Service → Repository → SQLite). The database, constants, models, providers, repositories, and notification/storage services are already scaffolded; the work below focuses on completing every empty screen, adding the AI service, wiring everything together, and adding tests and CI/CD.

All code is Dart / Flutter.

---

## Tasks

- [ ] 1. Verify and complete project foundation
  - [~] 1.1 Audit pubspec.yaml and add any missing dependencies
    - Confirm `sqflite`, `provider`, `google_generative_ai`, `flutter_local_notifications`, `timezone`, `image_picker`, `file_picker`, `flutter_image_compress`, `permission_handler`, `shared_preferences`, `crypto`, `path_provider`, `intl`, `flutter_pdfview`, `open_file`, `shimmer`, `google_fonts`, `uuid`, `mockito`, `build_runner` are all present with pinned versions
    - Add `fast_check` (or equivalent property-based testing package) to `dev_dependencies`
    - _Requirements: 14.1, 18.1_

  - [~] 1.2 Complete `lib/core/constants/app_constants.dart`
    - Verify all SharedPreferences keys, channel IDs, category lists, and threshold constants are defined
    - _Requirements: 15.5, 17.3_

  - [~] 1.3 Implement `lib/core/utils/date_utils.dart`
    - Define `ExpiryStatus` enum (`active`, `expiringSoon`, `expired`, `noExpiry`)
    - Implement `DateUtils.expiryStatus(DateTime? expiry)` boundary logic: null → noExpiry, days < 0 → expired, 0–30 → expiringSoon, > 30 → active
    - Implement `DateUtils.daysUntil(DateTime)`, `formatDb(DateTime)`, `parseDb(String?)`, `formatDisplay(DateTime)`, `formatDateOnly(DateTime)`
    - _Requirements: 6.1, 18.2_

  - [~] 1.4 Implement `lib/core/utils/security_utils.dart`
    - Implement `SecurityUtils.hashPassword(String password)` using SHA-256 via `crypto`
    - Implement `SecurityUtils.verifyPassword(String plain, String hash)`
    - Ensure no plain-text password is ever returned or logged
    - _Requirements: 1.1, 16.5_

  - [~] 1.5 Implement `lib/core/utils/ui_utils.dart`
    - Implement `UiUtils.showSnackBar(BuildContext, String message, {bool isError})`
    - Implement `UiUtils.showConfirmDialog(BuildContext, {title, content})` returning `Future<bool>`
    - Implement `UiUtils.categoryIcon(String category)` and `UiUtils.categoryColor(String category)` covering all 7 document categories
    - _Requirements: 4.5, 5.3, 9.4_

  - [~] 1.6 Complete `lib/app/routes.dart` and `lib/app/app.dart`
    - Confirm all named routes are wired in `onGenerateRoute` including `DocumentListScreen` and `ReminderDashboardScreen` at the correct indices
    - Add `navigatorKey` to `MaterialApp` for deep-link routing from notification taps
    - Wire `navigatorKey` into `NotificationService._onNotificationTap`
    - _Requirements: 13.4, 17.2_

- [ ] 2. Complete the ReminderProvider
  - [~] 2.1 Implement `lib/providers/reminder_provider.dart`
    - Implement `loadReminders(int userId)`, `addReminder()`, `updateReminder()`, `markCompleted()`, `deleteReminder()`
    - On `addReminder`: persist to DB via `ReminderRepository`, then call `NotificationService.scheduleReminder()`
    - On `markCompleted`: update DB, then call `NotificationService.cancelReminder(id)`
    - On `updateReminder` when `remindAt` changes: cancel old notification, schedule new one
    - On `deleteReminder`: delete from DB, then cancel notification
    - Expose `upcoming` (future + not completed), `history` (past or completed), `upcomingFive` (first 5 of upcoming)
    - _Requirements: 7.1, 7.2, 7.3, 7.4, 7.5, 7.6_

  - [ ]* 2.2 Write property test for reminder scheduling side effects
    - **Property 14: Reminder scheduling side effect**
    - **Validates: Requirements 7.1, 7.3**

  - [ ]* 2.3 Write property test for past-reminder validation
    - **Property 15: Past reminder validation rejects scheduling**
    - **Validates: Requirements 7.8**

- [ ] 3. Implement AIService and LocalAIEngine
  - [~] 3.1 Create `lib/services/ai_service.dart` with `AISource` enum and `AIResponse` / `AIContext` classes
    - Define `enum AISource { cloud, onDevice, local }`
    - Define `AIContext` with `documents`, `reminders`, `tasks` lists
    - Define `AIResponse` with `answer` and `source` fields; `source` must never be null
    - _Requirements: 12.5, 19.1_

  - [~] 3.2 Implement `LocalAIEngine` inside `ai_service.dart`
    - Match keyword/regex patterns: "how many documents", "expiring soon", "expired", "pending tasks", "upcoming reminders", "document named X"
    - Every response sets `source = AISource.local`
    - _Requirements: 12.2, 18.5_

  - [~] 3.3 Implement `AIService.query()` with consent check and Gemini cloud integration
    - Step 1: check `ai_consent_given` in SharedPreferences; if absent return a consent-required sentinel
    - Step 2: check network + API key (`String.fromEnvironment('GEMINI_API_KEY')`); if available call `gemini-1.5-flash` with serialized `AIContext` prefix (no sensitive file contents)
    - Step 3: on any Gemini error/timeout fall back to `LocalAIEngine`
    - _Requirements: 12.1, 12.4, 12.6, 12.7_

  - [ ]* 3.4 Write property test for AI response source declaration
    - **Property 19: AI response source is always declared**
    - **Validates: Requirements 12.5**

- [ ] 4. Implement Authentication screens
  - [~] 4.1 Implement `SplashScreen`
    - Show app logo/name for ~1.5 s, then call `AuthProvider._checkExistingSession()` result
    - Navigate to `/onboarding` if `onboarding_done` pref is absent, `/login` if unauthenticated, `/home` if authenticated
    - _Requirements: 1.7, 1.9_

  - [~] 4.2 Implement `OnboardingScreen`
    - 3-page `PageView` introducing LifeVault features (document vault, reminders, AI assistant)
    - "Get Started" button sets `onboarding_done` pref and navigates to `/login`
    - _Requirements: 1.9_

  - [~] 4.3 Implement `LoginScreen`
    - `Form` with email `TextFormField` and password `TextFormField` (obscured)
    - On submit: call `AuthProvider.login()`; on success navigate to `/home`; on failure display `errorMessage` via SnackBar
    - Display specific errors: "No account found with this email." and "Incorrect password."
    - Link to `/register`
    - _Requirements: 1.4, 1.5, 1.6_

  - [~] 4.4 Implement `RegisterScreen`
    - `Form` with name, email, password (min 8 chars — validated client-side), optional phone
    - On submit: call `AuthProvider.register()`; on success navigate to `/home`
    - Display "An account with this email already exists." error if returned
    - _Requirements: 1.1, 1.2, 1.3_

- [ ] 5. Implement MainNavigation and core navigation shell
  - [~] 5.1 Implement `lib/core/widgets/main_navigation.dart`
    - `IndexedStack` with 5 tabs: Dashboard, Documents, Reminders, AI Assistant, Profile
    - `NavigationBar` (MD3) with icons and labels for each tab
    - In `initState`: call `Future.wait([documentProvider.loadDocuments, reminderProvider.loadReminders, taskProvider.loadAll])` using the current user ID from `AuthProvider`
    - _Requirements: 14.3, 15.4_

- [ ] 6. Implement shared reusable widgets
  - [~] 6.1 Implement `ExpiryStatusBadge` in `lib/core/widgets/`
    - Colored `Chip` widget: amber/orange for `expiringSoon`, red for `expired`, green for `active`, grey for `noExpiry`
    - Accepts `ExpiryStatus` and optional `daysUntilExpiry` label
    - _Requirements: 6.2, 6.3_

  - [~] 6.2 Implement `DocumentListTile` in `lib/core/widgets/`
    - Leading: category icon with color from `UiUtils.categoryIcon/categoryColor`
    - Title: document name; Subtitle: category + expiry text
    - Trailing: `ExpiryStatusBadge`
    - Tappable → navigates to `/document-detail` with document as argument
    - _Requirements: 4.8, 5.3_

  - [ ] 6.3 Implement `ReminderCard` in `lib/core/widgets/`
    - Shows title, `remindAt` formatted date/time, document link if present
    - Overdue visual indicator (red accent) when `isPast && !isCompleted`
    - Complete and delete actions
    - _Requirements: 7.6, 7.7_

  - [ ] 6.4 Implement `StatsRow` in `lib/core/widgets/`
    - Row of 4 `Card` widgets: Total, Active, Expiring Soon, Expired
    - Data sourced from `DocumentProvider.stats`
    - _Requirements: 3.1_

  - [ ] 6.5 Implement `ExpiryWarningBanner` in `lib/core/widgets/`
    - Visible only when `DocumentProvider.stats['expiring_soon']! > 0`
    - Amber banner with count text; taps navigate to filtered document list
    - _Requirements: 3.5, 3.6_

  - [ ] 6.6 Implement `TagInputField` and `FileAttachmentCard` in `lib/core/widgets/`
    - `TagInputField`: chips input that splits on comma/enter, shows `FilterChip` per tag, supports delete
    - `FileAttachmentCard`: shows attached filename + type icon; buttons to pick PDF (`file_picker`) or image (`image_picker`); shows remove button
    - _Requirements: 4.2, 4.9_

  - [ ] 6.7 Implement `ChatBubble` in `lib/core/widgets/`
    - User bubble (right-aligned, primary color) and AI bubble (left-aligned, surface color)
    - AI bubble includes a small source badge (`Cloud AI`, `On-Device AI`, `Local`)
    - _Requirements: 12.5_

- [ ] 7. Implement Dashboard screen
  - [ ] 7.1 Implement `lib/features/dashboard/screens/dashboard_screen.dart`
    - `Scaffold` with greeting `AppBar` (user initials avatar → `/profile`)
    - `SingleChildScrollView` containing:
      - `ExpiryWarningBanner` (conditional)
      - `StatsRow`
      - "Recent Documents" section: `ListView` of up to 5 `DocumentListTile` from `DocumentProvider.recentDocuments`
      - "Upcoming Reminders" section: `ListView` of up to 5 `ReminderCard` from `ReminderProvider.upcomingFive`
      - `QuickActions` row: Add Document, View All, Add Reminder, View Reminders
    - Use `FutureBuilder` / `Consumer` to show shimmer loading state while providers load
    - _Requirements: 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 14.5_

  - [ ]* 7.2 Write widget test for Dashboard list length bounds
    - **Property 12: Dashboard list length bounds**
    - **Validates: Requirements 3.2, 3.3**

  - [ ]* 7.3 Write widget test for expiry warning banner visibility
    - **Property 13: Expiry warning banner visibility**
    - **Validates: Requirements 3.5, 3.6**

- [ ] 8. Implement Document screens
  - [ ] 8.1 Implement `DocumentListScreen`
    - `AppBar` with `SearchBar` (`TextField`, real-time filter via `DocumentProvider.setSearchQuery`)
    - Horizontal scrollable `FilterChip` row: "All" + 7 categories; tap calls `DocumentProvider.setCategory`
    - `PopupMenuButton` for sort: Date Added, Name, Expiry Date; calls `DocumentProvider.setSortBy`
    - `ListView.builder` with `DocumentListTile`; FAB → `/add-document`
    - Button to navigate to `/document-categories`
    - Empty state widget when list is empty
    - _Requirements: 4.6, 4.7, 5.2, 11.1, 11.2_

  - [ ] 8.2 Implement `DocumentCategoriesScreen`
    - Grid of 7 category cards; each shows category icon, color, name, and document count from `DocumentProvider`
    - Tap → navigates to `DocumentListScreen` pre-filtered to that category
    - _Requirements: 5.1, 5.2, 5.3_

  - [ ] 8.3 Implement `AddDocumentScreen`
    - `Form` with: name (required), category `DropdownButtonFormField`, description, issue date picker, expiry date picker, `TagInputField`, `FileAttachmentCard`
    - On save: call `DocumentStorageService` to copy/compress file, then `DocumentProvider.addDocument`; on success pop and show SnackBar
    - If expiry date set: prompt user to create a 30-day-before reminder via `AlertDialog`
    - _Requirements: 4.1, 4.2, 13.2_

  - [ ] 8.4 Implement `EditDocumentScreen`
    - Pre-populate all fields from the passed `DocumentModel`
    - On save: call `DocumentProvider.updateDocument`; handle file replacement via `DocumentStorageService`
    - _Requirements: 4.3_

  - [ ] 8.5 Implement `DocumentDetailScreen`
    - Sections: large `ExpiryStatusBadge`, info rows (name, category, issue/expiry dates), tags `Wrap`, description, file viewer
    - File viewer: `FlutterPdfView` for PDF, `InteractiveViewer > Image.file` for images
    - AppBar actions: Edit (→ `/edit-document`) and Delete (confirmation dialog → `DocumentProvider.deleteDocument` + `DocumentStorageService.deleteFile`)
    - _Requirements: 4.4, 4.5, 4.8, 4.9, 16.4, 16.6_

- [ ] 9. Implement Reminder screens
  - [ ] 9.1 Implement `ReminderDashboardScreen`
    - `DefaultTabController` with "Upcoming" and "History" tabs
    - Upcoming tab: `ListView` of `ReminderCard` from `ReminderProvider.upcoming`; overdue items visually marked
    - History tab: `ListView` of completed/past reminders
    - FAB → `/add-reminder`
    - _Requirements: 7.6, 7.7_

  - [ ] 9.2 Implement `AddReminderScreen`
    - `Form` with: title (required), notes, date+time picker (`remindAt`), reminder type, optional document link dropdown
    - Validate `remindAt` is in the future; show error if not
    - On save: call `ReminderProvider.addReminder`
    - `initialArgs` map can pre-fill fields when launched from document expiry suggestion
    - _Requirements: 7.1, 7.8, 7.9_

- [ ] 10. Implement Life Manager screens
  - [ ] 10.1 Implement `LifeManagerScreen`
    - `DefaultTabController` with 3 tabs: Tasks, Important Dates, Notes
    - Each tab body is the corresponding sub-screen widget
    - _Requirements: 8.1, 9.1, 10.1_

  - [ ] 10.2 Implement `TaskManagementScreen`
    - `FilterChip` row: All, Pending, Completed
    - `ListView.builder` sorted by priority then deadline (via `TaskProvider.pendingTasks` / all tasks)
    - Overdue tasks shown with red indicator
    - Checkbox to toggle completion via `TaskProvider.toggleTask`
    - Swipe-to-delete with confirmation; FAB to add task (inline `BottomSheet` or dialog)
    - _Requirements: 8.1, 8.2, 8.3, 8.4, 8.5, 8.6_

  - [ ] 10.3 Implement `ImportantDatesScreen`
    - `ListView` sorted by `daysUntilNext` ascending (via `TaskProvider.importantDates`)
    - Each item shows title, type, date, days-until counter
    - FAB → inline dialog/sheet to add; swipe/long-press to delete with confirmation dialog
    - _Requirements: 9.1, 9.2, 9.3, 9.4_

  - [ ] 10.4 Implement `NotesScreen`
    - `SearchBar` + `ListView.builder` sorted by `updatedAt` descending
    - Tap note → expand/edit in-place or navigate to edit sheet
    - FAB → add note; long-press → delete with confirmation
    - _Requirements: 10.1, 10.2, 10.3, 10.4_

- [ ] 11. Implement AI Assistant screen
  - [ ] 11.1 Implement `AiAssistantScreen`
    - Chat UI: `ListView` of `ChatBubble` widgets; `ChatInputBar` (TextField + send `IconButton`)
    - On send: build `AIContext` from current provider state, call `AIService.query()`
    - If consent not given: show `AlertDialog` explaining data sent to Google; on accept set `ai_consent_given` pref
    - Show typing indicator while awaiting response
    - `AppBar` subtitle shows current source ("Powered by Cloud AI / Local")
    - _Requirements: 12.1, 12.2, 12.4, 12.5, 12.6, 12.7_

- [ ] 12. Implement Profile screens
  - [ ] 12.1 Implement `ProfileScreen`
    - Header: avatar (`Image.file` if photo set, else initials circle), name, email
    - `ListTile` items: Edit Profile, Settings, About, Logout (red)
    - Shows account creation date and app version from `AppConstants`
    - Logout calls `AuthProvider.logout()` then clears provider state and navigates to `/login`
    - _Requirements: 2.1, 2.5, 1.8_

  - [ ] 12.2 Implement `EditProfileScreen`
    - Pre-fill form: name (required), phone, address, profile photo picker
    - Photo picker: `ImagePicker.pickImage()` → `DocumentStorageService.saveCompressedImage()`
    - On save: call `AuthProvider.updateProfile(updatedUser)`
    - Validate name is non-empty
    - _Requirements: 2.2, 2.3, 2.4_

  - [ ] 12.3 Implement `SettingsScreen`
    - Theme toggle (`ThemeProvider.toggleTheme()`) with `SwitchListTile`
    - AI consent toggle (reads/writes `ai_consent_given` pref)
    - Notifications enabled toggle
    - Reminder default days-before setting
    - _Requirements: 15.2_

  - [ ] 12.4 Implement `AboutScreen`
    - App name, version, description, acknowledgements
    - Syllabus unit coverage summary (static text)
    - _Requirements: 19.1_

- [ ] 13. Configure Android manifest and build
  - [ ] 13.1 Update `android/app/src/main/AndroidManifest.xml`
    - Add permissions: `INTERNET`, `POST_NOTIFICATIONS`, `READ_MEDIA_IMAGES` (API 33+), `READ_EXTERNAL_STORAGE`, `CAMERA`, `SCHEDULE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED`
    - Set `android:screenOrientation="portrait"` on `MainActivity`
    - Add `FlutterLocalNotificationsPlugin` receiver/service entries if needed by the plugin version
    - _Requirements: 16.3, 17.1, 17.2, 17.3_

  - [ ] 13.2 Configure `android/app/build.gradle` for release signing and minSdk
    - Set `minSdkVersion 23`, `targetSdkVersion 34`
    - Add `signingConfigs.release` block reading from `android/key.properties`
    - Reference signing config in `buildTypes.release`
    - _Requirements: 17.1, 17.4_

- [ ] 14. Checkpoint — wire everything together
  - Ensure `main.dart` initializes timezone, database, and `NotificationService` before `runApp`
  - Verify `MainNavigation.initState` runs `Future.wait` for all three providers
  - Confirm all routes in `AppRoutes` resolve to the correct screen widgets
  - Ensure all providers are registered in `MultiProvider` in `main.dart`
  - Ensure all tests pass, ask the user if questions arise.

- [ ] 15. Write unit tests for models and utilities
  - [ ] 15.1 Write `test/unit/document_model_test.dart`
    - Example tests: `toMap` / `fromMap` for all optional field combinations; computed properties (`tagList`, `hasFile`, `expiryStatus`)
    - _Requirements: 18.1_

  - [ ]* 15.2 Write property test for DocumentModel round-trip serialization
    - **Property 1: DocumentModel serialization round-trip**
    - Tag: `// Feature: life-vault-app, Property 1`
    - Use arbitraries for all fields; assert `fromMap(toMap())` equals original field-for-field
    - **Validates: Requirements 18.1**

  - [ ] 15.3 Write `test/unit/expiry_status_test.dart`
    - Example tests: null expiry → noExpiry; yesterday → expired; today → expiringSoon; 30 days out → expiringSoon; 31 days out → active
    - _Requirements: 18.2_

  - [ ]* 15.4 Write property test for expiry status boundary correctness
    - **Property 2: Expiry status classification exhaustiveness and boundary correctness**
    - Tag: `// Feature: life-vault-app, Property 2`
    - For random `DateTime?` inputs, assert exactly one status is returned and boundaries match design spec
    - **Validates: Requirements 6.1, 18.2**

  - [ ] 15.5 Write `test/unit/task_model_test.dart`
    - Test `isOverdue`: deadline in past + not completed → true; completed task → always false; no deadline → false
    - Test `priorityOrder` for all three priority values
    - _Requirements: 8.4_

  - [ ]* 15.6 Write property test for task sort order
    - **Property 16: Task sort order**
    - Tag: `// Feature: life-vault-app, Property 16`
    - For random lists of `TaskModel`, after sorting: all High before Medium before Low; within same priority, earlier deadline first; completed after pending
    - **Validates: Requirements 8.3**

  - [ ]* 15.7 Write property test for task overdue flag
    - **Property 17: Task overdue flag**
    - Tag: `// Feature: life-vault-app, Property 17`
    - For any `TaskModel` where deadline < now and not completed → `isOverdue == true`; completed → always false
    - **Validates: Requirements 8.4**

  - [ ] 15.8 Write `test/unit/important_date_test.dart`
    - Test `nextOccurrence` is never in the past for arbitrary stored dates
    - Test annual recurrence advances year correctly
    - _Requirements: 9.1, 9.3_

  - [ ]* 15.9 Write property test for important date next-occurrence invariant
    - **Property 18: Important date next-occurrence invariant**
    - Tag: `// Feature: life-vault-app, Property 18`
    - For any `ImportantDateModel`, assert `nextOccurrence >= DateTime.now()` (date-only comparison)
    - **Validates: Requirements 9.1**

- [ ] 16. Write unit tests for AuthProvider
  - [ ] 16.1 Write `test/unit/auth_provider_test.dart` with mock `UserRepository`
    - Generate mocks with `mockito`/`build_runner`: `MockUserRepository`
    - Test registration creates hashed user record; hash ≠ plain password
    - Test duplicate email returns false with correct error message
    - Test password < 8 chars is blocked client-side (validator test)
    - Test login with unknown email returns false with "No account found with this email."
    - Test login with wrong password returns false with "Incorrect password."
    - Test successful login sets `isAuthenticated = true` and saves userId to SharedPreferences
    - Test logout clears SharedPreferences and sets `isAuthenticated = false`
    - _Requirements: 18.3_

  - [ ]* 16.2 Write property test for registration persists hashed credentials
    - **Property 3: Registration persists hashed credentials**
    - Tag: `// Feature: life-vault-app, Property 3`
    - **Validates: Requirements 1.1**

  - [ ]* 16.3 Write property test for password length validation
    - **Property 4: Password length validation rejects short passwords**
    - Tag: `// Feature: life-vault-app, Property 4`
    - **Validates: Requirements 1.3**

  - [ ]* 16.4 Write property test for login-logout session round-trip
    - **Property 5: Login-logout session round-trip**
    - Tag: `// Feature: life-vault-app, Property 5`
    - **Validates: Requirements 1.4, 1.8**

  - [ ]* 16.5 Write property test for session persistence across provider re-initialization
    - **Property 6: Session persistence across provider re-initialization**
    - Tag: `// Feature: life-vault-app, Property 6`
    - **Validates: Requirements 1.7**

  - [ ]* 16.6 Write property test for profile update round-trip
    - **Property 7: Profile update round-trip**
    - Tag: `// Feature: life-vault-app, Property 7`
    - **Validates: Requirements 2.2, 2.4**

- [ ] 17. Write unit tests for DocumentProvider and repositories
  - [ ] 17.1 Write `test/unit/document_provider_test.dart` with mock `DocumentRepository`
    - Test `addDocument` adds to in-memory list and calls repo
    - Test `deleteDocument` removes from in-memory list
    - Test `setSearchQuery` filters correctly (case-insensitive, across name/category/tags/description)
    - Test clearing query restores full list
    - Test `setSortBy('name')` produces alphabetical order
    - Test `setSortBy('expiry')` places null-expiry documents last
    - _Requirements: 18.3_

  - [ ]* 17.2 Write property test for document persistence round-trip
    - **Property 8: Document persistence round-trip**
    - Tag: `// Feature: life-vault-app, Property 8`
    - **Validates: Requirements 4.1, 4.3**

  - [ ]* 17.3 Write property test for soft delete removes from active list
    - **Property 9: Soft delete removes document from active list**
    - Tag: `// Feature: life-vault-app, Property 9`
    - **Validates: Requirements 4.4**

  - [ ]* 17.4 Write property test for filter correctness
    - **Property 10: Filter correctness**
    - Tag: `// Feature: life-vault-app, Property 10`
    - **Validates: Requirements 4.6, 11.1, 11.2**

  - [ ]* 17.5 Write property test for sort order invariant
    - **Property 11: Sort order invariant**
    - Tag: `// Feature: life-vault-app, Property 11`
    - **Validates: Requirements 4.7**

- [ ] 18. Write unit tests for ReminderProvider and AIService
  - [ ] 18.1 Write `test/unit/reminder_provider_test.dart` with mock `ReminderRepository` and `NotificationService`
    - Test `addReminder` calls `NotificationService.scheduleReminder` once for a future reminder
    - Test `markCompleted` calls `NotificationService.cancelReminder` once
    - Test past `remindAt` is rejected with validation error and no DB insert
    - _Requirements: 18.3_

  - [ ] 18.2 Write `test/unit/local_ai_engine_test.dart`
    - Test keyword "how many documents" returns count from context
    - Test "expiring soon" returns expiring document list
    - Test "expired" returns expired document list
    - Test "pending tasks" returns pending task count/list
    - Test "upcoming reminders" returns upcoming reminder list
    - All responses have `source == AISource.local`
    - _Requirements: 18.5_

  - [ ] 18.3 Write `test/unit/ai_service_test.dart`
    - Test that every possible code path (cloud, onDevice, local, no-consent) returns an `AIResponse` with a non-null `source`
    - _Requirements: 12.5_

  - [ ]* 18.4 Write property test for AI response source declaration
    - **Property 19: AI response source is always declared**
    - Tag: `// Feature: life-vault-app, Property 19`
    - **Validates: Requirements 12.5**

- [ ] 19. Write widget tests for Dashboard
  - [ ] 19.1 Write `test/widget/dashboard_screen_test.dart`
    - Set up mock `DocumentProvider` and `ReminderProvider` in `MultiProvider`
    - Test with 0 expiring docs: `ExpiryWarningBanner` is absent from widget tree
    - Test with ≥1 expiring docs: `ExpiryWarningBanner` is present
    - Test recent documents list renders ≤ 5 items regardless of provider list length
    - Test upcoming reminders list renders ≤ 5 items
    - _Requirements: 18.4_

- [ ] 20. Final checkpoint — all tests pass
  - Run `flutter test --run` and confirm all unit and widget tests pass
  - Verify no analyzer warnings: run `flutter analyze`
  - Ensure all tests pass, ask the user if questions arise.

- [ ] 21. Set up GitHub Actions CI/CD
  - [ ] 21.1 Create `.github/workflows/build.yml`
    - Trigger on push to `main`
    - Steps: `actions/checkout@v4`, `subosito/flutter-action@v2` (flutter 3.22.x), `flutter pub get`, `flutter test`, decode keystore from `KEYSTORE_BASE64` secret, write `android/key.properties`, `flutter build appbundle --release`, upload AAB as artifact
    - _Requirements: 17.5, 20.5_

  - [ ] 21.2 Configure `android/key.properties` placeholder and `.gitignore`
    - Add `android/key.properties` to `.gitignore`
    - Document required CI secrets in README: `KEYSTORE_BASE64`, `STORE_PASSWORD`, `KEY_PASSWORD`
    - _Requirements: 17.4_

- [ ] 22. Create project documentation
  - [ ] 22.1 Create `README.md`
    - Setup instructions, dependency list, run commands (`flutter pub get`, `flutter run`), build commands (`flutter build apk --release`, `flutter build appbundle --release`), environment variable instructions for `GEMINI_API_KEY`
    - _Requirements: 19.1_

  - [ ] 22.2 Create `DEVELOPMENT_PROGRESS.md`
    - Phases 0–8 with completion status
    - _Requirements: 19.2_

  - [ ] 22.3 Create `TECHNICAL_DECISIONS.md`
    - Architecture choices (Provider vs Riverpod, sqflite vs Drift, local auth model), package selections with rationale, trade-offs
    - _Requirements: 19.3_

  - [ ] 22.4 Create `BUGS_AND_TESTS.md`
    - Known issues, test results placeholder, test coverage summary
    - _Requirements: 19.4_

  - [ ] 22.5 Create `SYLLABUS_MAPPING.md`
    - Table mapping each of the 5 academic units to specific files and features in the codebase
    - _Requirements: 19.5, 20.1, 20.2, 20.3, 20.4, 20.5_

---

## Notes

- Tasks marked with `*` are optional and can be skipped for a faster MVP build
- Each task references specific requirements for traceability
- The database, models, providers, repositories, and notification/storage services are already scaffolded — tasks focus on completing empty screens, widgets, and the AI service
- Property tests validate universal correctness invariants; unit tests cover specific examples and edge cases — both are complementary
- Checkpoints ensure incremental validation at natural phase boundaries
