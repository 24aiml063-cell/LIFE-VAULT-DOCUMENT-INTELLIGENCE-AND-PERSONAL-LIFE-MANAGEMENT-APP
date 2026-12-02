// test/unit/ai_service_test.dart
//
// Unit tests for AIService and LocalAIEngine — Requirements 12.5
//
// Verifies that every code path through AIService.query() and LocalAIEngine.query()
// returns an AIResponse whose [source] field is never null, and whose [answer]
// field is always non-empty.
//
// Code paths covered:
//   1. No-consent path  → consent-required sentinel (source = AISource.local)
//   2. Local fallback   → no API key in test env  (source = AISource.local)
//   3. LocalAIEngine    → called directly         (source = AISource.local)
//
// The cloud (AISource.cloud) and on-device (AISource.onDevice) paths require
// a live Gemini API key and network/device support and are therefore not tested
// in this unit test suite. However, the AISource enum values are verified to
// exist so the compiler catches any future regressions.

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:life_vault/services/ai_service.dart';
import 'package:life_vault/models/document_model.dart';
import 'package:life_vault/models/reminder_model.dart';
import 'package:life_vault/models/task_model.dart';
import 'package:life_vault/core/constants/app_constants.dart';

// ─── Helpers ─────────────────────────────────────────────────────────────────

/// Returns an empty [AIContext] (no documents, reminders, or tasks).
AIContext _emptyContext() =>
    const AIContext(documents: [], reminders: [], tasks: []);

/// Returns a non-trivial [AIContext] with a few records to exercise matching.
AIContext _richContext() {
  final now = DateTime.now();
  return AIContext(
    documents: [
      DocumentModel(
        userId: 1,
        name: 'Passport',
        category: 'Identity Documents',
        expiryDate: now.add(const Duration(days: 15)),
        dateAdded: DateTime(2024, 1, 1),
      ),
      DocumentModel(
        userId: 1,
        name: 'Old Visa',
        category: 'Identity Documents',
        expiryDate: now.subtract(const Duration(days: 5)),
        dateAdded: DateTime(2023, 6, 1),
      ),
    ],
    reminders: [
      ReminderModel(
        userId: 1,
        title: 'Doctor Appointment',
        remindAt: now.add(const Duration(days: 3)),
        isCompleted: false,
      ),
    ],
    tasks: [
      TaskModel(
        userId: 1,
        title: 'Renew Passport',
        isCompleted: false,
        priority: 'High',
      ),
    ],
  );
}

// ─── Tests ───────────────────────────────────────────────────────────────────

