import 'package:flutter_test/flutter_test.dart';
import 'package:life_vault/models/document_model.dart';
import 'package:life_vault/core/utils/date_utils.dart' as du;

void main() {
  // ─── Helpers ─────────────────────────────────────────────────────────────

  DocumentModel _minimal({String? tags}) => DocumentModel(
        userId: 1,
        name: 'Doc',
        category: 'Other Documents',
        tags: tags,
      );

  // ─── toMap / fromMap round-trip ───────────────────────────────────────────

  group('DocumentModel serialization — round-trip', () {
    test('all fields populated', () {
      final dateAdded = DateTime(2024, 3, 15);
      final issueDate = DateTime(2022, 6, 1);
      final expiryDate = DateTime(2030, 12, 31);

      final doc = DocumentModel(
        id: 99,
        userId: 7,
        name: 'Passport',
        category: 'Identity Documents',
        description: 'International passport',
        filePath: '/docs/passport.pdf',
        fileType: 'pdf',
        issueDate: issueDate,
        expiryDate: expiryDate,
        dateAdded: dateAdded,
        tags: 'travel,identity,official',
        isDeleted: false,
      );

      final restored = DocumentModel.fromMap(doc.toMap());

      expect(restored.id, doc.id);
      expect(restored.userId, doc.userId);
      expect(restored.name, doc.name);
      expect(restored.category, doc.category);
      expect(restored.description, doc.description);
      expect(restored.filePath, doc.filePath);
      expect(restored.fileType, doc.fileType);
      // dates are stored as yyyy-MM-dd strings, so only date part survives
      expect(restored.issueDate, DateTime(2022, 6, 1));
      expect(restored.expiryDate, DateTime(2030, 12, 31));
      expect(restored.dateAdded, DateTime(2024, 3, 15));
      expect(restored.tags, doc.tags);
      expect(restored.isDeleted, doc.isDeleted);
    });

    test('all optional fields null (minimal document)', () {
      final doc = DocumentModel(
        userId: 2,
        name: 'Birth Certificate',
        category: 'Identity Documents',
        dateAdded: DateTime(2025, 1, 1),
      );

      final restored = DocumentModel.fromMap(doc.toMap());

      expect(restored.id, isNull);
      expect(restored.userId, 2);
      expect(restored.name, 'Birth Certificate');
      expect(restored.description, isNull);
      expect(restored.filePath, isNull);
      expect(restored.fileType, isNull);
      expect(restored.issueDate, isNull);
      expect(restored.expiryDate, isNull);
      expect(restored.tags, isNull);
      expect(restored.isDeleted, isFalse);
    });

    test('partial — only description set', () {
      final doc = DocumentModel(
        userId: 3,
        name: 'Insurance Policy',
        category: 'Financial Documents',
        description: 'Home insurance policy document',
        dateAdded: DateTime(2025, 5, 20),
      );

      final restored = DocumentModel.fromMap(doc.toMap());

      expect(restored.description, 'Home insurance policy document');
      expect(restored.filePath, isNull);
      expect(restored.tags, isNull);
      expect(restored.issueDate, isNull);
      expect(restored.expiryDate, isNull);
    });

    test('partial — only file fields set', () {
      final doc = DocumentModel(
        userId: 4,
        name: 'Scan',
        category: 'Medical Records',
        filePath: '/docs/scan.jpg',
        fileType: 'image',
        dateAdded: DateTime(2025, 5, 20),
      );

      final restored = DocumentModel.fromMap(doc.toMap());

      expect(restored.filePath, '/docs/scan.jpg');
      expect(restored.fileType, 'image');
      expect(restored.description, isNull);
      expect(restored.tags, isNull);
    });

    test('partial — only dates set', () {
      final doc = DocumentModel(
        userId: 5,
        name: 'Diploma',
        category: 'Academic Documents',
        issueDate: DateTime(2020, 7, 10),
        expiryDate: DateTime(2099, 1, 1),
        dateAdded: DateTime(2025, 5, 20),
      );

      final restored = DocumentModel.fromMap(doc.toMap());

      expect(restored.issueDate, DateTime(2020, 7, 10));
      expect(restored.expiryDate, DateTime(2099, 1, 1));
      expect(restored.filePath, isNull);
      expect(restored.description, isNull);
    });

    test('partial — only tags set', () {
      final doc = DocumentModel(
        userId: 6,
        name: 'Contract',
        category: 'Legal Documents',
        tags: 'legal,signed',
        dateAdded: DateTime(2025, 5, 20),
      );

      final restored = DocumentModel.fromMap(doc.toMap());

      expect(restored.tags, 'legal,signed');
      expect(restored.filePath, isNull);
      expect(restored.description, isNull);
    });

    test('isDeleted = true persists and restores correctly', () {
      final doc = DocumentModel(
        userId: 1,
        name: 'Deleted Doc',
        category: 'Other Documents',
        isDeleted: true,
        dateAdded: DateTime(2025, 1, 1),
      );

      final restored = DocumentModel.fromMap(doc.toMap());
      expect(restored.isDeleted, isTrue);
    });

    test('id is omitted from toMap when null', () {
      final doc = DocumentModel(
        userId: 1,
        name: 'New Doc',
        category: 'Other Documents',
        dateAdded: DateTime(2025, 1, 1),
      );

      final map = doc.toMap();
      expect(map.containsKey('id'), isFalse);
    });

    test('id is included in toMap when set', () {
      final doc = DocumentModel(
        id: 55,
        userId: 1,
        name: 'Existing Doc',
        category: 'Other Documents',
        dateAdded: DateTime(2025, 1, 1),
      );

      final map = doc.toMap();
      expect(map['id'], 55);
    });
  });

  // ─── tagList ─────────────────────────────────────────────────────────────

  group('DocumentModel.tagList', () {
    test('null tags → empty list', () {
      expect(_minimal().tagList, isEmpty);
    });

    test('empty string tags → empty list', () {
      expect(_minimal(tags: '').tagList, isEmpty);
    });

    test('single tag → list with one element', () {
      expect(_minimal(tags: 'travel').tagList, ['travel']);
    });

    test('comma-separated tags → trimmed list', () {
      expect(
        _minimal(tags: 'alpha, beta, gamma').tagList,
        ['alpha', 'beta', 'gamma'],
      );
    });

    test('tags without spaces between commas → trimmed list', () {
      expect(
        _minimal(tags: 'a,b,c').tagList,
        ['a', 'b', 'c'],
      );
    });

    test('whitespace-heavy tags are trimmed', () {
      final doc = _minimal(tags: '  foo ,  bar  , baz  ');
      expect(doc.tagList, ['foo', 'bar', 'baz']);
    });
  });

  // ─── hasFile ─────────────────────────────────────────────────────────────

  group('DocumentModel.hasFile', () {
    test('null filePath → false', () {
      expect(_minimal().hasFile, isFalse);
    });

    test('empty string filePath → false', () {
      final doc = DocumentModel(
        userId: 1,
        name: 'Doc',
        category: 'Other Documents',
        filePath: '',
      );
      expect(doc.hasFile, isFalse);
    });

    test('non-empty filePath → true', () {
      final doc = DocumentModel(
        userId: 1,
        name: 'Doc',
        category: 'Other Documents',
        filePath: '/storage/doc.pdf',
      );
      expect(doc.hasFile, isTrue);
    });
  });

  // ─── isPdf / isImage ─────────────────────────────────────────────────────

  group('DocumentModel.isPdf / isImage', () {
    test('fileType = "pdf" → isPdf true, isImage false', () {
      final doc = DocumentModel(
        userId: 1,
        name: 'Doc',
        category: 'Other Documents',
        fileType: 'pdf',
      );
      expect(doc.isPdf, isTrue);
      expect(doc.isImage, isFalse);
    });

    test('fileType = "image" → isImage true, isPdf false', () {
      final doc = DocumentModel(
        userId: 1,
        name: 'Doc',
        category: 'Other Documents',
        fileType: 'image',
      );
      expect(doc.isImage, isTrue);
      expect(doc.isPdf, isFalse);
    });

    test('fileType null → both false', () {
      expect(_minimal().isPdf, isFalse);
      expect(_minimal().isImage, isFalse);
    });

    test('fileType = "pdf" and filePath set → hasFile and isPdf both true', () {
      final doc = DocumentModel(
        userId: 1,
        name: 'Doc',
        category: 'Other Documents',
        filePath: '/docs/file.pdf',
        fileType: 'pdf',
      );
      expect(doc.hasFile, isTrue);
      expect(doc.isPdf, isTrue);
      expect(doc.isImage, isFalse);
    });
  });

  // ─── expiryStatus ─────────────────────────────────────────────────────────

  group('DocumentModel.expiryStatus', () {
    test('no expiry date → noExpiry', () {
      expect(_minimal().expiryStatus, du.ExpiryStatus.noExpiry);
    });

    test('expiry in the past (yesterday) → expired', () {
      final doc = DocumentModel(
        userId: 1,
        name: 'D',
        category: 'Other Documents',
        expiryDate: DateTime.now().subtract(const Duration(days: 1)),
      );
      expect(doc.expiryStatus, du.ExpiryStatus.expired);
    });

    test('expiry far in the past → expired', () {
      final doc = DocumentModel(
        userId: 1,
        name: 'D',
        category: 'Other Documents',
        expiryDate: DateTime(2000, 1, 1),
      );
      expect(doc.expiryStatus, du.ExpiryStatus.expired);
    });

    test('expiry today → expiringSoon', () {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final doc = DocumentModel(
        userId: 1,
        name: 'D',
        category: 'Other Documents',
        expiryDate: today,
      );
      expect(doc.expiryStatus, du.ExpiryStatus.expiringSoon);
    });

    test('expiry 30 days from now → expiringSoon', () {
      final doc = DocumentModel(
        userId: 1,
        name: 'D',
        category: 'Other Documents',
        expiryDate: DateTime.now().add(const Duration(days: 30)),
      );
      expect(doc.expiryStatus, du.ExpiryStatus.expiringSoon);
    });

    test('expiry 31 days from now → active', () {
      final doc = DocumentModel(
        userId: 1,
        name: 'D',
        category: 'Other Documents',
        expiryDate: DateTime.now().add(const Duration(days: 31)),
      );
      expect(doc.expiryStatus, du.ExpiryStatus.active);
    });

    test('expiry far in the future → active', () {
      final doc = DocumentModel(
        userId: 1,
        name: 'D',
        category: 'Other Documents',
        expiryDate: DateTime(2099, 12, 31),
      );
      expect(doc.expiryStatus, du.ExpiryStatus.active);
    });
  });

  // ─── daysUntilExpiry ──────────────────────────────────────────────────────

  group('DocumentModel.daysUntilExpiry', () {
    test('no expiry date → null', () {
      expect(_minimal().daysUntilExpiry, isNull);
    });

    test('expiry today → 0', () {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final doc = DocumentModel(
        userId: 1,
        name: 'D',
        category: 'Other Documents',
        expiryDate: today,
      );
      expect(doc.daysUntilExpiry, 0);
    });

    test('expiry tomorrow → 1', () {
      final doc = DocumentModel(
        userId: 1,
        name: 'D',
        category: 'Other Documents',
        expiryDate: DateTime.now().add(const Duration(days: 1)),
      );
      expect(doc.daysUntilExpiry, 1);
    });

    test('expiry yesterday → -1', () {
      final doc = DocumentModel(
        userId: 1,
        name: 'D',
        category: 'Other Documents',
        expiryDate: DateTime.now().subtract(const Duration(days: 1)),
      );
      expect(doc.daysUntilExpiry, -1);
    });

    test('future expiry matches daysUntil calculation', () {
      final targetDate = DateTime.now().add(const Duration(days: 90));
      final doc = DocumentModel(
        userId: 1,
        name: 'D',
        category: 'Other Documents',
        expiryDate: targetDate,
      );
      expect(doc.daysUntilExpiry, du.DateUtils.daysUntil(targetDate));
    });
  });

  // ─── copyWith ────────────────────────────────────────────────────────────

  group('DocumentModel.copyWith', () {
    test('copyWith preserves all unchanged fields', () {
      final original = DocumentModel(
        id: 1,
        userId: 5,
        name: 'Original',
        category: 'Legal Documents',
        description: 'Original desc',
        filePath: '/path/file.pdf',
        fileType: 'pdf',
        tags: 'a,b',
        isDeleted: false,
        dateAdded: DateTime(2025, 1, 1),
      );

      final copy = original.copyWith(name: 'Updated');

      expect(copy.name, 'Updated');
      expect(copy.id, 1);
      expect(copy.userId, 5);
      expect(copy.category, 'Legal Documents');
      expect(copy.description, 'Original desc');
      expect(copy.filePath, '/path/file.pdf');
      expect(copy.fileType, 'pdf');
      expect(copy.tags, 'a,b');
      expect(copy.isDeleted, isFalse);
    });

    test('copyWith can update multiple fields', () {
      final original = DocumentModel(
        userId: 1,
        name: 'Old Name',
        category: 'Other Documents',
      );

      final copy = original.copyWith(
        name: 'New Name',
        category: 'Identity Documents',
        isDeleted: true,
      );

      expect(copy.name, 'New Name');
      expect(copy.category, 'Identity Documents');
      expect(copy.isDeleted, isTrue);
    });
  });
}
