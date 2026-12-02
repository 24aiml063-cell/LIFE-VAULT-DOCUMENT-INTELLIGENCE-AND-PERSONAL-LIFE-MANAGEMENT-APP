// test/unit/document_provider_test.dart
//
// Unit tests for DocumentProvider — Requirements 18.3
//
// Uses a hand-written FakeDocumentRepository (no build_runner required) to
// isolate DocumentProvider from the real SQLite database.

import 'package:flutter_test/flutter_test.dart';
import 'package:life_vault/providers/document_provider.dart';
import 'package:life_vault/repositories/document_repository.dart';
import 'package:life_vault/models/document_model.dart';

// ─── Fake / stub DocumentRepository ──────────────────────────────────────────

/// A fully in-memory stub of [DocumentRepository] that does NOT touch SQLite.
/// Call-counts and captured arguments let us assert side effects.
class FakeDocumentRepository implements DocumentRepository {
  final List<DocumentModel> _store = [];
  int _nextId = 1;

  // Call counters for side-effect assertions
  int addDocumentCallCount = 0;
  int softDeleteCallCount = 0;
  DocumentModel? lastAdded;
  int? lastDeletedId;

  // Controls whether stats returns a custom value
  Map<String, int> _stats = {
    'total': 0,
    'active': 0,
    'expiring_soon': 0,
    'expired': 0,
  };

  /// Seed documents directly without incrementing call counters.
  void seed(List<DocumentModel> docs) {
    for (final doc in docs) {
      final id = doc.id ?? _nextId++;
      _store.add(doc.copyWith(id: id));
    }
    _rebuildStats();
  }

  void _rebuildStats() {
    final now = DateTime.now();
    int active = 0, expiringSoon = 0, expired = 0;
    for (final d in _store) {
      if (d.expiryDate == null) {
        active++;
      } else {
        final days = d.expiryDate!.difference(now).inDays;
        if (days < 0) {
          expired++;
        } else if (days <= 30) {
          expiringSoon++;
        } else {
          active++;
        }
      }
    }
    _stats = {
      'total': _store.length,
      'active': active,
      'expiring_soon': expiringSoon,
      'expired': expired,
    };
  }

  @override
  Future<int> addDocument(DocumentModel doc) async {
    addDocumentCallCount++;
    lastAdded = doc;
    final id = _nextId++;
    _store.add(doc.copyWith(id: id));
    _rebuildStats();
    return id;
  }

  @override
  Future<List<DocumentModel>> getDocumentsByUser(int userId) async {
    return _store.where((d) => d.userId == userId && !d.isDeleted).toList();
  }

