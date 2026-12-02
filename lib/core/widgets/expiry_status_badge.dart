import 'package:flutter/material.dart';
import '../../core/utils/date_utils.dart' as du;
import '../../app/theme.dart';

/// A colored [Chip] that displays the expiry status of a document.
///
/// Requirements: 6.2, 6.3
class ExpiryStatusBadge extends StatelessWidget {
  final du.ExpiryStatus status;

  /// When provided, the label shows the number of days for expiring-soon cases.
  final int? daysUntilExpiry;

  const ExpiryStatusBadge({
    super.key,
    required this.status,
    this.daysUntilExpiry,
  });

  @override
  Widget build(BuildContext context) {
    final (color, label) = _resolveStyle();

    return Chip(
      label: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      backgroundColor: color,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      side: BorderSide.none,
    );
  }

  /// Returns (backgroundColor, labelText) based on [status] and [daysUntilExpiry].
  (Color, String) _resolveStyle() {
    switch (status) {
      case du.ExpiryStatus.expired:
        return (AppTheme.errorRed, 'Expired');

      case du.ExpiryStatus.expiringSoon:
        final days = daysUntilExpiry;
        String label;
        if (days == null || days < 0) {
          label = 'Expired';
        } else if (days == 0) {
          label = 'Expires Today';
        } else {
          label = 'Expires in $days day${days == 1 ? '' : 's'}';
        }
        return (AppTheme.expiringOrange, label);

      case du.ExpiryStatus.active:
        return (AppTheme.successGreen, 'Active');

      case du.ExpiryStatus.noExpiry:
        return (const Color(0xFF9CA3AF), 'No Expiry');
    }
  }
}
