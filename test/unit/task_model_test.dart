import 'package:flutter_test/flutter_test.dart';
import 'package:life_vault/models/task_model.dart';

void main() {
  group('TaskModel.isOverdue', () {
    test('deadline in the past + not completed → isOverdue true', () {
      final task = TaskModel(
        userId: 1,
        title: 'Overdue task',
        deadline: DateTime.now().subtract(const Duration(days: 1)),
        isCompleted: false,
      );
      expect(task.isOverdue, isTrue);
    });

    test('completed task with past deadline → isOverdue false', () {
      final task = TaskModel(
        userId: 1,
        title: 'Completed task',
        deadline: DateTime.now().subtract(const Duration(days: 10)),
        isCompleted: true,
      );
      expect(task.isOverdue, isFalse);
    });

    test('deadline in the future + not completed → isOverdue false', () {
      final task = TaskModel(
        userId: 1,
        title: 'Future task',
        deadline: DateTime.now().add(const Duration(days: 5)),
        isCompleted: false,
      );
      expect(task.isOverdue, isFalse);
    });

    test('no deadline → isOverdue false', () {
      final task = TaskModel(
        userId: 1,
        title: 'No deadline task',
        isCompleted: false,
      );
      expect(task.isOverdue, isFalse);
    });
  });

  group('TaskModel.priorityOrder', () {
    test('High priority → order 0 (highest)', () {
      final task = TaskModel(userId: 1, title: 'T', priority: 'High');
      expect(task.priorityOrder, 0);
    });

    test('Medium priority → order 1', () {
      final task = TaskModel(userId: 1, title: 'T', priority: 'Medium');
      expect(task.priorityOrder, 1);
    });

    test('Low priority → order 2 (lowest)', () {
      final task = TaskModel(userId: 1, title: 'T', priority: 'Low');
      expect(task.priorityOrder, 2);
    });
  });

  group('TaskModel serialization', () {
    test('toMap / fromMap round-trip — all fields populated', () {
      final now = DateTime(2026, 10, 31);
      final deadline = DateTime(2026, 11, 15);
      final task = TaskModel(
        id: 5,
        userId: 1,
        title: 'Complete report',
        description: 'Monthly finance report',
        deadline: deadline,
        priority: 'High',
        isCompleted: false,
        createdAt: now,
      );

      final map = task.toMap();
      final restored = TaskModel.fromMap(map);

      expect(restored.id, task.id);
      expect(restored.title, task.title);
      expect(restored.description, task.description);
      expect(restored.priority, task.priority);
      expect(restored.isCompleted, task.isCompleted);
      // deadline is stored as yyyy-MM-dd so only date part survives
      expect(restored.deadline, DateTime(2026, 11, 15));
    });

    test('toMap / fromMap — null deadline', () {
      final task = TaskModel(
        userId: 1,
        title: 'No deadline task',
        priority: 'Low',
      );
      final map = task.toMap();
      final restored = TaskModel.fromMap(map);
      expect(restored.deadline, isNull);
      expect(restored.isOverdue, isFalse);
    });

    test('toMap / fromMap — null description', () {
      final task = TaskModel(
        userId: 2,
        title: 'Minimal task',
        priority: 'Medium',
        deadline: DateTime(2099, 1, 1),
      );
      final map = task.toMap();
      final restored = TaskModel.fromMap(map);
      expect(restored.description, isNull);
      expect(restored.deadline, DateTime(2099, 1, 1));
    });

    test('toMap / fromMap — isCompleted = true persists correctly', () {
      final task = TaskModel(
        userId: 3,
        title: 'Done task',
        priority: 'Low',
        isCompleted: true,
        deadline: DateTime(2025, 6, 1),
      );
      final map = task.toMap();
      final restored = TaskModel.fromMap(map);
      expect(restored.isCompleted, isTrue);
      expect(restored.isOverdue, isFalse); // completed → never overdue
    });

    test('toMap — id omitted when null', () {
      final task = TaskModel(userId: 1, title: 'New task');
      final map = task.toMap();
      expect(map.containsKey('id'), isFalse);
    });

    test('toMap — id included when set', () {
      final task = TaskModel(id: 42, userId: 1, title: 'Existing task');
      final map = task.toMap();
      expect(map['id'], 42);
    });

    test('toMap / fromMap — default priority is Medium', () {
      final task = TaskModel(userId: 1, title: 'Default priority task');
      final restored = TaskModel.fromMap(task.toMap());
      expect(restored.priority, 'Medium');
    });
  });

  group('TaskModel.copyWith', () {
    test('copyWith preserves all unchanged fields', () {
      final original = TaskModel(
        id: 10,
        userId: 5,
        title: 'Original title',
        description: 'Some description',
        deadline: DateTime(2027, 3, 20),
        priority: 'High',
        isCompleted: false,
        createdAt: DateTime(2025, 1, 1),
      );

      final copy = original.copyWith(title: 'Updated title');

      expect(copy.title, 'Updated title');
      expect(copy.id, 10);
      expect(copy.userId, 5);
      expect(copy.description, 'Some description');
      expect(copy.deadline, DateTime(2027, 3, 20));
      expect(copy.priority, 'High');
      expect(copy.isCompleted, isFalse);
      expect(copy.createdAt, DateTime(2025, 1, 1));
    });

    test('copyWith can update isCompleted to true', () {
      final original = TaskModel(
        userId: 1,
        title: 'Pending task',
        isCompleted: false,
        deadline: DateTime.now().subtract(const Duration(days: 1)),
      );

      expect(original.isOverdue, isTrue);

      final completed = original.copyWith(isCompleted: true);

      expect(completed.isCompleted, isTrue);
      expect(completed.isOverdue, isFalse); // completed → not overdue
    });

    test('copyWith can update priority', () {
      final original = TaskModel(
        userId: 1,
        title: 'Task',
        priority: 'Low',
      );

      final updated = original.copyWith(priority: 'High');

      expect(updated.priority, 'High');
      expect(updated.priorityOrder, 0);
    });

    test('copyWith can update deadline', () {
      final original = TaskModel(
        userId: 1,
        title: 'Task',
        deadline: DateTime(2025, 1, 1),
      );

      final newDeadline = DateTime(2099, 12, 31);
      final updated = original.copyWith(deadline: newDeadline);

      expect(updated.deadline, newDeadline);
    });
  });

  group('TaskModel sort order', () {
    test('tasks sort High before Medium before Low', () {
      final tasks = [
        TaskModel(userId: 1, title: 'Low task', priority: 'Low'),
        TaskModel(userId: 1, title: 'High task', priority: 'High'),
        TaskModel(userId: 1, title: 'Medium task', priority: 'Medium'),
      ];

      tasks.sort((a, b) {
        if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
        return a.priorityOrder.compareTo(b.priorityOrder);
      });

      expect(tasks[0].priority, 'High');
      expect(tasks[1].priority, 'Medium');
      expect(tasks[2].priority, 'Low');
    });

    test('completed tasks sort after pending tasks', () {
      final tasks = [
        TaskModel(
            userId: 1, title: 'Completed', priority: 'High', isCompleted: true),
        TaskModel(
            userId: 1, title: 'Pending', priority: 'Low', isCompleted: false),
      ];

      tasks.sort((a, b) {
        if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
        return a.priorityOrder.compareTo(b.priorityOrder);
      });

      expect(tasks[0].isCompleted, isFalse);
      expect(tasks[1].isCompleted, isTrue);
    });
  });

  group('ImportantDateModel.nextOccurrence', () {
    test('date in the past → nextOccurrence is in the future', () {
      // Birthday stored as past date
      final pastDate = DateTime(2000, 5, 15); // May 15, year 2000
      final model = ImportantDateModel(
        userId: 1,
        title: 'Birthday',
        type: 'Birthday',
        date: pastDate,
        isRecurringAnnually: true,
      );

      expect(model.nextOccurrence.isAfter(DateTime.now()) ||
          model.nextOccurrence.isAtSameMomentAs(
              DateTime(DateTime.now().year, pastDate.month, pastDate.day)),
          isTrue);
    });

    test('nextOccurrence advances year when this year has passed', () {
      final now = DateTime.now();
      // Use Jan 1 of this year — which is always in the past by Oct 31
      final pastThisYear = DateTime(now.year, 1, 1);
      final model = ImportantDateModel(
        userId: 1,
        title: 'New Year',
        type: 'Holiday',
        date: pastThisYear,
        isRecurringAnnually: true,
      );

      // nextOccurrence should be Jan 1 of next year
      expect(model.nextOccurrence.year, now.year + 1);
      expect(model.nextOccurrence.month, 1);
      expect(model.nextOccurrence.day, 1);
    });

    test('daysUntilNext is always >= 0', () {
      final pastDate = DateTime(2000, 3, 10);
      final model = ImportantDateModel(
        userId: 1,
        title: 'Anniversary',
        type: 'Anniversary',
        date: pastDate,
      );

      expect(model.daysUntilNext, greaterThanOrEqualTo(0));
    });
  });
}