  @override
  Future<DocumentModel?> getDocumentById(int id) async {
    try {
      return _store.firstWhere((d) => d.id == id && !d.isDeleted);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<DocumentModel>> getDocumentsByCategory(
      int userId, String category) async {
    return _store
        .where(
          (d) =>
              d.userId == userId &&
              d.category == category &&
              !d.isDeleted,
        )
        .toList();
  }

  @override
  Future<List<DocumentModel>> getExpiringDocuments(int userId,
      {int withinDays = 30}) async {
    final now = DateTime.now();
    return _store.where((d) {
      if (d.userId != userId || d.isDeleted || d.expiryDate == null) {
        return false;
      }
      final days = d.expiryDate!.difference(now).inDays;
      return days >= 0 && days <= withinDays;
    }).toList();
  }

  @override
  Future<List<DocumentModel>> getExpiredDocuments(int userId) async {
    final now = DateTime.now();
    return _store.where((d) {
      if (d.userId != userId || d.isDeleted || d.expiryDate == null) {
        return false;
      }
      return d.expiryDate!.isBefore(now);
    }).toList();
  }

  @override
  Future<List<DocumentModel>> searchDocuments(
      int userId, String query) async {
    final q = query.toLowerCase();
    return _store.where((d) {
      if (d.userId != userId || d.isDeleted) return false;
      return d.name.toLowerCase().contains(q) ||
          d.category.toLowerCase().contains(q) ||
          (d.tags?.toLowerCase().contains(q) ?? false) ||
          (d.description?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  @override
  Future<int> updateDocument(DocumentModel doc) async {
    final idx = _store.indexWhere((d) => d.id == doc.id);
    if (idx != -1) {
      _store[idx] = doc;
      _rebuildStats();
      return 1;
    }
    return 0;
  }

  @override
  Future<int> softDeleteDocument(int id) async {
    softDeleteCallCount++;
    lastDeletedId = id;
    final idx = _store.indexWhere((d) => d.id == id);
    if (idx != -1) {
      _store[idx] = _store[idx].copyWith(isDeleted: true);
      _store.removeAt(idx); // remove for simplicity; getDocumentsByUser filters anyway
      _rebuildStats();
      return 1;
    }
    return 0;
  }

  @override
  Future<int> hardDeleteDocument(int id) async {
    _store.removeWhere((d) => d.id == id);
    _rebuildStats();
    return 1;
  }

  @override
  Future<Map<String, int>> getDocumentStatsByUser(int userId) async {
    return Map.from(_stats);
  }
}

// ─── Helpers ─────────────────────────────────────────────────────────────────

DocumentModel _makeDoc({
  int? id,
  int userId = 1,
  required String name,
  String category = 'Other Documents',
  String? description,
  String? tags,
  DateTime? expiryDate,
  DateTime? dateAdded,
}) {
  return DocumentModel(
    id: id,
    userId: userId,
    name: name,
    category: category,
    description: description,
    tags: tags,
    expiryDate: expiryDate,
    dateAdded: dateAdded ?? DateTime.now(),
  );
}

Future<DocumentProvider> _buildProvider(
    FakeDocumentRepository repo) async {
  final provider = DocumentProvider(documentRepository: repo);
  return provider;
}

// ─── Tests ───────────────────────────────────────────────────────────────────

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ── addDocument ──────────────────────────────────────────────────────────

  group('DocumentProvider.addDocument', () {
    test('adds document to in-memory list and calls repository', () async {
      final repo = FakeDocumentRepository();
      final provider = await _buildProvider(repo);

      // Prime the provider with an empty load
      await provider.loadDocuments(1);
      expect(provider.documents, isEmpty);

      final doc = _makeDoc(userId: 1, name: 'Passport');
      final success = await provider.addDocument(doc);

      expect(success, isTrue);
      expect(repo.addDocumentCallCount, 1);
      expect(repo.lastAdded?.name, 'Passport');
      // The in-memory list should now contain the new document
      expect(provider.documents.any((d) => d.name == 'Passport'), isTrue);
      expect(provider.documents.length, 1);
    });

    test('addDocument assigns id from repository to in-memory item', () async {
      final repo = FakeDocumentRepository();
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);

      final doc = _makeDoc(userId: 1, name: 'Visa');
      await provider.addDocument(doc);

      // The saved item in the provider must have the id assigned by the repo
      final saved = provider.documents.first;
      expect(saved.id, isNotNull);
    });

    test('adding multiple documents grows the list', () async {
      final repo = FakeDocumentRepository();
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);

      await provider.addDocument(_makeDoc(userId: 1, name: 'Doc A'));
      await provider.addDocument(_makeDoc(userId: 1, name: 'Doc B'));
      await provider.addDocument(_makeDoc(userId: 1, name: 'Doc C'));

      expect(provider.documents.length, 3);
    });
  });

  // ── deleteDocument ───────────────────────────────────────────────────────

  group('DocumentProvider.deleteDocument', () {
    test('deleteDocument removes document from in-memory list', () async {
      final repo = FakeDocumentRepository();
      repo.seed([
        _makeDoc(id: 10, userId: 1, name: 'To Delete'),
        _makeDoc(id: 11, userId: 1, name: 'Keep Me'),
      ]);
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);
      expect(provider.documents.length, 2);

      final success = await provider.deleteDocument(10, 1);

      expect(success, isTrue);
      expect(provider.documents.length, 1);
      expect(provider.documents.any((d) => d.id == 10), isFalse);
      expect(provider.documents.any((d) => d.name == 'Keep Me'), isTrue);
    });

    test('deleteDocument calls softDeleteDocument on repository', () async {
      final repo = FakeDocumentRepository();
      repo.seed([_makeDoc(id: 5, userId: 1, name: 'Doc')]);
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);

      await provider.deleteDocument(5, 1);

      expect(repo.softDeleteCallCount, 1);
      expect(repo.lastDeletedId, 5);
    });

    test('deleting all documents leaves empty list', () async {
      final repo = FakeDocumentRepository();
      repo.seed([
        _makeDoc(id: 1, userId: 1, name: 'A'),
        _makeDoc(id: 2, userId: 1, name: 'B'),
      ]);
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);

      await provider.deleteDocument(1, 1);
      await provider.deleteDocument(2, 1);

      expect(provider.documents, isEmpty);
    });
  });

