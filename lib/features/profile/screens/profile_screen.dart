import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/document_provider.dart';
import '../../../providers/task_provider.dart';
import '../../../providers/reminder_provider.dart';
import '../../../core/utils/date_utils.dart' as du;

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final docProvider = context.watch<DocumentProvider>();
    final taskProvider = context.watch<TaskProvider>();
    final reminderProvider = context.watch<ReminderProvider>();
    final user = auth.currentUser;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── Profile App Bar ──
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: AppTheme.primaryDeepNavy,
            surfaceTintColor: Colors.transparent,
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_rounded, color: Colors.white),
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.editProfile),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryDeepNavy,
                      AppTheme.primaryRoyalBlue,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // ── Avatar ──
                        CircleAvatar(
                          radius: 40,
                          backgroundColor:
                              AppTheme.accentElectricBlue,
                          child: Text(
                            user?.initials ?? '?',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          user?.name ?? 'User',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user?.email ?? '',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 14,
                          ),
                        ),
                        if (user?.createdAt != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Member since ${du.DateUtils.formatDisplay(user!.createdAt)}',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.5),
                                fontSize: 12,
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

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Stats ──
                Row(
                  children: [
                    _MiniStat(
                      label: 'Documents',
                      value: '${docProvider.allDocuments.length}',
                      icon: Icons.folder_rounded,
                      color: AppTheme.accentElectricBlue,
                    ),
                    const SizedBox(width: 10),
                    _MiniStat(
                      label: 'Tasks',
                      value: '${taskProvider.tasks.length}',
                      icon: Icons.task_alt_rounded,
                      color: const Color(0xFF7C3AED),
                    ),
                    const SizedBox(width: 10),
                    _MiniStat(
                      label: 'Reminders',
                      value: '${reminderProvider.reminders.length}',
                      icon: Icons.notifications_rounded,
                      color: const Color(0xFF059669),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ── Account settings ──
                Text('Account',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 10),
                _MenuCard(
                  items: [
                    _MenuItem(
                      icon: Icons.person_rounded,
                      color: AppTheme.accentElectricBlue,
                      label: 'Edit Profile',
                      route: AppRoutes.editProfile,
                    ),
                    _MenuItem(
                      icon: Icons.settings_rounded,
                      color: AppTheme.textSecondary,
                      label: 'Settings',
                      route: AppRoutes.settings,
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // ── App ──
                Text('App',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 10),
                _MenuCard(
                  items: [
                    _MenuItem(
                      icon: Icons.info_outline_rounded,
                      color: const Color(0xFF0891B2),
                      label: 'About LifeVault',
                      route: AppRoutes.about,
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // ── Logout ──
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Log Out'),
                          content: const Text(
                              'Are you sure you want to log out?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              style: TextButton.styleFrom(
                                  foregroundColor: AppTheme.errorRed),
                              child: const Text('Log Out'),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true && context.mounted) {
                        context.read<DocumentProvider>().clear();
                        context.read<TaskProvider>().clear();
                        context.read<ReminderProvider>().clear();
                        await context.read<AuthProvider>().logout();
                      }
                    },
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          Icon(Icons.logout_rounded,
                              color: AppTheme.errorRed, size: 22),
                          SizedBox(width: 14),
                          Text('Log Out',
                              style: TextStyle(
                                  color: AppTheme.errorRed,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14)),
                          Spacer(),
                          Icon(Icons.chevron_right_rounded,
                              color: AppTheme.textSecondary, size: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _MiniStat(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.15)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(value,
                style: TextStyle(
                    color: color,
                    fontSize: 20,
                    fontWeight: FontWeight.w800)),
            Text(label, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final List<_MenuItem> items;
  const _MenuCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: items.asMap().entries.map((e) {
          final i = e.key;
          final item = e.value;
          return Column(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.pushNamed(context, item.route),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: item.color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(item.icon,
                            color: item.color, size: 18),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(item.label,
                            style: const TextStyle(
                                fontWeight: FontWeight.w500, fontSize: 14)),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          color: AppTheme.textSecondary, size: 20),
                    ],
                  ),
                ),
              ),
              if (i < items.length - 1)
                const Divider(height: 1, indent: 64),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final Color color;
  final String label;
  final String route;
  const _MenuItem(
      {required this.icon,
      required this.color,
      required this.label,
      required this.route});
}
