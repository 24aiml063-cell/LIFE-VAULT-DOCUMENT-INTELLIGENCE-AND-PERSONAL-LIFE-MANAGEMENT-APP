import '../core/utils/date_utils.dart' as du;

class ReminderModel {
  final int? id;
  final int userId;
  final int? documentId; // Optional: linked document
  final String title;
  final String? notes;
  final DateTime remindAt;
  final bool isCompleted;
  final String reminderType; // 'document_expiry' | 'custom'
  final DateTime createdAt;

  ReminderModel({
    this.id,
    required this.userId,
    this.documentId,
    required this.title,
    this.notes,
    required this.remindAt,
    this.isCompleted = false,
    this.reminderType = 'custom',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isPast => remindAt.isBefore(DateTime.now());
  bool get isUpcoming => !isPast && !isCompleted;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'document_id': documentId,
      'title': title,
      'notes': notes,
      'remind_at': remindAt.toIso8601String(),
      'is_completed': isCompleted ? 1 : 0,
      'reminder_type': reminderType,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ReminderModel.fromMap(Map<String, dynamic> map) {
    return ReminderModel(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      documentId: map['document_id'] as int?,
      title: map['title'] as String,
      notes: map['notes'] as String?,
      remindAt: DateTime.parse(map['remind_at'] as String),
      isCompleted: (map['is_completed'] as int? ?? 0) == 1,
      reminderType: map['reminder_type'] as String? ?? 'custom',
      createdAt: DateTime.parse(
        map['created_at'] as String? ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  ReminderModel copyWith({
    int? id,
    int? userId,
    int? documentId,
    String? title,
    String? notes,
    DateTime? remindAt,
    bool? isCompleted,
    String? reminderType,
  }) {
    return ReminderModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      documentId: documentId ?? this.documentId,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      remindAt: remindAt ?? this.remindAt,
      isCompleted: isCompleted ?? this.isCompleted,
      reminderType: reminderType ?? this.reminderType,
      createdAt: createdAt,
    );
  }
}