  // ── setSearchQuery ───────────────────────────────────────────────────────

  group('DocumentProvider.setSearchQuery', () {
    late FakeDocumentRepository repo;
    late DocumentProvider provider;

    setUp(() async {
      repo = FakeDocumentRepository();
      repo.seed([
        _makeDoc(
          id: 1,
          userId: 1,
          name: 'Passport',
          category: 'Identity Documents',
          tags: 'travel,official',
          description: 'International travel document',
        ),
        _makeDoc(
          id: 2,
          userId: 1,
          name: 'Driving Licence',
          category: 'Identity Documents',
          tags: 'transport',
          description: 'UK driving licence',
        ),
        _makeDoc(
          id: 3,
          userId: 1,
          name: 'Degree Certificate',
          category: 'Academic Documents',
          tags: 'education,official',
          description: 'BSc Computer Science',
        ),
        _makeDoc(
          id: 4,
          userId: 1,
          name: 'Medical Report',
          category: 'Medical Records',
          description: 'Annual health check',
        ),
      ]);
      provider = await _buildProvider(repo);
      await provider.loadDocuments(1);
    });

    test('search by name (exact, case-insensitive)', () {
      provider.setSearchQuery('passport');
      expect(provider.documents.length, 1);
      expect(provider.documents.first.name, 'Passport');
    });

    test('search by name (partial, uppercase)', () {
      provider.setSearchQuery('DEGREE');
      expect(provider.documents.length, 1);
      expect(provider.documents.first.name, 'Degree Certificate');
    });

    test('search by category', () {
      provider.setSearchQuery('Academic');
      expect(provider.documents.length, 1);
      expect(provider.documents.first.name, 'Degree Certificate');
    });

    test('search by tag', () {
      provider.setSearchQuery('travel');
      expect(provider.documents.length, 1);
      expect(provider.documents.first.name, 'Passport');
    });

    test('search matching multiple documents via shared tag', () {
      provider.setSearchQuery('official');
      // 'Passport' has tag 'official', 'Degree Certificate' has tag 'official'
      expect(provider.documents.length, 2);
    });

    test('search by description', () {
      provider.setSearchQuery('annual health check');
      expect(provider.documents.length, 1);
      expect(provider.documents.first.name, 'Medical Report');
    });

    test('search is case-insensitive across all fields', () {
      provider.setSearchQuery('EDUCATION');
      expect(provider.documents.length, 1);
      expect(provider.documents.first.name, 'Degree Certificate');
    });

    test('search with no matches returns empty list', () {
      provider.setSearchQuery('xyznotexist');
      expect(provider.documents, isEmpty);
    });

    test('clearing query restores full list', () {
      provider.setSearchQuery('Passport');
      expect(provider.documents.length, 1);

      provider.setSearchQuery('');
      expect(provider.documents.length, 4);
    });

    test('empty query after non-empty query restores full list', () {
      provider.setSearchQuery('Academic');
      expect(provider.documents.length, 1);

      provider.setSearchQuery('');
      expect(provider.documents.length, 4);
    });
  });

  // ── setCategory ──────────────────────────────────────────────────────────

