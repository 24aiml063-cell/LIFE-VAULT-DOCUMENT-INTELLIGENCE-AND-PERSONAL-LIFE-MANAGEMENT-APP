// test/widget/dashboard_screen_test.dart
//
// Widget tests for DashboardScreen.
//
// Requirements: 18.4
// Validates: Requirements 3.2, 3.3, 3.5, 3.6

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:life_vault/app/routes.dart';
import 'package:life_vault/app/theme.dart';
import 'package:life_vault/features/dashboard/screens/dashboard_screen.dart';
import 'package:life_vault/providers/auth_provider.dart';
import 'package:life_vault/providers/document_provider.dart';
import 'package:life_vault/providers/reminder_provider.dart';
import 'package:life_vault/providers/task_provider.dart';
import 'package:life_vault/providers/theme_provider.dart';
import 'package:life_vault/models/document_model.dart';
import 'package:life_vault/models/reminder_model.dart';
import 'package:life_vault/models/user_model.dart';
import 'package:life_vault/core/widgets/document_list_tile.dart';
import 'package:life_vault/core/widgets/reminder_card.dart';
import 'package:life_vault/core/widgets/expiry_warning_banner.dart';

// ─── Stub DocumentProvider ────────────────────────────────────────────────────

class StubDocumentProvider extends DocumentProvider {
  final Map<String, int> _stubStats;
  final List<DocumentModel> _stubRecent;

  StubDocumentProvider({
    required Map<String, int> stats,
    required List<DocumentModel> recent,
  })  : _stubStats = stats,
        _stubRecent = recent,
        super();

  @override
  Map<String, int> get stats => _stubStats;

  @override
  List<DocumentModel> get recentDocuments => _stubRecent;

  @override
  DocumentLoadState get state => DocumentLoadState.loaded;

  @override
  Future<void> loadDocuments(int userId) async {}

  @override
  Future<bool> addDocument(DocumentModel doc) async => false;
}

// ─── Stub ReminderProvider ────────────────────────────────────────────────────

class StubReminderProvider extends ReminderProvider {
  final List<ReminderModel> _stubUpcomingFive;

  StubReminderProvider({required List<ReminderModel> upcomingFive})
      : _stubUpcomingFive = upcomingFive,
        super();

  @override
  List<ReminderModel> get upcomingFive => _stubUpcomingFive;

  @override
  bool get isLoading => false;

  @override
  Future<void> loadReminders(int userId) async {}

  @override
  Future<bool> addReminder(ReminderModel reminder) async => false;
}

// ─── Stub AuthProvider ────────────────────────────────────────────────────────

class StubAuthProvider extends AuthProvider {
  final UserModel _stubUser;

  StubAuthProvider({required UserModel user})
      : _stubUser = user,
        super();

  @override
  UserModel? get currentUser => _stubUser;

  @override
  bool get isAuthenticated => true;

  @override
  int? get currentUserId => _stubUser.id;

  @override
  AuthState get state => AuthState.authenticated;
}

// ─── Stub TaskProvider ────────────────────────────────────────────────────────

class StubTaskProvider extends TaskProvider {
  @override
  Future<void> loadAll(int userId) async {}
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

/// Creates a minimal [DocumentModel] for testing purposes.
DocumentModel _makeDocument({
  int id = 1,
  String name = 'Test Document',
  String category = 'Identity Documents',
}) {
  return DocumentModel(
    id: id,
    userId: 1,
    name: name,
    category: category,
    dateAdded: DateTime.now(),
  );
}

/// Creates a minimal future [ReminderModel] for testing purposes.
ReminderModel _makeReminder({
  int id = 1,
  String title = 'Test Reminder',
}) {
  return ReminderModel(
    id: id,
    userId: 1,
    title: title,
    remindAt: DateTime.now().add(const Duration(days: 3)),
  );
}

// The single stub auth provider instance shared across all tests.
late StubAuthProvider _stubAuthProvider;

/// Builds a testable widget tree wrapping [DashboardScreen].
Widget _buildTestWidget({
  required StubDocumentProvider docProvider,
  required StubReminderProvider reminderProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: _stubAuthProvider),
      ChangeNotifierProvider<DocumentProvider>.value(value: docProvider),
      ChangeNotifierProvider<ReminderProvider>.value(value: reminderProvider),
      ChangeNotifierProvider<TaskProvider>.value(value: StubTaskProvider()),
      ChangeNotifierProvider<ThemeProvider>.value(value: ThemeProvider()),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      onGenerateRoute: AppRoutes.onGenerateRoute,
      home: const DashboardScreen(),
    ),
  );
}

