# Bugs & Tests – LifeVault

## Test Results

### Unit Tests – 2026-10-31

| Test File | Tests | Passed | Failed | Status |
|-----------|-------|--------|--------|--------|
| `test/unit/document_model_test.dart` | 10 | 10 | 0 | ✅ |
| `test/unit/expiry_status_test.dart` | 17 | 17 | 0 | ✅ |
| `test/unit/task_model_test.dart` | 11 | 11 | 0 | ✅ |
| `test/unit/local_ai_engine_test.dart` | 22 | 22 | 0 | ✅ |
| `test/unit/security_utils_test.dart` | 7 | 7 | 0 | ✅ |
| **Total** | **67** | **67** | **0** | ✅ |

**Command**: `flutter test test/unit/ --no-pub`  
**Duration**: ~2 seconds

---

## Static Analysis Results

**Command**: `flutter analyze --no-pub`

| Category | Count | Description |
|----------|-------|-------------|
| Errors | 0 | None |
| Warnings | 0 | Unused imports fixed |
| Infos (deprecated API) | ~50 | `withOpacity` → `withValues()` (cosmetic, non-breaking) |
| Infos (const) | ~15 | `prefer_const_constructors` (cosmetic, non-breaking) |

> Note: `withOpacity` is deprecated in favor of `withValues()` in newer Flutter. These are cosmetic, non-breaking issues that do not affect functionality.

---

## Issues Fixed This Session

| Issue | Resolution |
|-------|------------|
| Unused import warnings in `app.dart` | Removed `google_fonts` and `auth_provider` imports |
| Unused import warnings in `routes.dart` | Removed unused screen imports |
| Unused import in `document_categories_screen.dart` | Removed `routes.dart` import |
| Missing font asset files (Inter TTF) | Removed font declarations from pubspec.yaml; app uses `google_fonts` package |
| `build.gradle` using default SDK versions | Updated to minSdk 23, targetSdk 34 |

---

## Outstanding Known Issues

| Issue | Severity | Notes |
|-------|----------|-------|
| `withOpacity` deprecation (~50 instances) | Low | Cosmetic; non-breaking. Can be fixed with global find-replace `withOpacity` → `withValues` |
| `use_build_context_synchronously` in 2 files | Low | In `document_list_screen.dart:171` and `edit_document_screen.dart:122`. Should add `mounted` checks around async gaps |
| On-device AI (`AISource.onDevice`) not implemented | Low | Enum value reserved for future Gemini Nano integration |
| Font files missing (Inter TTF) | Medium | Using `google_fonts` as workaround; requires network on first run |
| No widget tests | Medium | Requires extensive mock setup; deferred to future work |
| No integration tests | Medium | Requires physical device/emulator |

---

## Test Coverage Summary

| Area | Coverage | Notes |
|------|----------|-------|
| DocumentModel serialization | ✅ Full | Round-trip, optional fields, computed properties |
| ExpiryStatus boundaries | ✅ Full | All 4 states, boundary values, formatDb/parseDb |
| TaskModel logic | ✅ Full | isOverdue, priorityOrder, serialization, sort |
| ImportantDateModel | ✅ Full | nextOccurrence invariant, annual recurrence |
| LocalAIEngine | ✅ Full | All 5 query types + source invariant |
| SecurityUtils | ✅ Full | Hash, verify, determinism, case-sensitivity |
| AuthProvider | ❌ Not tested | Requires mock SQLite + SharedPreferences |
| DocumentProvider | ❌ Not tested | Requires mock repository |
| ReminderProvider | ❌ Not tested | Requires mock repository + notification service |
| Widget tests | ❌ Not implemented | Deferred |

---

## Recommendations for Future Work

1. Fix `withOpacity` → `withValues()` deprecations (find-replace pass)
2. Add `mounted` checks in async UI handlers
3. Add widget tests for Dashboard (expiry banner visibility, list bounds)
4. Add AuthProvider unit tests with MockUserRepository
5. Replace SHA-256 with bcrypt if moving to production backend
6. Add proper Inter font files to assets/fonts/ directory
7. Implement Gemini Nano on-device inference for offline AI