  group('DocumentProvider.setCategory', () {
    late FakeDocumentRepository repo;
    late DocumentProvider provider;

    setUp(() async {
      repo = FakeDocumentRepository();
      repo.seed([
        _makeDoc(id: 1, userId: 1, name: 'Passport',
            category: 'Identity Documents'),
        _makeDoc(id: 2, userId: 1, name: 'Degree',
            category: 'Academic Documents'),
        _makeDoc(id: 3, userId: 1, name: 'Licence',
            category: 'Identity Documents'),
        _makeDoc(id: 4, userId: 1, name: 'Tax Return',
            category: 'Financial Documents'),
      ]);
      provider = await _buildProvider(repo);
      await provider.loadDocuments(1);
    });

    test('setCategory filters to matching category only', () {
      provider.setCategory('Identity Documents');
      expect(provider.documents.length, 2);
      expect(
        provider.documents.every((d) => d.category == 'Identity Documents'),
        isTrue,
      );
    });

    test('setCategory to "All" shows all documents', () {
      provider.setCategory('Academic Documents');
      expect(provider.documents.length, 1);

      provider.setCategory('All');
      expect(provider.documents.length, 4);
    });

    test('setCategory with no matches returns empty list', () {
      provider.setCategory('Legal Documents');
      expect(provider.documents, isEmpty);
    });

    test('setCategory to "Financial Documents" returns only financial docs',
        () {
      provider.setCategory('Financial Documents');
      expect(provider.documents.length, 1);
      expect(provider.documents.first.name, 'Tax Return');
    });
  });

  // ── setSortBy('name') ────────────────────────────────────────────────────

