import 'package:flutter/material.dart';
import '../../app/theme.dart';

/// A horizontal row of 4 stat cards: total, active, expiring soon, expired.
///
/// Expects a [stats] map with keys:
///   'total', 'active', 'expiring_soon', 'expired'
///
/// Requirement: 3.1
class StatsRow extends StatelessWidget {
  final Map<String, int> stats;

  const StatsRow({
    super.key,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      _StatItem(
        label: 'Total',
        value: stats['total'] ?? 0,
        icon: Icons.folder_outlined,
        color: AppTheme.accentElectricBlue,
      ),
      _StatItem(
        label: 'Active',
        value: stats['active'] ?? 0,
        icon: Icons.check_circle_outline,
        color: AppTheme.successGreen,
      ),
      _StatItem(
        label: 'Expiring',
        value: stats['expiring_soon'] ?? 0,
        icon: Icons.warning_amber_outlined,
        color: AppTheme.warningAmber,
      ),
      _StatItem(
        label: 'Expired',
        value: stats['expired'] ?? 0,
        icon: Icons.error_outline,
        color: AppTheme.errorRed,
      ),
    ];

    return Row(
      children: items
          .map(
            (item) => Expanded(
              child: _StatCard(item: item),
            ),
          )
          .toList(),
    );
  }
}

class _StatItem {
  final String label;
  final int value;
  final IconData icon;
  final Color color;

  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
}

class _StatCard extends StatelessWidget {
  final _StatItem item;

  const _StatCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(item.icon, color: item.color, size: 22),
            const SizedBox(height: 6),
            Text(
              '${item.value}',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: item.color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              item.label,
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
