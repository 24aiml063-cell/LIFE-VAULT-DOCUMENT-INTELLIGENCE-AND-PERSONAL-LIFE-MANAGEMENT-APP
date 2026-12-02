import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/ui_utils.dart';
import '../../../providers/document_provider.dart';

class DocumentCategoriesScreen extends StatelessWidget {
  const DocumentCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final docProvider = context.watch<DocumentProvider>();

    // Build count map
    final Map<String, int> counts = {
      for (final cat in AppConstants.documentCategories)
        cat: docProvider.allDocuments.where((d) => d.category == cat).length,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Document Categories')),
      body: Column(
        children: [
          // ── Summary banner ──
          _SummaryBanner(
            total: docProvider.allDocuments.length,
            expiring: docProvider.expiringDocuments.length,
            expired: docProvider.expiredDocuments.length,
          ),

          // ── Grid of category cards ──
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.1,
              ),
              itemCount: AppConstants.documentCategories.length,
              itemBuilder: (context, i) {
                final cat = AppConstants.documentCategories[i];
                final count = counts[cat] ?? 0;
                final icon = UiUtils.categoryIcon(cat);
                final color = UiUtils.categoryColor(cat);
                return _CategoryCard(
                  category: cat,
                  icon: icon,
                  color: color,
                  count: count,
                  onTap: () {
                    docProvider.setCategory(cat);
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Summary Banner ────────────────────────────────────────────────────────────

class _SummaryBanner extends StatelessWidget {
  final int total;
  final int expiring;
  final int expired;
  const _SummaryBanner(
      {required this.total, required this.expiring, required this.expired});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryDeepNavy, AppTheme.primaryRoyalBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _StatItem(label: 'Total', value: total, icon: Icons.folder_rounded),
          Container(
              width: 1, height: 36, color: Colors.white.withOpacity(0.25)),
          _StatItem(
              label: 'Expiring',
              value: expiring,
              icon: Icons.timer_rounded,
              color: AppTheme.expiringOrange),
          Container(
              width: 1, height: 36, color: Colors.white.withOpacity(0.25)),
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
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text('$value',
            style: TextStyle(
                color: color, fontSize: 20, fontWeight: FontWeight.w800)),
        Text(label,
            style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 11,
                fontWeight: FontWeight.w500)),
      ],
    );
  }
}

// ── Category Card ──────────────────────────────────────────────────────────────

class _CategoryCard extends StatelessWidget {
  final String category;
  final IconData icon;
  final Color color;
  final int count;
  final VoidCallback onTap;
  const _CategoryCard({
    required this.category,
    required this.icon,
    required this.color,
    required this.count,
    required this.onTap,
  });

  /// Short display name for the category
  String get _shortName => category
      .replaceAll(' Documents', '')
      .replaceAll(' Records', '');

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon container
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const Spacer(),
              // Category name
              Text(
                _shortName,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 13),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              // Document count
              Text(
                '$count doc${count == 1 ? '' : 's'}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
