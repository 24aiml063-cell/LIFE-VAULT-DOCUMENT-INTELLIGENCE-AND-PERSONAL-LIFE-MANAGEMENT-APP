# Technical Decisions – LifeVault

## Architecture Decisions

### 1. State Management: Provider (ChangeNotifier)
**Decision**: Use `provider` package with `ChangeNotifier`.  
**Rationale**: The task specification explicitly called for Provider. It is simpler than Riverpod/Bloc, well-documented, and sufficient for this app's complexity level. All providers (AuthProvider, DocumentProvider, ReminderProvider, TaskProvider, ThemeProvider) follow a consistent CRUD pattern.  
**Trade-off**: Less code isolation than Riverpod; `context.watch` ties UI to provider lifecycle.

### 2. Database: sqflite (SQLite)
**Decision**: Use `sqflite` for structured local persistence.  
**Rationale**: Specified in requirements. Provides full SQL capability for complex queries (stats aggregation, filtering, sorting). Schemas for users, documents, reminders, tasks, important dates, and notes.  
**Trade-off**: More boilerplate than Drift/Floor (no code generation), but simpler to understand and debug.

### 3. Authentication: Local SHA-256 Hash
**Decision**: Passwords are hashed with SHA-256 via `crypto` package before storage.  
**Rationale**: No backend server; all auth is local. SHA-256 is simple to implement and prevents plain-text storage.  
**Trade-off**: Not salted — for production, bcrypt/Argon2 on a real backend would be required. Acceptable for academic/portfolio project scope.

### 4. AI: Gemini 1.5 Flash + Local Fallback
**Decision**: Three-tier AI: (1) consent check → (2) Gemini cloud if API key + network → (3) LocalAIEngine keyword matching.  
**Rationale**: Meets requirement 12.1-12.7. Cloud AI requires user consent (GDPR-aware). API key is injected at compile-time via `--dart-define` so no secrets are stored in code.  
**Trade-off**: No on-device Gemini Nano (requires specific hardware; not practical for emulator/CI testing). The `AISource.onDevice` enum value is reserved for future use.

### 5. Notifications: flutter_local_notifications
**Decision**: Use `flutter_local_notifications` with exact alarm scheduling.  
**Rationale**: Industry standard for Flutter local notifications. Supports boot receiver (reschedule after reboot) and exact alarm permission (Android 12+).  
**Trade-off**: `SCHEDULE_EXACT_ALARM` permission requires user approval on Android 12+.

### 6. File Storage: App Documents Directory
**Decision**: Documents copied to `getApplicationDocumentsDirectory()/lifevault_docs/` on upload.  
**Rationale**: Files in the app documents directory persist across app updates and are accessible without storage permissions on modern Android.  
**Trade-off**: Not backed up to cloud; device-local only.

### 7. Navigation: Named Routes with onGenerateRoute
**Decision**: Named routes with `PageRouteBuilder` fade transitions.  
**Rationale**: Allows deep-link routing from notification taps via global `AppRoutes.navigatorKey`. Simple, Flutter-native approach without additional routing packages.  
**Trade-off**: No type-safe route arguments (uses `settings.arguments as Type`).

### 8. UI Font: Google Fonts (Inter) via Package
**Decision**: Use `google_fonts` package instead of bundled `.ttf` files.  
**Rationale**: The Inter font files were not present in the repository. `google_fonts` downloads and caches fonts at runtime, avoiding the need to bundle large TTF files.  
**Trade-off**: Requires network on first run for font download; cached thereafter.

### 9. Theme: Material Design 3
**Decision**: Light + dark theme using MD3 color scheme with custom brand colors.  
**Rationale**: Material 3 provides modern, accessible UI components. `ThemeProvider` persists theme choice in SharedPreferences.

### 10. Testing: flutter_test + mockito
**Decision**: Unit tests for models, utilities, and the local AI engine.  
**Rationale**: Tests cover serialization round-trips, boundary conditions (expiry status), security (password hashing), and AI response invariants. These are the most valuable tests for this app's logic.  
**Trade-off**: No widget tests (would require additional mock setup for SQLite providers); integration tests require a device.
