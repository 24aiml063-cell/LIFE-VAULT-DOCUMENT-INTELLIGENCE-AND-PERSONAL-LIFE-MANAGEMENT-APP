import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../core/constants/app_constants.dart';

/// Utility class for common UI helpers (snackbars, dialogs, category display).
class UiUtils {
  UiUtils._();

  // ─── SnackBar ────────────────────────────────────────────────────────────

  /// Shows a styled floating [SnackBar]. Pass [isError] = true for red style.
  static void showSnackBar(
    BuildContext context,
    String message, {
    bool isError = false,
    Duration duration = const Duration(seconds: 3),
    SnackBarAction? action,
  }) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? AppTheme.errorRed : AppTheme.primaryDeepNavy,
        duration: duration,
        action: action,
      ),
    );
  }

  // ─── Confirm Dialog ──────────────────────────────────────────────────────

  /// Shows an [AlertDialog] and returns `true` if the user confirms.
  static Future<bool> showConfirmDialog(
    BuildContext context, {
    required String title,
    required String content,
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    bool isDestructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(cancelText),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: isDestructive
                  ? AppTheme.errorRed
                  : AppTheme.accentElectricBlue,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmText),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  // ─── Category Icon ───────────────────────────────────────────────────────

  /// Returns an [IconData] for the given document [category].
  /// Covers all 7 categories defined in [AppConstants.documentCategories].
  static IconData categoryIcon(String category) {
    switch (category) {
      case 'Identity Documents':
        return Icons.badge_outlined;
      case 'Academic Documents':
        return Icons.school_outlined;
      case 'Financial Documents':
        return Icons.account_balance_outlined;
      case 'Professional Documents':
        return Icons.work_outline;
      case 'Medical Records':
        return Icons.local_hospital_outlined;
      case 'Legal Documents':
        return Icons.gavel_outlined;
      case 'Other Documents':
      default:
        return Icons.description_outlined;
    }
  }

  // ─── Category Color ──────────────────────────────────────────────────────

  /// Returns a [Color] for the given document [category].
  /// Covers all 7 categories defined in [AppConstants.documentCategories].
  static Color categoryColor(String category) {
    switch (category) {
      case 'Identity Documents':
        return const Color(0xFF2563EB); // blue
      case 'Academic Documents':
        return const Color(0xFF7C3AED); // violet
      case 'Financial Documents':
        return const Color(0xFF059669); // emerald
      case 'Professional Documents':
        return const Color(0xFF0891B2); // cyan
      case 'Medical Records':
        return const Color(0xFFDC2626); // red
      case 'Legal Documents':
        return const Color(0xFFD97706); // amber
      case 'Other Documents':
      default:
        return const Color(0xFF6B7280); // gray
    }
  }
}

// ─── Top-level helpers (kept for backward compatibility) ─────────────────────

/// Shows a styled SnackBar. Prefer [UiUtils.showSnackBar] for new code.
void showAppSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
  Duration duration = const Duration(seconds: 3),
  SnackBarAction? action,
}) {
  UiUtils.showSnackBar(context, message,
      isError: isError, duration: duration, action: action);
}

/// Shows a confirmation dialog. Prefer [UiUtils.showConfirmDialog] for new code.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmText = 'Confirm',
  String cancelText = 'Cancel',
  bool isDestructive = false,
}) {
  return UiUtils.showConfirmDialog(
    context,
    title: title,
    content: message,
    confirmText: confirmText,
    cancelText: cancelText,
    isDestructive: isDestructive,
  );
}

/// Returns initials from a display name (max 2 characters)
String getInitials(String name) {
  final parts = name.trim().split(' ');
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts[0][0].toUpperCase();
  return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
}

/// Truncate a string to [maxLength] with ellipsis
String truncate(String text, int maxLength) {
  if (text.length <= maxLength) return text;
  return '${text.substring(0, maxLength)}…';
}

/// Format bytes into human-readable string
String formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
