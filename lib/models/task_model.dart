import '../core/utils/date_utils.dart' as du;

class TaskModel {
  final int? id;
  final int userId;
  final String title;
  final String? description;
  final DateTime? deadline;
  final String priority; // 'Low' | 'Medium' | 'High'
  final bool isCompleted;
  final DateTime createdAt;

  TaskModel({
    this.id,
    required this.userId,
    required this.title,
    this.description,
    this.deadline,
    this.priority = 'Medium',
    this.isCompleted = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isOverdue {
    if (deadline == null || isCompleted) return false;
    return deadline!.isBefore(DateTime.now());
  }

  int get priorityOrder {
    switch (priority) {
      case 'High':
        return 0;
      case 'Medium':
        return 1;
      default:
        return 2;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'title': title,
      'description': description,
      'deadline':
          deadline != null ? du.DateUtils.formatDb(deadline!) : null,
      'priority': priority,
      'is_completed': isCompleted ? 1 : 0,
      'created_at': du.DateUtils.formatDb(createdAt),
    };
  }

  factory TaskModel.fromMap(Map<String, dynamic> map) {
    return TaskModel(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      title: map['title'] as String,
      description: map['description'] as String?,
      deadline: du.DateUtils.parseDb(map['deadline'] as String?),
      priority: map['priority'] as String? ?? 'Medium',
      isCompleted: (map['is_completed'] as int? ?? 0) == 1,
      createdAt:
          du.DateUtils.parseDb(map['created_at'] as String?) ?? DateTime.now(),
    );
  }

  TaskModel copyWith({
    int? id,
    int? userId,
    String? title,
    String? description,
    DateTime? deadline,
    String? priority,
    bool? isCompleted,
  }) {
    return TaskModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      deadline: deadline ?? this.deadline,
      priority: priority ?? this.priority,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt,
    );
  }
}

class ImportantDateModel {
  final int? id;
  final int userId;
  final String title;
  final String type; // 'Birthday', 'Anniversary', etc.
  final DateTime date;
  final String? notes;
  final bool isRecurringAnnually;
  final DateTime createdAt;

  ImportantDateModel({
    this.id,
    required this.userId,
    required this.title,
    required this.type,
    required this.date,
    this.notes,
    this.isRecurringAnnually = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Next occurrence of this date (handles annual recurrence)
  DateTime get nextOccurrence {
    final now = DateTime.now();
    var next = DateTime(now.year, date.month, date.day);
    if (next.isBefore(now)) {
      next = DateTime(now.year + 1, date.month, date.day);
    }
    return next;
  }

  int get daysUntilNext => du.DateUtils.daysUntil(nextOccurrence);

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'title': title,
      'type': type,
      'date': du.DateUtils.formatDb(date),
      'notes': notes,
      'is_recurring_annually': isRecurringAnnually ? 1 : 0,
      'created_at': du.DateUtils.formatDb(createdAt),
    };
  }

  factory ImportantDateModel.fromMap(Map<String, dynamic> map) {
    return ImportantDateModel(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      title: map['title'] as String,
      type: map['type'] as String,
      date: du.DateUtils.parseDb(map['date'] as String?) ?? DateTime.now(),
      notes: map['notes'] as String?,
      isRecurringAnnually: (map['is_recurring_annually'] as int? ?? 1) == 1,
      createdAt:
          du.DateUtils.parseDb(map['created_at'] as String?) ?? DateTime.now(),
    );
  }

  ImportantDateModel copyWith({
    int? id,
    String? title,
    String? type,
    DateTime? date,
    String? notes,
    bool? isRecurringAnnually,
  }) {
    return ImportantDateModel(
      id: id ?? this.id,
      userId: userId,
      title: title ?? this.title,
      type: type ?? this.type,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      isRecurringAnnually: isRecurringAnnually ?? this.isRecurringAnnually,
      createdAt: createdAt,
    );
  }
}

class NoteModel {
  final int? id;
  final int userId;
  final String title;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;

  NoteModel({
    this.id,
    required this.userId,
    required this.title,
    required this.content,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'title': title,
      'content': content,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory NoteModel.fromMap(Map<String, dynamic> map) {
    return NoteModel(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      title: map['title'] as String,
      content: map['content'] as String,
      createdAt: DateTime.parse(
        map['created_at'] as String? ?? DateTime.now().toIso8601String(),
      ),
      updatedAt: DateTime.parse(
        map['updated_at'] as String? ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  NoteModel copyWith({int? id, String? title, String? content}) {
    return NoteModel(
      id: id ?? this.id,
      userId: userId,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
