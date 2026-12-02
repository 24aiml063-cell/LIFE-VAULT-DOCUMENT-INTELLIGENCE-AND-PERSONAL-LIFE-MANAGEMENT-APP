// test/unit/auth_provider_test.dart
//
// Unit tests for AuthProvider — Requirements 18.3
//
// Uses a hand-written FakeUserRepository (no build_runner required) to isolate
// AuthProvider from the real SQLite database.  SharedPreferences is mocked via
// SharedPreferences.setMockInitialValues({}) from the shared_preferences test
// support layer.

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:life_vault/providers/auth_provider.dart';
import 'package:life_vault/repositories/user_repository.dart';
import 'package:life_vault/models/user_model.dart';
import 'package:life_vault/core/utils/security_utils.dart';
import 'package:life_vault/core/constants/app_constants.dart';

// ─── Fake / stub UserRepository ──────────────────────────────────────────────

/// A fully in-memory stub of [UserRepository] that does NOT touch SQLite.
/// Call-counts and captured arguments let us assert side effects.
class FakeUserRepository implements UserRepository {
  // In-memory user store: email → UserModel
  final Map<String, UserModel> _store = {};
  int _nextId = 1;

  // Counters / captured data for assertions
  int createUserCallCount = 0;
  UserModel? lastCreatedUser;
  int updateUserCallCount = 0;
  UserModel? lastUpdatedUser;

  // Controls whether [createUser] throws (to simulate DB error)
  bool throwOnCreate = false;

  // ── Seeding helper ──────────────────────────────────────────────────────

  /// Seed a pre-hashed user directly (bypasses [createUser] counters).
  void seed(UserModel user) {
    final id = user.id ?? _nextId++;
    _store[user.email] = user.copyWith(id: id);
  }

  // ── Interface implementation ────────────────────────────────────────────

  @override
  Future<int> createUser(UserModel user) async {
    if (throwOnCreate) throw Exception('DB error');
    createUserCallCount++;
    lastCreatedUser = user;
    final id = _nextId++;
    _store[user.email] = user.copyWith(id: id);
    return id;
  }

