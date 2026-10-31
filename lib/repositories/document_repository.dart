import '../database/app_database.dart';
import '../models/document_model.dart';

class DocumentRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<int> addDocument(DocumentModel doc) async {
    return _db.insert('documents', doc.toMap());
  }

  Future<List<DocumentModel>> getDocumentsByUser(int userId) async {
    final maps = await _db.query(
      'documents',
      where: 'user_id = ? AND is_deleted = 0',
      whereArgs: [userId],
      orderBy: 'date_added DESC',
    );
    return maps.map(DocumentModel.fromMap).toList();
  }

  Future<DocumentModel?> getDocumentById(int id) async {
    final maps = await _db.query(
      'documents',
      where: 'id = ? AND is_deleted = 0',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return DocumentModel.fromMap(maps.first);
  }

  Future<List<DocumentModel>> getDocumentsByCategory(
    int userId,
    String category,
  ) async {
    final maps = await _db.query(
      'documents',
      where: 'user_id = ? AND category = ? AND is_deleted = 0',
      whereArgs: [userId, category],
      orderBy: 'name ASC',
    );
    return maps.map(DocumentModel.fromMap).toList();
  }

  Future<List<DocumentModel>> getExpiringDocuments(
    int userId, {
    int withinDays = 30,
  }) async {
    final today = DateTime.now();
    final limit = today.add(Duration(days: withinDays));
    final maps = await _db.rawQuery(
      '''
      SELECT * FROM documents
      WHERE user_id = ?
        AND is_deleted = 0
        AND expiry_date IS NOT NULL
        AND expiry_date >= ?
        AND expiry_date <= ?
      ORDER BY expiry_date ASC
      ''',
      [
        userId,
        today.toIso8601String().substring(0, 10),
        limit.toIso8601String().substring(0, 10),
      ],
    );
    return maps.map(DocumentModel.fromMap).toList();
  }

  Future<List<DocumentModel>> getExpiredDocuments(int userId) async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final maps = await _db.rawQuery(
      '''
      SELECT * FROM documents
      WHERE user_id = ?
        AND is_deleted = 0
        AND expiry_date IS NOT NULL
        AND expiry_date < ?
      ORDER BY expiry_date DESC
      ''',
      [userId, today],
    );
    return maps.map(DocumentModel.fromMap).toList();
  }

  Future<List<DocumentModel>> searchDocuments(
    int userId,
    String query,
  ) async {
    final q = '%${query.toLowerCase()}%';
    final maps = await _db.rawQuery(
      '''
      SELECT * FROM documents
      WHERE user_id = ?
        AND is_deleted = 0
        AND (
          LOWER(name) LIKE ? OR
          LOWER(category) LIKE ? OR
          LOWER(tags) LIKE ? OR
          LOWER(description) LIKE ?
        )
      ORDER BY name ASC
      ''',
      [userId, q, q, q, q],
    );
    return maps.map(DocumentModel.fromMap).toList();
  }

  Future<int> updateDocument(DocumentModel doc) async {
    return _db.update(
      'documents',
      doc.toMap(),
      where: 'id = ?',
      whereArgs: [doc.id],
    );
  }

  /// Soft delete — marks is_deleted=1 to preserve foreign key relationships
  Future<int> softDeleteDocument(int id) async {
    return _db.update(
      'documents',
      {'is_deleted': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> hardDeleteDocument(int id) async {
    return _db.delete('documents', where: 'id = ?', whereArgs: [id]);
  }

  Future<Map<String, int>> getDocumentStatsByUser(int userId) async {
    final result = await _db.rawQuery(
      '''
      SELECT
        COUNT(*) as total,
        SUM(CASE WHEN expiry_date IS NULL OR expiry_date >= date('now', '+30 days') THEN 1 ELSE 0 END) as active,
        SUM(CASE WHEN expiry_date IS NOT NULL AND expiry_date >= date('now') AND expiry_date < date('now', '+30 days') THEN 1 ELSE 0 END) as expiring_soon,
        SUM(CASE WHEN expiry_date IS NOT NULL AND expiry_date < date('now') THEN 1 ELSE 0 END) as expired
      FROM documents
      WHERE user_id = ? AND is_deleted = 0
      ''',
      [userId],
    );
    final row = result.first;
    return {
      'total': (row['total'] as int?) ?? 0,
      'active': (row['active'] as int?) ?? 0,
      'expiring_soon': (row['expiring_soon'] as int?) ?? 0,
      'expired': (row['expired'] as int?) ?? 0,
    };
  }
}
