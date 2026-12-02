import 'package:flutter/material.dart';
import '../../models/document_model.dart';
import '../../core/utils/date_utils.dart' as du;
import '../../core/utils/ui_utils.dart';
import '../../app/routes.dart';
import 'expiry_status_badge.dart';

/// A [ListTile] that displays a summary of a [DocumentModel].
///
/// Tapping navigates to the document-detail screen.
/// Requirements: 4.8, 5.3
class DocumentListTile extends StatelessWidget {
  final DocumentModel document;

  const DocumentListTile({
    super.key,
    required this.document,
  });

  @override
  Widget build(BuildContext context) {
    final color = UiUtils.categoryColor(document.category);
    final icon = UiUtils.categoryIcon(document.category);
    final expiryText = du.DateUtils.remainingText(document.expiryDate);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: color.withOpacity(0.12),
        radius: 22,
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        document.name,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${document.category} · $expiryText',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
        ),
      ),
      trailing: ExpiryStatusBadge(
        status: document.expiryStatus,
        daysUntilExpiry: document.daysUntilExpiry,
      ),
      onTap: () {
        Navigator.pushNamed(
          context,
          AppRoutes.documentDetail,
          arguments: document,
        );
      },
    );
  }
}
