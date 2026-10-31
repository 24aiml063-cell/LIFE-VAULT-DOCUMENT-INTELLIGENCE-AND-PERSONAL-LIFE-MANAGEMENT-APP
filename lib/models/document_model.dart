import '../core/utils/date_utils.dart' as du;

class DocumentModel {
  final int? id;
  final int userId;
  final String name;
  final String category;
  final String? description;
  final String? filePath;
  final String? fileType; // 'pdf' | 'image'
  final DateTime? issueDate;
  final DateTime? expiryDate;
  final DateTime dateAdded;
  final String? tags; // comma-separated
  final bool isDeleted;

  DocumentModel({
    this.id,
    required this.userId,
    required this.name,
    required this.category,
    this.description,
    this.filePath,
    this.fileType,
    this.issueDate,
    this.expiryDate,
    DateTime? dateAdded,
    this.tags,
    this.isDeleted = false,
  }) : dateAdded = dateAdded ?? DateTime.now();

  // ─── Computed properties ─────────────────────────────────────────────────

  du.ExpiryStatus get expiryStatus => du.DateUtils.expiryStatus(expiryDate);

  String get expiryStatusLabel {
    switch (expiryStatus) {
      case du.ExpiryStatus.active:
        return 'Active';
      case du.ExpiryStatus.expiringSoon:
        return 'Expiring Soon';
      case du.ExpiryStatus.expired:
        return 'Expired';
      case du.ExpiryStatus.noExpiry:
        return 'No Expiry';
    }
  }

  int? get daysUntilExpiry {
    if (expiryDate == null) return null;
    return du.DateUtils.daysUntil(expiryDate!);
  }

  List<String> get tagList {
    if (tags == null || tags!.isEmpty) return [];
    return tags!.split(',').map((t) => t.trim()).toList();
  }

  bool get hasFile => filePath != null && filePath!.isNotEmpty;
  bool get isPdf => fileType == 'pdf';
  bool get isImage => fileType == 'image';

  // ─── Serialization ───────────────────────────────────────────────────────

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'name': name,
      'category': category,
      'description': description,
      'file_path': filePath,
      'file_type': fileType,
      'issue_date':
          issueDate != null ? du.DateUtils.formatDb(issueDate!) : null,
      'expiry_date':
          expiryDate != null ? du.DateUtils.formatDb(expiryDate!) : null,
      'date_added': du.DateUtils.formatDb(dateAdded),
      'tags': tags,
      'is_deleted': isDeleted ? 1 : 0,
    };
  }

  factory DocumentModel.fromMap(Map<String, dynamic> map) {
    return DocumentModel(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      name: map['name'] as String,
      category: map['category'] as String,
      description: map['description'] as String?,
      filePath: map['file_path'] as String?,
      fileType: map['file_type'] as String?,
      issueDate: du.DateUtils.parseDb(map['issue_date'] as String?),
      expiryDate: du.DateUtils.parseDb(map['expiry_date'] as String?),
      dateAdded:
          du.DateUtils.parseDb(map['date_added'] as String?) ?? DateTime.now(),
      tags: map['tags'] as String?,
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
    );
  }

  DocumentModel copyWith({
    int? id,
    int? userId,
    String? name,
    String? category,
    String? description,
    String? filePath,
    String? fileType,
    DateTime? issueDate,
    DateTime? expiryDate,
    DateTime? dateAdded,
    String? tags,
    bool? isDeleted,
  }) {
    return DocumentModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      filePath: filePath ?? this.filePath,
      fileType: fileType ?? this.fileType,
      issueDate: issueDate ?? this.issueDate,
      expiryDate: expiryDate ?? this.expiryDate,
      dateAdded: dateAdded ?? this.dateAdded,
      tags: tags ?? this.tags,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  @override
  String toString() =>
      'DocumentModel(id: $id, name: $name, category: $category)';
}
