import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/document_provider.dart';
import '../../../providers/reminder_provider.dart';
import '../../../providers/task_provider.dart';
import '../../../core/utils/date_utils.dart' as du;
import '../../../models/document_model.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final docProvider = context.watch<DocumentProvider>();
    final reminderProvider = context.watch<ReminderProvider>();
    final taskProvider = context.watch<TaskProvider>();
    final user = auth.currentUser;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          final uid = auth.currentUserId;
          if (uid != null) {
            await Future.wait([
              docProvider.loadDocuments(uid),
              reminderProvider.loadReminders(uid),
              taskProvider.loadAll(uid),
            ]);
          }
        },
        child: CustomScrollView(
          slivers: [
            // ─── App Bar ──────────────────────────────────────────────────
            SliverAppBar(
              expandedHeight: 160,
              floating: false,
              pinned: true,
              backgroundColor: AppTheme.primaryDeepNavy,
              surfaceTintColor: Colors.transparent,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppTheme.primaryDeepNavy,
                        AppTheme.primaryRoyalBlue,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _getGreeting(),
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.7),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      user?.name.split(' ').first ?? 'User',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 24,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Avatar
                              GestureDetector(
                                onTap: () => Navigator.pushNamed(
                                    context, AppRoutes.profile),
                                child: CircleAvatar(
                                  radius: 24,
                                  backgroundColor:
                                      AppTheme.accentElectricBlue,
                                  child: Text(
                                    user?.initials ?? '?',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(0),
                child: Container(
                  height: 20,
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                  ),
                ),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // ─── Stats Row ──────────────────────────────────────────
                  _StatsRow(stats: docProvider.stats),
                  const SizedBox(height: 24),

                  // ─── Quick Actions ──────────────────────────────────────
                  _SectionHeader(
                    title: 'Quick Actions',
                    onSeeAll: null,
                  ),
                  const SizedBox(height: 12),
                  _QuickActions(),
                  const SizedBox(height: 24),

                  // ─── Expiring Soon ───────────────────────────────────────
                  if (docProvider.expiringDocuments.isNotEmpty) ...[
                    _SectionHeader(
                      title: 'Expiring Soon',
                      onSeeAll: () =>
                          Navigator.pushNamed(context, AppRoutes.documents),
                    ),
                    const SizedBox(height: 12),
                    ...docProvider.expiringDocuments
                        .take(3)
                        .map((doc) => _ExpiryDocumentCard(doc: doc)),
                    const SizedBox(height: 24),
                  ],

                  // ─── Recent Documents ────────────────────────────────────
                  _SectionHeader(
                    title: 'Recent Documents',
                    onSeeAll: () =>
                        Navigator.pushNamed(context, AppRoutes.documents),
                  ),
                  const SizedBox(height: 12),
                  if (docProvider.recentDocuments.isEmpty)
                    _EmptyCard(
                      icon: Icons.folder_outlined,
                      message: 'No documents yet.\nTap + to add your first document.',
                    )
                  else
                    ...docProvider.recentDocuments.map(
                      (doc) => _RecentDocCard(doc: doc),
                    ),
                  const SizedBox(height: 24),

                  // ─── Upcoming Reminders ──────────────────────────────────
                  _SectionHeader(
                    title: 'Upcoming Reminders',
                    onSeeAll: () =>
                        Navigator.pushNamed(context, AppRoutes.reminders),
                  ),
                  const SizedBox(height: 12),
                  if (reminderProvider.upcoming.isEmpty)
                    _EmptyCard(
                      icon: Icons.notifications_outlined,
                      message: 'No upcoming reminders.',
                    )
                  else
                    ...reminderProvider.upcoming.take(3).map(
                          (r) => _ReminderCard(title: r.title, remindAt: r.remindAt),
                        ),

                  const SizedBox(height: 24),

                  // ─── Pending Tasks ───────────────────────────────────────
                  _SectionHeader(
                    title: 'Pending Tasks',
                    onSeeAll: () =>
                        Navigator.pushNamed(context, AppRoutes.tasks),
                  ),
                  const SizedBox(height: 12),
                  if (taskProvider.pendingTasks.isEmpty)
                    _EmptyCard(
                      icon: Icons.task_alt_outlined,
                      message: 'No pending tasks.',
                    )
                  else
                    ...taskProvider.pendingTasks.take(3).map(
                          (t) => _TaskTile(title: t.title, priority: t.priority),
                        ),
                ]),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.addDocument),
        tooltip: 'Add Document',
        child: const Icon(Icons.add_rounded, size: 28),
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning,';
    if (hour < 17) return 'Good afternoon,';
    return 'Good evening,';
  }
}

// ─── Stats Row ────────────────────────────────────────────────────────────────

