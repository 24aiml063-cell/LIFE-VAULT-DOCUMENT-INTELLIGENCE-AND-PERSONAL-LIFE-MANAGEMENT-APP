import 'package:flutter/material.dart';
import '../../../app/routes.dart';
import '../../../app/theme.dart';

class LifeManagerScreen extends StatelessWidget {
  const LifeManagerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Life Manager')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Header banner ──
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primaryDeepNavy, AppTheme.primaryRoyalBlue],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.self_improvement_rounded,
                    color: Colors.white, size: 36),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Life Manager',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('Manage your tasks, dates & notes',
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.75),
                              fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          Text('Manage', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),

          ..._sections(context).map((s) => _SectionCard(section: s)),
        ],
      ),
    );
  }

  List<_Section> _sections(BuildContext context) => [
        _Section(
          icon: Icons.task_alt_rounded,
          color: const Color(0xFF2563EB),
          title: 'Task Management',
          subtitle: 'Create tasks, set priorities and track progress',
          route: AppRoutes.tasks,
        ),
        _Section(
          icon: Icons.cake_rounded,
          color: const Color(0xFFEC4899),
          title: 'Important Dates',
          subtitle: 'Birthdays, anniversaries, and key events',
          route: AppRoutes.importantDates,
        ),
        _Section(
          icon: Icons.note_alt_rounded,
          color: const Color(0xFF059669),
          title: 'Notes',
          subtitle: 'Quick notes, ideas, and personal memos',
          route: AppRoutes.notes,
        ),
      ];
}

class _Section {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String route;
  const _Section({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.route,
  });
}

class _SectionCard extends StatelessWidget {
  final _Section section;
  const _SectionCard({required this.section});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, section.route),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: section.color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(section.icon, color: section.color, size: 26),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(section.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 15)),
                    const SizedBox(height: 3),
                    Text(section.subtitle,
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AppTheme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