// ─── Tests ────────────────────────────────────────────────────────────────────

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    _stubAuthProvider = StubAuthProvider(
      user: UserModel(
        id: 1,
        name: 'Test User',
        email: 'test@example.com',
        passwordHash: 'hash',
      ),
    );
  });

  // ─── ExpiryWarningBanner: absent when expiring_soon == 0 ─────────────────

  group('ExpiryWarningBanner visibility', () {
    testWidgets(
      'banner warning text absent when expiring_soon == 0',
      (tester) async {
        final docProvider = StubDocumentProvider(
          stats: {'total': 3, 'active': 3, 'expiring_soon': 0, 'expired': 0},
          recent: [],
        );
        final reminderProvider = StubReminderProvider(upcomingFive: []);

        await tester.pumpWidget(
          _buildTestWidget(
            docProvider: docProvider,
            reminderProvider: reminderProvider,
          ),
        );
        await tester.pumpAndSettle(const Duration(seconds: 1));

        // When expiringSoon == 0, ExpiryWarningBanner returns SizedBox.shrink()
        // and the warning text is not present.
        expect(
          find.textContaining('expiring within 30 days'),
          findsNothing,
        );
      },
    );

    // Requirements 3.5 — no banner when expiring_soon == 0
    testWidgets(
      'ExpiryWarningBanner renders nothing (SizedBox.shrink) when expiring_soon == 0',
      (tester) async {
        final docProvider = StubDocumentProvider(
          stats: {'total': 3, 'active': 3, 'expiring_soon': 0, 'expired': 0},
          recent: [],
        );
        final reminderProvider = StubReminderProvider(upcomingFive: []);

        await tester.pumpWidget(
          _buildTestWidget(
            docProvider: docProvider,
            reminderProvider: reminderProvider,
          ),
        );
        await tester.pumpAndSettle(const Duration(seconds: 1));

        // The ExpiryWarningBanner widget is in the tree (always rendered),
        // but it collapses to SizedBox.shrink() — verify no amber Container.
        // The warning icon is only present when expiringSoon > 0.
        expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
      },
    );

    // Requirements 3.6 — banner present when expiring_soon >= 1
    testWidgets(
      'banner warning text present when expiring_soon == 2',
      (tester) async {
        final docProvider = StubDocumentProvider(
          stats: {'total': 5, 'active': 3, 'expiring_soon': 2, 'expired': 0},
          recent: [],
        );
        final reminderProvider = StubReminderProvider(upcomingFive: []);

        await tester.pumpWidget(
          _buildTestWidget(
            docProvider: docProvider,
            reminderProvider: reminderProvider,
          ),
        );
        await tester.pumpAndSettle(const Duration(seconds: 1));

        expect(
          find.textContaining('expiring within 30 days'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'banner shows singular "document" when expiring_soon == 1',
      (tester) async {
        final docProvider = StubDocumentProvider(
          stats: {'total': 4, 'active': 3, 'expiring_soon': 1, 'expired': 0},
          recent: [],
        );
        final reminderProvider = StubReminderProvider(upcomingFive: []);

        await tester.pumpWidget(
          _buildTestWidget(
            docProvider: docProvider,
            reminderProvider: reminderProvider,
          ),
        );
        await tester.pumpAndSettle(const Duration(seconds: 1));

        // Singular form: "1 document expiring within 30 days"
        expect(
          find.textContaining('1 document expiring within 30 days'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'banner shows plural "documents" when expiring_soon == 3',
      (tester) async {
        final docProvider = StubDocumentProvider(
          stats: {'total': 5, 'active': 2, 'expiring_soon': 3, 'expired': 0},
          recent: [],
        );
        final reminderProvider = StubReminderProvider(upcomingFive: []);

        await tester.pumpWidget(
          _buildTestWidget(
            docProvider: docProvider,
            reminderProvider: reminderProvider,
          ),
        );
        await tester.pumpAndSettle(const Duration(seconds: 1));

        expect(
          find.textContaining('3 documents expiring within 30 days'),
          findsOneWidget,
        );
      },
    );
  });

  // ─── Recent Documents list length ─────────────────────────────────────────

  group('Recent Documents list', () {
    // Requirements 3.2 — up to 5 recent documents are shown
    testWidgets(
      'renders exactly 5 DocumentListTile widgets when provider returns 5',
      (tester) async {
        final docs = List.generate(
          5,
          (i) => _makeDocument(id: i + 1, name: 'Doc ${i + 1}'),
        );
        final docProvider = StubDocumentProvider(
          stats: {'total': 5, 'active': 5, 'expiring_soon': 0, 'expired': 0},
          recent: docs,
        );
        final reminderProvider = StubReminderProvider(upcomingFive: []);

        await tester.pumpWidget(
          _buildTestWidget(
            docProvider: docProvider,
            reminderProvider: reminderProvider,
          ),
        );
        await tester.pumpAndSettle(const Duration(seconds: 1));

        expect(find.byType(DocumentListTile), findsNWidgets(5));
      },
    );

    testWidgets(
      'renders 0 DocumentListTile widgets and shows empty state when provider returns empty',
      (tester) async {
        final docProvider = StubDocumentProvider(
          stats: {'total': 0, 'active': 0, 'expiring_soon': 0, 'expired': 0},
          recent: [],
        );
        final reminderProvider = StubReminderProvider(upcomingFive: []);

        await tester.pumpWidget(
          _buildTestWidget(
            docProvider: docProvider,
            reminderProvider: reminderProvider,
          ),
        );
        await tester.pumpAndSettle(const Duration(seconds: 1));

        expect(find.byType(DocumentListTile), findsNothing);
        // Empty state message is shown
        expect(
          find.textContaining('No documents yet'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'renders correct number of tiles when provider returns fewer than 5',
      (tester) async {
        final docs = List.generate(
          3,
          (i) => _makeDocument(id: i + 1, name: 'Doc ${i + 1}'),
        );
        final docProvider = StubDocumentProvider(
          stats: {'total': 3, 'active': 3, 'expiring_soon': 0, 'expired': 0},
          recent: docs,
        );
        final reminderProvider = StubReminderProvider(upcomingFive: []);

        await tester.pumpWidget(
          _buildTestWidget(
            docProvider: docProvider,
            reminderProvider: reminderProvider,
          ),
        );
        await tester.pumpAndSettle(const Duration(seconds: 1));

        expect(find.byType(DocumentListTile), findsNWidgets(3));
      },
    );
  });

  // ─── Upcoming Reminders list length ───────────────────────────────────────

  group('Upcoming Reminders list', () {
    // Requirements 3.3 — up to 5 upcoming reminders are shown
    testWidgets(
      'renders exactly 5 ReminderCard widgets when provider returns 5',
      (tester) async {
        final reminders = List.generate(
          5,
          (i) => _makeReminder(id: i + 1, title: 'Reminder ${i + 1}'),
        );
        final docProvider = StubDocumentProvider(
          stats: {'total': 0, 'active': 0, 'expiring_soon': 0, 'expired': 0},
          recent: [],
        );
        final reminderProvider = StubReminderProvider(
          upcomingFive: reminders,
        );

        await tester.pumpWidget(
          _buildTestWidget(
            docProvider: docProvider,
            reminderProvider: reminderProvider,
          ),
        );
        await tester.pumpAndSettle(const Duration(seconds: 1));

        expect(find.byType(ReminderCard), findsNWidgets(5));
      },
    );

    testWidgets(
      'renders 0 ReminderCard widgets and shows empty state when provider returns empty',
      (tester) async {
        final docProvider = StubDocumentProvider(
          stats: {'total': 0, 'active': 0, 'expiring_soon': 0, 'expired': 0},
          recent: [],
        );
        final reminderProvider = StubReminderProvider(upcomingFive: []);

        await tester.pumpWidget(
          _buildTestWidget(
            docProvider: docProvider,
            reminderProvider: reminderProvider,
          ),
        );
        await tester.pumpAndSettle(const Duration(seconds: 1));

        expect(find.byType(ReminderCard), findsNothing);
        expect(
          find.textContaining('No upcoming reminders'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'renders correct number of ReminderCard widgets for fewer than 5',
      (tester) async {
        final reminders = List.generate(
          2,
          (i) => _makeReminder(id: i + 1, title: 'Reminder ${i + 1}'),
        );
        final docProvider = StubDocumentProvider(
          stats: {'total': 0, 'active': 0, 'expiring_soon': 0, 'expired': 0},
          recent: [],
        );
        final reminderProvider = StubReminderProvider(
          upcomingFive: reminders,
        );

        await tester.pumpWidget(
          _buildTestWidget(
            docProvider: docProvider,
            reminderProvider: reminderProvider,
          ),
        );
        await tester.pumpAndSettle(const Duration(seconds: 1));

        expect(find.byType(ReminderCard), findsNWidgets(2));
      },
    );
  });

  // ─── Dashboard structure ──────────────────────────────────────────────────

  group('Dashboard screen structure', () {
    testWidgets('contains ExpiryWarningBanner widget in the tree',
        (tester) async {
      final docProvider = StubDocumentProvider(
        stats: {'total': 0, 'active': 0, 'expiring_soon': 0, 'expired': 0},
        recent: [],
      );
      final reminderProvider = StubReminderProvider(upcomingFive: []);

      await tester.pumpWidget(
        _buildTestWidget(
          docProvider: docProvider,
          reminderProvider: reminderProvider,
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 1));

      // ExpiryWarningBanner is always placed in the tree; it just
      // renders SizedBox.shrink() when expiringSoon == 0.
      expect(find.byType(ExpiryWarningBanner), findsOneWidget);
    });

    testWidgets('shows greeting text and user name in the app bar',
        (tester) async {
      final docProvider = StubDocumentProvider(
        stats: {'total': 0, 'active': 0, 'expiring_soon': 0, 'expired': 0},
        recent: [],
      );
      final reminderProvider = StubReminderProvider(upcomingFive: []);

      await tester.pumpWidget(
        _buildTestWidget(
          docProvider: docProvider,
          reminderProvider: reminderProvider,
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 1));

      // The dashboard shows the first name from the stub user.
      expect(find.text('Test'), findsOneWidget);
    });

    testWidgets('shows section header "Recent Documents"', (tester) async {
      final docProvider = StubDocumentProvider(
        stats: {'total': 0, 'active': 0, 'expiring_soon': 0, 'expired': 0},
        recent: [],
      );
      final reminderProvider = StubReminderProvider(upcomingFive: []);

      await tester.pumpWidget(
        _buildTestWidget(
          docProvider: docProvider,
          reminderProvider: reminderProvider,
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 1));

      expect(find.text('Recent Documents'), findsOneWidget);
    });

    testWidgets('shows section header "Upcoming Reminders"', (tester) async {
      final docProvider = StubDocumentProvider(
        stats: {'total': 0, 'active': 0, 'expiring_soon': 0, 'expired': 0},
        recent: [],
      );
      final reminderProvider = StubReminderProvider(upcomingFive: []);

      await tester.pumpWidget(
        _buildTestWidget(
          docProvider: docProvider,
          reminderProvider: reminderProvider,
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 1));

      expect(find.text('Upcoming Reminders'), findsOneWidget);
    });

    testWidgets('shows Quick Actions section', (tester) async {
      final docProvider = StubDocumentProvider(
        stats: {'total': 0, 'active': 0, 'expiring_soon': 0, 'expired': 0},
        recent: [],
      );
      final reminderProvider = StubReminderProvider(upcomingFive: []);

      await tester.pumpWidget(
        _buildTestWidget(
          docProvider: docProvider,
          reminderProvider: reminderProvider,
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 1));

      expect(find.text('Quick Actions'), findsOneWidget);
    });
  });
}