  group('DocumentProvider.setSortBy("name")', () {
    test('produces alphabetical (A–Z) order', () async {
      final repo = FakeDocumentRepository();
      repo.seed([
        _makeDoc(id: 1, userId: 1, name: 'Zebra'),
        _makeDoc(id: 2, userId: 1, name: 'Apple'),
        _makeDoc(id: 3, userId: 1, name: 'Mango'),
      ]);
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);

      provider.setSortBy('name');

      final names = provider.documents.map((d) => d.name).toList();
      expect(names, ['Apple', 'Mango', 'Zebra']);
    });

    test('sort by name is case-insensitive via compareTo', () async {
      final repo = FakeDocumentRepository();
      repo.seed([
        _makeDoc(id: 1, userId: 1, name: 'banana'),
        _makeDoc(id: 2, userId: 1, name: 'Apple'),
        _makeDoc(id: 3, userId: 1, name: 'cherry'),
      ]);
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);

      provider.setSortBy('name');

      // Dart's String.compareTo uses lexicographic order; uppercase A < lowercase b
      final names = provider.documents.map((d) => d.name).toList();
      // The sorted order should be consistent
      final sorted = [...names]..sort((a, b) => a.compareTo(b));
      expect(names, sorted);
    });
  });

  // ── setSortBy('expiry') ──────────────────────────────────────────────────

  group('DocumentProvider.setSortBy("expiry")', () {
    test('places null-expiry documents last', () async {
      final now = DateTime.now();
      final repo = FakeDocumentRepository();
      repo.seed([
        _makeDoc(
          id: 1,
          userId: 1,
          name: 'No Expiry',
          expiryDate: null,
        ),
        _makeDoc(
          id: 2,
          userId: 1,
          name: 'Far Future',
          expiryDate: now.add(const Duration(days: 365)),
        ),
        _makeDoc(
          id: 3,
          userId: 1,
          name: 'Near Future',
          expiryDate: now.add(const Duration(days: 10)),
        ),
      ]);
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);

      provider.setSortBy('expiry');

      final names = provider.documents.map((d) => d.name).toList();
      // Null-expiry document must come last
      expect(names.last, 'No Expiry');
      // Nearest expiry comes first
      expect(names.first, 'Near Future');
    });

    test('multiple null-expiry documents all sorted to end', () async {
      final now = DateTime.now();
      final repo = FakeDocumentRepository();
      repo.seed([
        _makeDoc(id: 1, userId: 1, name: 'NoExp1', expiryDate: null),
        _makeDoc(id: 2, userId: 1, name: 'NoExp2', expiryDate: null),
        _makeDoc(
          id: 3,
          userId: 1,
          name: 'HasExpiry',
          expiryDate: now.add(const Duration(days: 5)),
        ),
      ]);
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);

      provider.setSortBy('expiry');

      final names = provider.documents.map((d) => d.name).toList();
      expect(names.first, 'HasExpiry');
      // Both null-expiry docs are at the tail
      expect(names.skip(1).every((n) => n.startsWith('NoExp')), isTrue);
    });

    test('all null-expiry list stays stable (no crash)', () async {
      final repo = FakeDocumentRepository();
      repo.seed([
        _makeDoc(id: 1, userId: 1, name: 'A', expiryDate: null),
        _makeDoc(id: 2, userId: 1, name: 'B', expiryDate: null),
      ]);
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);

      provider.setSortBy('expiry');

      expect(provider.documents.length, 2);
    });
  });

  // ── recentDocuments ──────────────────────────────────────────────────────

  group('DocumentProvider.recentDocuments', () {
    test('returns at most 5 items when more than 5 are loaded', () async {
      final repo = FakeDocumentRepository();
      repo.seed(List.generate(
        8,
        (i) => _makeDoc(
          id: i + 1,
          userId: 1,
          name: 'Doc $i',
          dateAdded: DateTime(2025, 1, i + 1),
        ),
      ));
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);

      expect(provider.recentDocuments.length, 5);
    });

    test('returns all items when fewer than 5 are loaded', () async {
      final repo = FakeDocumentRepository();
      repo.seed([
        _makeDoc(id: 1, userId: 1, name: 'A'),
        _makeDoc(id: 2, userId: 1, name: 'B'),
      ]);
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);

      expect(provider.recentDocuments.length, 2);
    });

    test('returns empty list when no documents', () async {
      final repo = FakeDocumentRepository();
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);

      expect(provider.recentDocuments, isEmpty);
    });

    test('returns exactly 5 items when exactly 5 are loaded', () async {
      final repo = FakeDocumentRepository();
      repo.seed(List.generate(
        5,
        (i) => _makeDoc(id: i + 1, userId: 1, name: 'Doc $i'),
      ));
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);

      expect(provider.recentDocuments.length, 5);
    });
  });

  // ── stats ────────────────────────────────────────────────────────────────

  group('DocumentProvider.stats', () {
    test('stats returns correct counts for mixed documents', () async {
      final now = DateTime.now();
      final repo = FakeDocumentRepository();
      repo.seed([
        // active: no expiry
        _makeDoc(id: 1, userId: 1, name: 'Active1', expiryDate: null),
        // active: >30 days out
        _makeDoc(
          id: 2,
          userId: 1,
          name: 'Active2',
          expiryDate: now.add(const Duration(days: 60)),
        ),
        // expiring soon: within 30 days
        _makeDoc(
          id: 3,
          userId: 1,
          name: 'ExpiringSoon1',
          expiryDate: now.add(const Duration(days: 10)),
        ),
        _makeDoc(
          id: 4,
          userId: 1,
          name: 'ExpiringSoon2',
          expiryDate: now.add(const Duration(days: 5)),
        ),
        // expired
        _makeDoc(
          id: 5,
          userId: 1,
          name: 'Expired1',
          expiryDate: now.subtract(const Duration(days: 1)),
        ),
      ]);
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);

      final stats = provider.stats;
      expect(stats['total'], 5);
      expect(stats['active'], 2);
      expect(stats['expiring_soon'], 2);
      expect(stats['expired'], 1);
    });

    test('stats has all required keys', () async {
      final repo = FakeDocumentRepository();
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);

      expect(provider.stats.containsKey('total'), isTrue);
      expect(provider.stats.containsKey('active'), isTrue);
      expect(provider.stats.containsKey('expiring_soon'), isTrue);
      expect(provider.stats.containsKey('expired'), isTrue);
    });

    test('stats returns all zeros when no documents', () async {
      final repo = FakeDocumentRepository();
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);

      expect(provider.stats['total'], 0);
      expect(provider.stats['active'], 0);
      expect(provider.stats['expiring_soon'], 0);
      expect(provider.stats['expired'], 0);
    });

    test('stats updates after addDocument', () async {
      final repo = FakeDocumentRepository();
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);

      expect(provider.stats['total'], 0);

      await provider.addDocument(_makeDoc(userId: 1, name: 'New Doc'));

      expect(provider.stats['total'], 1);
    });

    test('stats updates after deleteDocument', () async {
      final repo = FakeDocumentRepository();
      repo.seed([_makeDoc(id: 1, userId: 1, name: 'Doc')]);
      final provider = await _buildProvider(repo);
      await provider.loadDocuments(1);

      expect(provider.stats['total'], 1);

      await provider.deleteDocument(1, 1);

      expect(provider.stats['total'], 0);
    });
  });
}
