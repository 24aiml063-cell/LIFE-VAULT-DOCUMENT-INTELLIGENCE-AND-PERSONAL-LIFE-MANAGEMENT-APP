import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/document_provider.dart';
import '../../../providers/reminder_provider.dart';
import '../../../providers/task_provider.dart';
import '../../../core/widgets/expiry_warning_banner.dart';
import '../../../core/widgets/stats_row.dart';
import '../../../core/widgets/document_list_tile.dart';
import '../../../core/widgets/reminder_card.dart';

/// Main dashboard screen.
///
/// Requirements: 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 14.5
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

    final isLoading = docProvider.state == DocumentLoadState.loading ||
        reminderProvider.isLoading;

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
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _getGreeting(),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.7),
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
                          // Profile avatar button → /profile
                          GestureDetector(
                            onTap: () => Navigator.pushNamed(
                                context, AppRoutes.profile),
                            child: CircleAvatar(
                              radius: 24,
                              backgroundColor: AppTheme.accentElectricBlue,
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

            // ─── Body content ─────────────────────────────────────────────
            SliverToBoxAdapter(
              child: isLoading
                  ? _ShimmerDashboard()
                  : _DashboardContent(
                      docProvider: docProvider,
                      reminderProvider: reminderProvider,
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_dashboard',
        onPressed: () =>
            Navigator.pushNamed(context, AppRoutes.addDocument),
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

// ─── Shimmer loading skeleton ─────────────────────────────────────────────────

class _ShimmerDashboard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final baseColor = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF2A2A2A)
        : const Color(0xFFE0E0E0);
    final highlightColor = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF3A3A3A)
        : const Color(0xFFF5F5F5);

    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Stats row shimmer
            Row(
              children: List.generate(
                4,
                (_) => Expanded(
                  child: Container(
                    margin: const EdgeInsets.all(4),
                    height: 88,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Section header shimmer
            Container(
              width: 140,
              height: 18,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 12),
            // List tiles shimmer
            ...List.generate(
              3,
              (_) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: 160,
              height: 18,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 12),
            ...List.generate(
              3,
              (_) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Loaded dashboard body ────────────────────────────────────────────────────

class _DashboardContent extends StatelessWidget {
  final DocumentProvider docProvider;
  final ReminderProvider reminderProvider;

  const _DashboardContent({
    required this.docProvider,
    required this.reminderProvider,
  });

  @override
  Widget build(BuildContext context) {
    final expiringSoon = docProvider.stats['expiring_soon'] ?? 0;
    final recentDocs = docProvider.recentDocuments;
    final upcomingReminders = reminderProvider.upcomingFive;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── Expiry Warning Banner ──────────────────────────────────
          ExpiryWarningBanner(expiringSoon: expiringSoon),

          const SizedBox(height: 8),

          // ─── Stats Row ──────────────────────────────────────────────
          StatsRow(stats: docProvider.stats),

          const SizedBox(height: 24),

          // ─── Recent Documents ────────────────────────────────────────
          _SectionHeader(
            title: 'Recent Documents',
            onSeeAll: () =>
                Navigator.pushNamed(context, AppRoutes.documents),
          ),
          const SizedBox(height: 8),
          if (recentDocs.isEmpty)
            const _EmptyCard(
              icon: Icons.folder_outlined,
              message:
                  'No documents yet.\nTap + to add your first document.',
            )
          else
            ListView.builder(
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              itemCount: recentDocs.length,
              itemBuilder: (context, index) =>
                  DocumentListTile(document: recentDocs[index]),
            ),

          const SizedBox(height: 24),

          // ─── Upcoming Reminders ──────────────────────────────────────
          _SectionHeader(
            title: 'Upcoming Reminders',
            onSeeAll: () =>
                Navigator.pushNamed(context, AppRoutes.reminders),
          ),
          const SizedBox(height: 8),
          if (upcomingReminders.isEmpty)
            const _EmptyCard(
              icon: Icons.notifications_outlined,
              message: 'No upcoming reminders.',
            )
          else
            Consumer<ReminderProvider>(
              builder: (context, rp, _) => ListView.builder(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                itemCount: upcomingReminders.length,
                itemBuilder: (context, index) {
                  final reminder = upcomingReminders[index];
                  return ReminderCard(
                    reminder: reminder,
                    onComplete: reminder.isCompleted
                        ? null
                        : () => rp.markCompleted(reminder.id!),
                    onDelete: () => rp.deleteReminder(reminder.id!),
                  );
                },
              ),
            ),

          const SizedBox(height: 24),

          // ─── Quick Actions ───────────────────────────────────────────
          const _SectionHeader(
            title: 'Quick Actions',
            onSeeAll: null,
          ),
          const SizedBox(height: 12),
          _QuickActions(),

          const SizedBox(height: 16),
        ],
      ),
    );
  }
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

// ─── Quick Actions ────────────────────────────────────────────────────────────

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        OutlinedButton.icon(
          onPressed: () =>
              Navigator.pushNamed(context, AppRoutes.addDocument),
          icon: const Icon(Icons.note_add_rounded, size: 18),
          label: const Text('Add Document'),
        ),
        OutlinedButton.icon(
          onPressed: () =>
              Navigator.pushNamed(context, AppRoutes.documents),
          icon: const Icon(Icons.folder_open_rounded, size: 18),
          label: const Text('All Documents'),
        ),
        OutlinedButton.icon(
          onPressed: () =>
              Navigator.pushNamed(context, AppRoutes.addReminder),
          icon: const Icon(Icons.add_alert_rounded, size: 18),
          label: const Text('Add Reminder'),
        ),
        OutlinedButton.icon(
          onPressed: () =>
              Navigator.pushNamed(context, AppRoutes.reminders),
          icon: const Icon(Icons.notifications_outlined, size: 18),
          label: const Text('Reminders'),
        ),
      ],
    );
  }
}

// ─── Empty State Card ─────────────────────────────────────────────────────────

class _EmptyCard extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptyCard({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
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