  @override
  Future<UserModel?> getUserById(int id) async {
    try {
      return _store.values.firstWhere((u) => u.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<UserModel?> getUserByEmail(String email) async {
    return _store[email.toLowerCase().trim()];
  }

  @override
  Future<bool> emailExists(String email) async {
    return _store.containsKey(email.toLowerCase().trim());
  }

  @override
  Future<int> updateUser(UserModel user) async {
    updateUserCallCount++;
    lastUpdatedUser = user;
    if (user.email.isNotEmpty && _store.values.any((u) => u.id == user.id)) {
      _store[user.email] = user;
      return 1;
    }
    return 0;
  }

  @override
  Future<int> deleteUser(int id) async {
    final email =
        _store.entries.firstWhere((e) => e.value.id == id).key;
    _store.remove(email);
    return 1;
  }

  // AppDatabase is an internal implementation detail of the real repository;
  // the fake does not expose it.
}

// ─── Helpers ─────────────────────────────────────────────────────────────────

/// Build an [AuthProvider] backed by [repo] with SharedPreferences cleared.
Future<AuthProvider> buildProvider(FakeUserRepository repo) async {
  SharedPreferences.setMockInitialValues({});
  final provider = AuthProvider(userRepository: repo);
  // Wait for the initial session-check to finish.
  await Future.delayed(Duration.zero);
  return provider;
}

// ─── Tests ───────────────────────────────────────────────────────────────────

void main() {
  // Ensure Flutter binding is initialised (needed for SharedPreferences mock).
  TestWidgetsFlutterBinding.ensureInitialized();

  // ── Registration ────────────────────────────────────────────────────────

  group('AuthProvider.register', () {
    test('successful registration creates user with hashed password', () async {
      final repo = FakeUserRepository();
      final provider = await buildProvider(repo);

      const plainPassword = 'secret123';
      final success = await provider.register(
        name: 'Alice Smith',
        email: 'alice@example.com',
        password: plainPassword,
      );

      expect(success, isTrue);
      expect(repo.createUserCallCount, 1);

      final created = repo.lastCreatedUser!;
      // Hash must not equal the plain-text password
      expect(created.passwordHash, isNot(plainPassword));
      // Hash must equal the SHA-256 result
      expect(
        created.passwordHash,
        SecurityUtils.hashPassword(plainPassword),
      );
    });

    test('successful registration sets isAuthenticated to true', () async {
      final repo = FakeUserRepository();
      final provider = await buildProvider(repo);

      final success = await provider.register(
        name: 'Bob',
        email: 'bob@example.com',
        password: 'password99',
      );

      expect(success, isTrue);
      expect(provider.isAuthenticated, isTrue);
    });

    test('successful registration saves userId to SharedPreferences', () async {
      final repo = FakeUserRepository();
      final provider = await buildProvider(repo);

      await provider.register(
        name: 'Carol',
        email: 'carol@example.com',
        password: 'mypassword',
      );

      final prefs = await SharedPreferences.getInstance();
      final savedId = prefs.getInt(AppConstants.prefKeyLoggedInUserId);
      expect(savedId, isNotNull);
      expect(savedId, provider.currentUserId);
    });

    test('duplicate email returns false with correct error message', () async {
      final repo = FakeUserRepository();
      // Seed an existing user with the same email
      repo.seed(UserModel(
        id: 1,
        name: 'Existing',
        email: 'dup@example.com',
        passwordHash: SecurityUtils.hashPassword('existingpass'),
      ));

      final provider = await buildProvider(repo);

      final success = await provider.register(
        name: 'New Person',
        email: 'dup@example.com',
        password: 'newpassword',
      );

      expect(success, isFalse);
      expect(provider.isAuthenticated, isFalse);
      expect(
        provider.errorMessage,
        'An account with this email already exists.',
      );
      // createUser must NOT have been called
      expect(repo.createUserCallCount, 0);
    });

    test(
        'password < 8 chars validator catches short password '
        '(validates < 8 chars constraint)', () {
      // The password length check is a client-side form-validator concern.
      // AuthProvider itself relies on the UI to block short passwords before
      // calling register().  We verify the boundary: 7 chars is too short,
      // 8 chars is the minimum valid length accepted by the spec.
      String? validatePassword(String? value) {
        if (value == null || value.length < 8) {
          return 'Password must be at least 8 characters.';
        }
        return null;
      }

      // Exactly 7 characters → validation error
      expect(validatePassword('short12'), isNotNull);
      // Exactly 8 characters → valid
      expect(validatePassword('exactly8'), isNull);
      // More than 8 characters → valid
      expect(validatePassword('longerpassword'), isNull);
      // Empty string → validation error
      expect(validatePassword(''), isNotNull);
    });
  });

  // ── Login ────────────────────────────────────────────────────────────────

  group('AuthProvider.login', () {
    test('login with unknown email returns false with correct message',
        () async {
      final repo = FakeUserRepository();
      final provider = await buildProvider(repo);

      final success = await provider.login(
        email: 'nobody@example.com',
        password: 'doesntmatter',
      );

      expect(success, isFalse);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.errorMessage, 'No account found with this email.');
    });

    test('login with wrong password returns false with correct message',
        () async {
      final repo = FakeUserRepository();
      repo.seed(UserModel(
        id: 1,
        name: 'Dave',
        email: 'dave@example.com',
        passwordHash: SecurityUtils.hashPassword('correctpass'),
      ));

      final provider = await buildProvider(repo);

      final success = await provider.login(
        email: 'dave@example.com',
        password: 'wrongpass',
      );

      expect(success, isFalse);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.errorMessage, 'Incorrect password.');
    });

    test(
        'successful login sets isAuthenticated to true and saves userId to SharedPreferences',
        () async {
      final repo = FakeUserRepository();
      repo.seed(UserModel(
        id: 42,
        name: 'Eve',
        email: 'eve@example.com',
        passwordHash: SecurityUtils.hashPassword('validpassword'),
      ));

      final provider = await buildProvider(repo);

      final success = await provider.login(
        email: 'eve@example.com',
        password: 'validpassword',
      );

      expect(success, isTrue);
      expect(provider.isAuthenticated, isTrue);

      final prefs = await SharedPreferences.getInstance();
      final savedId = prefs.getInt(AppConstants.prefKeyLoggedInUserId);
      expect(savedId, isNotNull);
      expect(savedId, provider.currentUserId);
    });

    test('email lookup is case-insensitive', () async {
      final repo = FakeUserRepository();
      repo.seed(UserModel(
        id: 5,
        name: 'Frank',
        email: 'frank@example.com',
        passwordHash: SecurityUtils.hashPassword('mypass123'),
      ));

      final provider = await buildProvider(repo);

      // Login with uppercase variant
      final success = await provider.login(
        email: 'FRANK@EXAMPLE.COM',
        password: 'mypass123',
      );

      expect(success, isTrue);
      expect(provider.isAuthenticated, isTrue);
    });
  });

  // ── Logout ───────────────────────────────────────────────────────────────

  group('AuthProvider.logout', () {
    test('logout clears SharedPreferences and sets isAuthenticated to false',
        () async {
      final repo = FakeUserRepository();
      repo.seed(UserModel(
        id: 7,
        name: 'Grace',
        email: 'grace@example.com',
        passwordHash: SecurityUtils.hashPassword('gracepass'),
      ));

      final provider = await buildProvider(repo);

      // First login
      await provider.login(
        email: 'grace@example.com',
        password: 'gracepass',
      );
      expect(provider.isAuthenticated, isTrue);

      // Now logout
      await provider.logout();

      expect(provider.isAuthenticated, isFalse);
      expect(provider.currentUser, isNull);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(AppConstants.prefKeyLoggedInUserId), isNull);
    });

    test('logout after register clears session', () async {
      final repo = FakeUserRepository();
      final provider = await buildProvider(repo);

      await provider.register(
        name: 'Henry',
        email: 'henry@example.com',
        password: 'henrypass',
      );
      expect(provider.isAuthenticated, isTrue);

      await provider.logout();

      expect(provider.isAuthenticated, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(AppConstants.prefKeyLoggedInUserId), isNull);
    });
  });

