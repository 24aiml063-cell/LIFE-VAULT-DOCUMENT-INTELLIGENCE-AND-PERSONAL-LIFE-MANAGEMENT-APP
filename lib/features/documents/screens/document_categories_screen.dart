import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../providers/document_provider.dart';

class DocumentCategoriesScreen extends StatelessWidget {
  const DocumentCategoriesScreen({super.key});

  static const List<_CategoryInfo> _categoryMeta = [
    _CategoryInfo('Identity Documents', Icons.badge_rounded, Color(0xFF2563EB)),
    _CategoryInfo('Academic Documents', Icons.school_rounded, Color(0xFF7C3AED)),
    _CategoryInfo('Financial Documents', Icons.account_balance_wallet_rounded, Color(0xFF059669)),
    _CategoryInfo('Professional Documents', Icons.work_rounded, Color(0xFF0891B2)),
    _CategoryInfo('Medical Records', Icons.medical_services_rounded, Color(0xFFEF4444)),
    _CategoryInfo('Legal Documents', Icons.gavel_rounded, Color(0xFFF97316)),
    _CategoryInfo('Other Documents', Icons.folder_rounded, Color(0xFF6B7280)),
  ];

  @override
  Widget build(BuildContext context) {
    final docProvider = context.watch<DocumentProvider>();

    // Count docs per category
    final Map<String, int> counts = {};
    for (final cat in AppConstants.documentCategories) {
      counts[cat] =
          docProvider.allDocuments.where((d) => d.category == cat).length;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Document Categories')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Summary card ──
          _SummaryCard(
            total: docProvider.allDocuments.length,
            expiring: docProvider.expiringDocuments.length,
            expired: docProvider.expiredDocuments.length,
          ),
          const SizedBox(height: 20),

          Text('Browse by Category',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),

          ...List.generate(_categoryMeta.length, (i) {
            final meta = _categoryMeta[i];
            final count = counts[meta.label] ?? 0;
            return _CategoryCard(
              meta: meta,
              count: count,
              onTap: () {
                docProvider.setCategory(meta.label);
                Navigator.pushNamed(context, AppRoutes.documents);
              },
            );
          }),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final int total;
  final int expiring;
  final int expired;
  const _SummaryCard(
      {required this.total, required this.expiring, required this.expired});

  @override
  Widget build(BuildContext context) {
    return Container(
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
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _StatItem(label: 'Total', value: total, icon: Icons.folder_rounded),
          Container(
              width: 1, height: 40, color: Colors.white.withOpacity(0.2)),
          _StatItem(
              label: 'Expiring',
              value: expiring,
              icon: Icons.timer_rounded,
              color: AppTheme.expiringOrange),
          Container(
              width: 1, height: 40, color: Colors.white.withOpacity(0.2)),
          _StatItem(
              label: 'Expired',
              value: expired,
              icon: Icons.error_outline_rounded,
              color: AppTheme.errorRed),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color color;
  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 6),
        Text('$value',
            style: TextStyle(
                color: color, fontSize: 22, fontWeight: FontWeight.w800)),
        Text(label,
            style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 12,
                fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final _CategoryInfo meta;
  final int count;
  final VoidCallback onTap;
  const _CategoryCard(
      {required this.meta, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: meta.color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(meta.icon, color: meta.color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(meta.label,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text('$count document${count == 1 ? '' : 's'}',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: meta.color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                      color: meta.color,
                      fontWeight: FontWeight.w700,
                      fontSize: 13),
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded,
                  size: 20, color: AppTheme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryInfo {
  final String label;
  final IconData icon;
  final Color color;
  const _CategoryInfo(this.label, this.icon, this.color);
}