void main() {
  // Flutter binding must be initialised for SharedPreferences mock to work.
  TestWidgetsFlutterBinding.ensureInitialized();

  // ── AISource enum existence ──────────────────────────────────────────────
  // These compile-time checks confirm all three enum values exist.
  // If a value is accidentally removed the test file itself will not compile.

  group('AISource enum — all values are defined', () {
    test('AISource.cloud exists', () {
      const source = AISource.cloud;
      expect(source, isNotNull);
    });

    test('AISource.onDevice exists', () {
      const source = AISource.onDevice;
      expect(source, isNotNull);
    });

    test('AISource.local exists', () {
      const source = AISource.local;
      expect(source, isNotNull);
    });

    test('AISource has exactly 3 values', () {
      expect(AISource.values.length, 3);
    });
  });

  // ── AIResponse invariants ────────────────────────────────────────────────

  group('AIResponse — source is never null and answer is non-empty', () {
    test('AIResponse constructed with cloud source has non-null source', () {
      const response = AIResponse(answer: 'Cloud answer', source: AISource.cloud);
      expect(response.source, isNotNull);
      expect(response.answer, isNotEmpty);
    });

    test('AIResponse constructed with onDevice source has non-null source', () {
      const response = AIResponse(answer: 'On-device answer', source: AISource.onDevice);
      expect(response.source, isNotNull);
      expect(response.answer, isNotEmpty);
    });

    test('AIResponse constructed with local source has non-null source', () {
      const response = AIResponse(answer: 'Local answer', source: AISource.local);
      expect(response.source, isNotNull);
      expect(response.answer, isNotEmpty);
    });

    test('consent-required sentinel AIResponse has non-null source', () {
      // This is the exact sentinel returned by AIService when consent is absent.
      const sentinel = AIResponse(
        answer: '__CONSENT_REQUIRED__',
        source: AISource.local,
      );
      expect(sentinel.source, isNotNull);
      expect(sentinel.answer, isNotEmpty);
    });
  });

  // ── LocalAIEngine — source is always AISource.local ─────────────────────

  group('LocalAIEngine — every response has source == AISource.local', () {
    final engine = LocalAIEngine();

    // One test per recognised keyword branch + the default fallback.

    test('document count query → source is local, answer non-empty', () {
      final r = engine.query('how many documents do I have?', _emptyContext());
      expect(r.source, AISource.local);
      expect(r.answer, isNotEmpty);
    });

    test('expiring soon query → source is local, answer non-empty', () {
      final r = engine.query('expiring soon', _emptyContext());
      expect(r.source, AISource.local);
      expect(r.answer, isNotEmpty);
    });

    test('expired query → source is local, answer non-empty', () {
      final r = engine.query('show expired documents', _emptyContext());
      expect(r.source, AISource.local);
      expect(r.answer, isNotEmpty);
    });

    test('pending tasks query → source is local, answer non-empty', () {
      final r = engine.query('pending tasks', _emptyContext());
      expect(r.source, AISource.local);
      expect(r.answer, isNotEmpty);
    });

    test('upcoming reminders query → source is local, answer non-empty', () {
      final r = engine.query('upcoming reminders', _emptyContext());
      expect(r.source, AISource.local);
      expect(r.answer, isNotEmpty);
    });

    test('document named query → source is local, answer non-empty', () {
      final r = engine.query('find document named Passport', _richContext());
      expect(r.source, AISource.local);
      expect(r.answer, isNotEmpty);
    });

    test('default fallback (unknown query) → source is local, answer non-empty', () {
      final r = engine.query('what is the weather today?', _emptyContext());
      expect(r.source, AISource.local);
      expect(r.answer, isNotEmpty);
    });

    test('empty string query → source is local, answer non-empty', () {
      final r = engine.query('', _emptyContext());
      expect(r.source, AISource.local);
      expect(r.answer, isNotEmpty);
    });

    test('every keyword branch with rich context → source is local', () {
      final ctx = _richContext();
      final queries = [
        'how many documents',
        'expiring soon',
        'expired',
        'pending tasks',
        'upcoming reminders',
        'find document named Passport',
        'completely unrecognised query xyz',
      ];
      for (final q in queries) {
        final r = engine.query(q, ctx);
        expect(r.source, AISource.local,
            reason: 'source must be local for query: "$q"');
        expect(r.answer, isNotEmpty,
            reason: 'answer must not be empty for query: "$q"');
      }
    });
  });

  // ── AIService.query — no-consent path ────────────────────────────────────

  group('AIService.query — no-consent path returns AIResponse with non-null source', () {
    setUp(() {
      // Clear SharedPreferences so consent is absent (defaults to false).
      SharedPreferences.setMockInitialValues({});
    });

    test('without consent: returns AIResponse (not null)', () async {
      final response = await AIService.instance.query(
        'how many documents do I have?',
        _emptyContext(),
      );
      expect(response, isNotNull);
    });

    test('without consent: source is non-null', () async {
      final response = await AIService.instance.query(
        'how many documents do I have?',
        _emptyContext(),
      );
      expect(response.source, isNotNull);
    });

    test('without consent: answer is non-empty', () async {
      final response = await AIService.instance.query(
        'any message',
        _emptyContext(),
      );
      expect(response.answer, isNotEmpty);
    });

    test('without consent: source equals AISource.local', () async {
      final response = await AIService.instance.query(
        'expiring soon',
        _richContext(),
      );
      // The no-consent sentinel always uses AISource.local per the implementation.
      expect(response.source, AISource.local);
    });

    test('without consent: answer is the consent-required sentinel string', () async {
      final response = await AIService.instance.query(
        'any query',
        _emptyContext(),
      );
      expect(response.answer, '__CONSENT_REQUIRED__');
    });

    test('without consent: rich context still returns non-null source', () async {
      final response = await AIService.instance.query(
        'pending tasks',
        _richContext(),
      );
      expect(response.source, isNotNull);
      expect(response.answer, isNotEmpty);
    });
  });

  // ── AIService.query — local fallback path (consent given, no API key) ────

  group('AIService.query — local fallback path (consent given, no API key)', () {
    setUp(() {
      // Grant consent so the service proceeds past the consent gate.
      // The test environment has no GEMINI_API_KEY compile-time variable,
      // so the service will fall through to LocalAIEngine automatically.
      SharedPreferences.setMockInitialValues({
        AppConstants.prefKeyAiConsentGiven: true,
      });
    });

    test('with consent but no API key: returns AIResponse (not null)', () async {
      final response = await AIService.instance.query(
        'how many documents?',
        _emptyContext(),
      );
      expect(response, isNotNull);
    });

    test('with consent but no API key: source is non-null', () async {
      final response = await AIService.instance.query(
        'how many documents?',
        _emptyContext(),
      );
      expect(response.source, isNotNull);
    });

    test('with consent but no API key: answer is non-empty', () async {
      final response = await AIService.instance.query(
        'how many documents?',
        _emptyContext(),
      );
      expect(response.answer, isNotEmpty);
    });

    test('with consent but no API key: source equals AISource.local', () async {
      final response = await AIService.instance.query(
        'how many documents?',
        _emptyContext(),
      );
      // Without a Gemini API key the code falls back to LocalAIEngine.
      expect(response.source, AISource.local);
    });

    test('document count query returns count from context via local fallback', () async {
      final ctx = AIContext(
        documents: [
          DocumentModel(
            userId: 1,
            name: 'Passport',
            category: 'Identity Documents',
            dateAdded: DateTime(2024, 1, 1),
          ),
          DocumentModel(
            userId: 1,
            name: 'Driving Licence',
            category: 'Identity Documents',
            dateAdded: DateTime(2024, 2, 1),
          ),
        ],
        reminders: [],
        tasks: [],
      );

      final response = await AIService.instance.query(
        'how many documents do I have?',
        ctx,
      );

      expect(response.source, AISource.local);
      expect(response.answer, contains('2'));
    });

    test('pending tasks query with tasks in context via local fallback', () async {
      final ctx = AIContext(
        documents: [],
        reminders: [],
        tasks: [
          TaskModel(
            userId: 1,
            title: 'Renew Passport',
            isCompleted: false,
            priority: 'High',
          ),
        ],
      );

      final response = await AIService.instance.query(
        'pending tasks',
        ctx,
      );

      expect(response.source, AISource.local);
      expect(response.answer, contains('Renew Passport'));
    });

    test('unknown query still returns local source via fallback', () async {
      final response = await AIService.instance.query(
        'tell me a joke',
        _emptyContext(),
      );
      expect(response.source, AISource.local);
      expect(response.answer, isNotEmpty);
    });

    test('multiple different queries all return non-null source', () async {
      final queries = [
        'how many documents',
        'expiring soon',
        'expired',
        'pending tasks',
        'upcoming reminders',
        'unknown query abc',
      ];

      for (final q in queries) {
        final response = await AIService.instance.query(q, _richContext());
        expect(response.source, isNotNull,
            reason: 'source must be non-null for query: "$q"');
        expect(response.answer, isNotEmpty,
            reason: 'answer must not be empty for query: "$q"');
      }
    });
  });

  // ── Cross-path invariant: source is ALWAYS non-null ──────────────────────

  group('AIService — source is always non-null regardless of consent state', () {
    test('no-consent path: source is non-null', () async {
      SharedPreferences.setMockInitialValues({});
      final r = await AIService.instance.query('hello', _emptyContext());
      expect(r.source, isNotNull);
    });

    test('consent-given path (local fallback): source is non-null', () async {
      SharedPreferences.setMockInitialValues({
        AppConstants.prefKeyAiConsentGiven: true,
      });
      final r = await AIService.instance.query('hello', _emptyContext());
      expect(r.source, isNotNull);
    });

    test('no-consent path: AIResponse object is not null', () async {
      SharedPreferences.setMockInitialValues({});
      final r = await AIService.instance.query('hello', _richContext());
      expect(r, isA<AIResponse>());
    });

    test('consent-given path: AIResponse object is not null', () async {
      SharedPreferences.setMockInitialValues({
        AppConstants.prefKeyAiConsentGiven: true,
      });
      final r = await AIService.instance.query('hello', _richContext());
      expect(r, isA<AIResponse>());
    });
  });
}
