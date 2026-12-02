import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/reminder_provider.dart';
import '../../../models/reminder_model.dart';
import '../../../core/utils/date_utils.dart' as du;

class ReminderDashboardScreen extends StatelessWidget {
  const ReminderDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReminderProvider>();
    final auth = context.read<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_alert_rounded),
            tooltip: 'Add Reminder',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.addReminder),
          ),
        ],
      ),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                final uid = auth.currentUserId;
                if (uid != null) await provider.loadReminders(uid);
              },
              child: provider.reminders.isEmpty
                  ? _EmptyState()
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                      children: [
                        // ── Upcoming ──
                        if (provider.upcoming.isNotEmpty) ...[
                          _SectionHeader(
                            title: 'Upcoming',
                            count: provider.upcoming.length,
                          ),
                          const SizedBox(height: 8),
                          ...provider.upcoming
                              .map((r) => _ReminderCard(reminder: r)),
                          const SizedBox(height: 20),
                        ],

                        // ── Completed ──
                        if (provider.completed.isNotEmpty) ...[
                          _SectionHeader(
                            title: 'Completed',
                            count: provider.completed.length,
                          ),
                          const SizedBox(height: 8),
                          ...provider.completed
                              .map((r) => _ReminderCard(reminder: r)),
                        ],
                      ],
                    ),
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_reminders',
        onPressed: () => Navigator.pushNamed(context, AppRoutes.addReminder),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }
}

// ─── Reminder Card ────────────────────────────────────────────────────────────

class _ReminderCard extends StatelessWidget {
  final ReminderModel reminder;
  const _ReminderCard({required this.reminder});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<ReminderProvider>();
    final isPast = reminder.remindAt.isBefore(DateTime.now());
    final color = reminder.isCompleted
        ? AppTheme.successGreen
        : isPast
            ? AppTheme.errorRed
            : AppTheme.accentElectricBlue;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onLongPress: () => _showOptions(context, reminder, provider),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Status dot / check ──
              GestureDetector(
                onTap: () async {
                  if (!reminder.isCompleted) {
                    await provider.markCompleted(reminder.id!);
                  }
                },
                child: Container(
                  width: 28,
                  height: 28,
                  margin: const EdgeInsets.only(top: 2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: reminder.isCompleted
                        ? AppTheme.successGreen
                        : Colors.transparent,
                    border: Border.all(
                      color: color,
                      width: 2,
                    ),
                  ),
                  child: reminder.isCompleted
                      ? const Icon(Icons.check_rounded,
                          color: Colors.white, size: 16)
                      : null,
                ),
              ),
              const SizedBox(width: 12),

              // ── Content ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reminder.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        decoration: reminder.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                        color: reminder.isCompleted
                            ? AppTheme.textSecondary
                            : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.schedule_rounded, size: 13, color: color),
                        const SizedBox(width: 4),
                        Text(
                          du.DateUtils.formatDisplayWithTime(reminder.remindAt),
                          style: TextStyle(
                              fontSize: 12,
                              color: color,
                              fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                    if (reminder.notes != null &&
                        reminder.notes!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        reminder.notes!,
                        style: Theme.of(context).textTheme.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (reminder.reminderType == 'document_expiry')
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color:
                              AppTheme.expiringOrange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('Document Expiry',
                            style: TextStyle(
                                fontSize: 10,
                                color: AppTheme.expiringOrange,
                                fontWeight: FontWeight.w600)),
                      ),
                  ],
                ),
              ),

              // ── Menu ──
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded,
                    size: 18, color: AppTheme.textSecondary),
                onSelected: (val) async {
                  if (val == 'complete') {
                    await provider.markCompleted(reminder.id!);
                  } else if (val == 'delete') {
                    await provider.deleteReminder(reminder.id!);
                  }
                },
                itemBuilder: (_) => [
                  if (!reminder.isCompleted)
                    const PopupMenuItem(
                      value: 'complete',
                      child: Row(children: [
                        Icon(Icons.check_circle_rounded,
                            size: 18, color: AppTheme.successGreen),
                        SizedBox(width: 8),
                        Text('Mark Complete'),
                      ]),
                    ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(children: [
                      Icon(Icons.delete_rounded,
                          size: 18, color: AppTheme.errorRed),
                      SizedBox(width: 8),
                      Text('Delete',
                          style: TextStyle(color: AppTheme.errorRed)),
                    ]),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showOptions(BuildContext context, ReminderModel reminder,
      ReminderProvider provider) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!reminder.isCompleted)
              ListTile(
                leading: const Icon(Icons.check_circle_rounded,
                    color: AppTheme.successGreen),
                title: const Text('Mark Complete'),
                onTap: () async {
                  Navigator.pop(context);
                  await provider.markCompleted(reminder.id!);
                },
              ),
            ListTile(
              leading:
                  const Icon(Icons.delete_rounded, color: AppTheme.errorRed),
              title: const Text('Delete',
                  style: TextStyle(color: AppTheme.errorRed)),
              onTap: () async {
                Navigator.pop(context);
                await provider.deleteReminder(reminder.id!);
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Section Header ───────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;
  const _SectionHeader({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: AppTheme.accentElectricBlue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text('$count',
              style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.accentElectricBlue,
                  fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

// ─── Empty State ──────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_none_rounded,
              size: 80, color: AppTheme.textSecondary.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text('No reminders yet',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: AppTheme.textSecondary)),
          const SizedBox(height: 8),
          Text('Tap + to create your first reminder',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}