class _StatsRow extends StatelessWidget {
  final Map<String, int> stats;
  const _StatsRow({required this.stats});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatCard(
          label: 'Total',
          value: stats['total'] ?? 0,
          color: AppTheme.primaryRoyalBlue,
          icon: Icons.folder_rounded,
        ),
        const SizedBox(width: 10),
        _StatCard(
          label: 'Active',
          value: stats['active'] ?? 0,
          color: AppTheme.successGreen,
          icon: Icons.check_circle_rounded,
        ),
        const SizedBox(width: 10),
        _StatCard(
          label: 'Expiring',
          value: stats['expiring_soon'] ?? 0,
          color: AppTheme.expiringOrange,
          icon: Icons.timer_rounded,
        ),
        const SizedBox(width: 10),
        _StatCard(
          label: 'Expired',
          value: stats['expired'] ?? 0,
          color: AppTheme.errorRed,
          icon: Icons.error_outline_rounded,
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final IconData icon;
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.15)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(
              '$value',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Quick Actions ────────────────────────────────────────────────────────────

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final actions = [
      _QuickAction('Add Doc', Icons.note_add_rounded, AppRoutes.addDocument,
          AppTheme.accentElectricBlue),
      _QuickAction('Documents', Icons.folder_open_rounded, AppRoutes.documents,
          const Color(0xFF7C3AED)),
      _QuickAction('Reminder', Icons.add_alert_rounded, AppRoutes.addReminder,
          const Color(0xFF0891B2)),
      _QuickAction('AI Chat', Icons.auto_awesome_rounded, AppRoutes.aiAssistant,
          const Color(0xFF059669)),
    ];

    return Row(
      children: actions.map((a) {
        return Expanded(
          child: GestureDetector(
            onTap: () => Navigator.pushNamed(context, a.route),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: a.color.withOpacity(0.09),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: a.color.withOpacity(0.18)),
              ),
              child: Column(
                children: [
                  Icon(a.icon, color: a.color, size: 26),
                  const SizedBox(height: 8),
                  Text(
                    a.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: a.color,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _QuickAction {
  final String label;
  final IconData icon;
  final String route;
  final Color color;
  const _QuickAction(this.label, this.icon, this.route, this.color);
}

// ─── Section Header ───────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onSeeAll;
  const _SectionHeader({required this.title, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        if (onSeeAll != null)
          TextButton(
            onPressed: onSeeAll,
            child: const Text('See all'),
          ),
      ],
    );
  }
}

// ─── Cards ────────────────────────────────────────────────────────────────────

class _ExpiryDocumentCard extends StatelessWidget {
  final DocumentModel doc;
  const _ExpiryDocumentCard({required this.doc});

  @override
  Widget build(BuildContext context) {
    final days = doc.daysUntilExpiry ?? 0;
    final color = days <= 7 ? AppTheme.errorRed : AppTheme.expiringOrange;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.description_rounded, color: color, size: 22),
        ),
        title: Text(doc.name,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text(doc.category,
            style: const TextStyle(fontSize: 12)),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$days d',
            style: TextStyle(
                color: color, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
        onTap: () =>
            Navigator.pushNamed(context, AppRoutes.documentDetail, arguments: doc),
      ),
    );
  }
}

class _RecentDocCard extends StatelessWidget {
  final DocumentModel doc;
  const _RecentDocCard({required this.doc});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppTheme.accentElectricBlue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            doc.isPdf ? Icons.picture_as_pdf_rounded : Icons.description_rounded,
            color: AppTheme.accentElectricBlue,
            size: 22,
          ),
        ),
        title: Text(doc.name,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text(doc.category,
            style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right_rounded, size: 20),
        onTap: () =>
            Navigator.pushNamed(context, AppRoutes.documentDetail, arguments: doc),
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final String title;
  final DateTime remindAt;
  const _ReminderCard({required this.title, required this.remindAt});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppTheme.accentElectricBlue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.notifications_rounded,
              color: AppTheme.accentElectricBlue, size: 22),
        ),
        title: Text(title,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text(du.DateUtils.formatDisplayWithTime(remindAt),
            style: const TextStyle(fontSize: 12)),
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  final String title;
  final String priority;
  const _TaskTile({required this.title, required this.priority});

  Color _priorityColor() {
    switch (priority) {
      case 'High':
        return AppTheme.errorRed;
      case 'Medium':
        return AppTheme.warningAmber;
      default:
        return AppTheme.successGreen;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(left: 4),
          decoration: BoxDecoration(
            color: _priorityColor(),
            shape: BoxShape.circle,
          ),
        ),
        title: Text(title,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
        subtitle: Text(priority,
            style: TextStyle(fontSize: 12, color: _priorityColor())),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final IconData icon;
  final String message;
  const _EmptyCard({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.dividerColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.textSecondary, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
