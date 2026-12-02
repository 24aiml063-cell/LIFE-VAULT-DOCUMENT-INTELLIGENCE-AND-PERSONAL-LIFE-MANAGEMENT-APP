import 'package:flutter/material.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';

/// An amber warning banner shown when documents are expiring within 30 days.
///
/// The widget is internally guarded — it renders nothing when
/// [expiringSoon] == 0, but callers may also choose to omit it conditionally.
///
/// Requirements: 3.5, 3.6
class ExpiryWarningBanner extends StatelessWidget {
  /// Number of documents expiring within 30 days.
  final int expiringSoon;

  const ExpiryWarningBanner({
    super.key,
    required this.expiringSoon,
  });

  @override
  Widget build(BuildContext context) {
    if (expiringSoon <= 0) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, AppRoutes.documents),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.warningAmber.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppTheme.warningAmber.withOpacity(0.5),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: AppTheme.warningAmber,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '⚠ $expiringSoon document${expiringSoon == 1 ? '' : 's'} '
                'expiring within 30 days',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.warningAmber,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AppTheme.warningAmber,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
