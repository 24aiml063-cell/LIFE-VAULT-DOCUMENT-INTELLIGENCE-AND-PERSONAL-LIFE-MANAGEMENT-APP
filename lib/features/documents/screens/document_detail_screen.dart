import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:provider/provider.dart';
import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/expiry_status_badge.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/document_provider.dart';
import '../../../models/document_model.dart';
import '../../../services/document_service.dart';
import '../../../core/utils/date_utils.dart' as du;

class DocumentDetailScreen extends StatelessWidget {
  final DocumentModel document;
  const DocumentDetailScreen({super.key, required this.document});

  @override
  Widget build(BuildContext context) {
    final doc = document;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── SliverAppBar with gradient ──────────────────────────────────
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: AppTheme.primaryDeepNavy,
            surfaceTintColor: Colors.transparent,
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              // Edit button
              IconButton(
                icon: const Icon(Icons.edit_rounded, color: Colors.white),
                tooltip: 'Edit',
                onPressed: () => Navigator.pushNamed(
                    context, AppRoutes.editDocument,
                    arguments: doc),
              ),
              // Delete button
              IconButton(
                icon: const Icon(Icons.delete_rounded, color: Colors.white),
                tooltip: 'Delete',
                onPressed: () => _confirmDelete(context, doc),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryDeepNavy,
                      AppTheme.primaryRoyalBlue
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 56, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Large ExpiryStatusBadge
                        ExpiryStatusBadge(
                          status: doc.expiryStatus,
                          daysUntilExpiry: doc.daysUntilExpiry,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          doc.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 2,
                        ),
                        const SizedBox(height: 4),
                        Text(doc.category,
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.75),
                                fontSize: 14)),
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

          // ── Body content ──────────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Info rows ──
                _SectionCard(
                  children: [
                    _DetailRow(label: 'Name', value: doc.name),
                    const Divider(height: 1),
                    _DetailRow(label: 'Category', value: doc.category),
                    if (doc.issueDate != null) ...[
                      const Divider(height: 1),
                      _DetailRow(
                          label: 'Issue Date',
                          value: du.DateUtils.formatDisplay(doc.issueDate)),
                    ],
                    if (doc.expiryDate != null) ...[
                      const Divider(height: 1),
                      _DetailRow(
                          label: 'Expiry Date',
                          value: du.DateUtils.formatDisplay(doc.expiryDate),
                          valueColor: _expiryColor(doc)),
                    ],
                    const Divider(height: 1),
                    _DetailRow(
                        label: 'Added',
                        value: du.DateUtils.formatDisplay(doc.dateAdded)),
                  ],
                ),
                const SizedBox(height: 16),

                // ── Tags ──
                if (doc.tagList.isNotEmpty) ...[
                  Text('Tags',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: doc.tagList
                        .map((t) => Chip(label: Text(t)))
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── Description ──
                if (doc.description != null &&
                    doc.description!.isNotEmpty) ...[
                  Text('Description',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  _SectionCard(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(doc.description!,
                            style: Theme.of(context).textTheme.bodyMedium),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],

                // ── File viewer ──
                if (doc.hasFile) ...[
                  Text('Attachment',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  _FileViewer(doc: doc),
                  const SizedBox(height: 16),
                ],

                const SizedBox(height: 60),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Color _expiryColor(DocumentModel doc) {
    switch (doc.expiryStatus) {
      case du.ExpiryStatus.expired:
        return AppTheme.errorRed;
      case du.ExpiryStatus.expiringSoon:
        return AppTheme.expiringOrange;
      default:
        return AppTheme.successGreen;
    }
  }

  Future<void> _confirmDelete(
      BuildContext context, DocumentModel doc) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Document'),
        content: const Text(
            'This cannot be undone. Are you sure you want to delete this document?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: TextButton.styleFrom(
                  foregroundColor: AppTheme.errorRed),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      final uid = context.read<AuthProvider>().currentUserId;
      if (uid != null) {
        final deleted =
            await context.read<DocumentProvider>().deleteDocument(doc.id!, uid);
        // Also delete the local file
        if (deleted && doc.filePath != null && doc.filePath!.isNotEmpty) {
          await DocumentStorageService.instance.deleteFile(doc.filePath!);
        }
        if (context.mounted) Navigator.pop(context);
      }
    }
  }
}

// ── File Viewer ───────────────────────────────────────────────────────────────

class _FileViewer extends StatelessWidget {
  final DocumentModel doc;
  const _FileViewer({required this.doc});

  @override
  Widget build(BuildContext context) {
    // File viewing requires dart:io — not available on web
    if (kIsWeb) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.textSecondary.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.dividerColor),
        ),
        child: const Row(
          children: [
            Icon(Icons.info_outline, color: AppTheme.textSecondary, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'File preview is not available in web mode.',
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
            ),
          ],
        ),
      );
    }

    if (doc.isPdf && doc.filePath != null) {
      final file = File(doc.filePath!);
      if (file.existsSync()) {
        return SizedBox(
          height: 400,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: PDFView(
              filePath: doc.filePath!,
              enableSwipe: true,
              swipeHorizontal: false,
              autoSpacing: false,
              pageFling: true,
              pageSnap: true,
            ),
          ),
        );
      }
      // PDF file missing — show placeholder
      return _PdfPlaceholder(path: doc.filePath!);
    }

    if (doc.isImage && doc.filePath != null) {
      final file = File(doc.filePath!);
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: InteractiveViewer(
            minScale: 0.5,
            maxScale: 4.0,
            child: Image.file(
              file,
              width: double.infinity,
              fit: BoxFit.contain,
            ),
          ),
        );
      }
      // Image file missing
      return _MissingFileCard(message: 'Image file not found on device.');
    }

    return const SizedBox.shrink();
  }
}

class _PdfPlaceholder extends StatelessWidget {
  final String path;
  const _PdfPlaceholder({required this.path});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.errorRed.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.errorRed.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.picture_as_pdf_rounded,
              color: AppTheme.errorRed, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              path.split('/').last,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class _MissingFileCard extends StatelessWidget {
  final String message;
  const _MissingFileCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.textSecondary.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.dividerColor),
      ),
      child: Text(message,
          style: Theme.of(context).textTheme.bodySmall),
    );
  }
}

// ── Shared Widgets ─────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final List<Widget> children;
  const _SectionCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(children: children),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _DetailRow(
      {required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(fontWeight: FontWeight.w500)),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.end,
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: valueColor)),
          ),
        ],
      ),
    );
  }
}