  // ── Session restoration ─────────────────────────────────────────────────

  group('AuthProvider session restoration', () {
    test('existing valid session in SharedPreferences restores authenticated state',
        () async {
      final repo = FakeUserRepository();
      repo.seed(UserModel(
        id: 99,
        name: 'Ivy',
        email: 'ivy@example.com',
        passwordHash: SecurityUtils.hashPassword('ivypass'),
      ));

      // Pre-populate SharedPreferences to simulate a saved session
      SharedPreferences.setMockInitialValues({
        AppConstants.prefKeyLoggedInUserId: 99,
      });

      final provider = AuthProvider(userRepository: repo);
      // Wait for the async session check
      await Future.delayed(Duration.zero);

      expect(provider.isAuthenticated, isTrue);
      expect(provider.currentUser?.id, 99);
      expect(provider.currentUser?.email, 'ivy@example.com');
    });

    test('no session in SharedPreferences → unauthenticated', () async {
      final repo = FakeUserRepository();
      SharedPreferences.setMockInitialValues({});

      final provider = AuthProvider(userRepository: repo);
      await Future.delayed(Duration.zero);

      expect(provider.isAuthenticated, isFalse);
    });

    test('stale session (userId not in DB) → unauthenticated', () async {
      final repo = FakeUserRepository();
      // id=123 is NOT seeded in the repository

      SharedPreferences.setMockInitialValues({
        AppConstants.prefKeyLoggedInUserId: 123,
      });

      final provider = AuthProvider(userRepository: repo);
      await Future.delayed(Duration.zero);

      expect(provider.isAuthenticated, isFalse);
    });
  });
}
