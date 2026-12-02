import 'package:flutter/material.dart';
import '../../models/reminder_model.dart';
import '../../core/utils/date_utils.dart' as du;
import '../../app/theme.dart';

/// A [Card] that displays a [ReminderModel] with complete and delete actions.
///
/// Requirements: 7.6, 7.7
class ReminderCard extends StatelessWidget {
  final ReminderModel reminder;

  /// Called when the user taps the complete (check) button.
  final VoidCallback? onComplete;

  /// Called when the user taps the delete (trash) button.
  final VoidCallback? onDelete;

  /// Optional name of the linked document (when [reminder.documentId] != null).
  final String? documentName;

  const ReminderCard({
    super.key,
    required this.reminder,
    this.onComplete,
    this.onDelete,
    this.documentName,
  });

  @override
  Widget build(BuildContext context) {
    final isOverdue = reminder.isPast && !reminder.isCompleted;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Overdue accent bar ─────────────────────────────────────
            if (isOverdue)
              Container(
                width: 4,
                height: 60,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: AppTheme.errorRed,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            // ── Content ────────────────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    reminder.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: isOverdue ? AppTheme.errorRed : null,
                      decoration: reminder.isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  // Remind-at date/time
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 13,
                        color: isOverdue
                            ? AppTheme.errorRed
                            : colorScheme.onSurface.withOpacity(0.55),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        du.DateUtils.formatDisplayWithTime(reminder.remindAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: isOverdue
                              ? AppTheme.errorRed
                              : colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                  // Linked document name
                  if (documentName != null && documentName!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.description_outlined,
                          size: 13,
                          color: colorScheme.onSurface.withOpacity(0.55),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            documentName!,
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSurface.withOpacity(0.6),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                  // Overdue label
                  if (isOverdue) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.errorRed.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'Overdue',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.errorRed,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // ── Action buttons ─────────────────────────────────────────
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!reminder.isCompleted && onComplete != null)
                  IconButton(
                    icon: const Icon(Icons.check_circle_outline, size: 20),
                    color: AppTheme.successGreen,
                    tooltip: 'Mark as complete',
                    onPressed: onComplete,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                  ),
                if (onDelete != null)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    color: AppTheme.errorRed.withOpacity(0.8),
                    tooltip: 'Delete reminder',
                    onPressed: onDelete,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
