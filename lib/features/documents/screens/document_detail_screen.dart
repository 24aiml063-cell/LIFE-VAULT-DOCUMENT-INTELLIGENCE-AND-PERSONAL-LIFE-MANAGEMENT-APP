import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_file/open_file.dart';
import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/document_provider.dart';
import '../../../models/document_model.dart';
import '../../../core/utils/date_utils.dart' as du;

class DocumentDetailScreen extends StatelessWidget {
  final DocumentModel document;
  const DocumentDetailScreen({super.key, required this.document});

  Color _statusColor(du.ExpiryStatus status) {
    switch (status) {
      case du.ExpiryStatus.expired:
        return AppTheme.errorRed;
      case du.ExpiryStatus.expiringSoon:
        return AppTheme.expiringOrange;
      case du.ExpiryStatus.active:
        return AppTheme.successGreen;
      case du.ExpiryStatus.noExpiry:
        return AppTheme.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final doc = document;
    final statusColor = _statusColor(doc.expiryStatus);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── App bar with gradient ──
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: AppTheme.primaryDeepNavy,
            surfaceTintColor: Colors.transparent,
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_rounded, color: Colors.white),
                onPressed: () => Navigator.pushNamed(
                    context, AppRoutes.editDocument,
                    arguments: doc),
              ),
              IconButton(
                icon: const Icon(Icons.delete_rounded, color: Colors.white),
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete Document'),
                      content: const Text(
                          'This cannot be undone. Are you sure?'),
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
                      await context
                          .read<DocumentProvider>()
                          .deleteDocument(doc.id!, uid);
                      if (context.mounted) Navigator.pop(context);
                    }
                  }
                },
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
                    padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.25),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(doc.expiryStatusLabel,
                                  style: TextStyle(
                                      color: statusColor,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ],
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
                                color: Colors.white.withOpacity(0.7),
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

          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Expiry info ──
                if (doc.expiryDate != null)
                  _InfoBanner(
                    text: du.DateUtils.remainingText(doc.expiryDate),
                    color: statusColor,
                    icon: Icons.timer_rounded,
                  ),

                const SizedBox(height: 16),

                // ── File preview ──
                if (doc.hasFile) _buildFilePreview(context, doc),

                // ── Details card ──
                _SectionCard(
                  children: [
                    _DetailRow(
                        label: 'Category', value: doc.category),
                    const Divider(height: 1),
                    _DetailRow(
                        label: 'Added',
                        value:
                            du.DateUtils.formatDisplay(doc.dateAdded)),
                    if (doc.issueDate != null) ...[
                      const Divider(height: 1),
                      _DetailRow(
                          label: 'Issue Date',
                          value: du.DateUtils.formatDisplay(
                              doc.issueDate)),
                    ],
                    if (doc.expiryDate != null) ...[
                      const Divider(height: 1),
                      _DetailRow(
                        label: 'Expiry Date',
                        value: du.DateUtils.formatDisplay(doc.expiryDate),
                        valueColor: statusColor,
                      ),
                    ],
                  ],
                ),

                // ── Description ──
                if (doc.description != null &&
                    doc.description!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text('Description',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  _SectionCard(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(4),
                        child: Text(doc.description!,
                            style:
                                Theme.of(context).textTheme.bodyMedium),
                      ),
                    ],
                  ),
                ],

                // ── Tags ──
                if (doc.tagList.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text('Tags',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: doc.tagList
                        .map((t) => Chip(label: Text(t)))
                        .toList(),
                  ),
                ],

                const SizedBox(height: 80),
              ]),
            ),
          ),
        ],
      ),

      // ── Open file FAB ──
      floatingActionButton: doc.hasFile
          ? FloatingActionButton.extended(
              onPressed: () async {
                final result = await OpenFile.open(doc.filePath!);
                if (result.type != ResultType.done && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(result.message)));
                }
              },
              icon: const Icon(Icons.open_in_new_rounded),
              label: const Text('Open File'),
            )
          : null,
    );
  }

  Widget _buildFilePreview(BuildContext context, DocumentModel doc) {
    if (doc.isImage) {
      final file = File(doc.filePath!);
      if (file.existsSync()) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Attachment',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(file,
                  width: double.infinity,
                  height: 200,
                  fit: BoxFit.cover),
            ),
            const SizedBox(height: 16),
          ],
        );
      }
    }
    if (doc.isPdf) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Attachment',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.errorRed.withOpacity(0.07),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: AppTheme.errorRed.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.picture_as_pdf_rounded,
                    color: AppTheme.errorRed, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    doc.filePath!.split('/').last,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      );
    }
    return const SizedBox.shrink();
  }
}

// ── Widgets ──────────────────────────────────────────────────────────────────

class _InfoBanner extends StatelessWidget {
  final String text;
  final Color color;
  final IconData icon;
  const _InfoBanner(
      {required this.text, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Text(text,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w600, fontSize: 13)),
        ],
      ),
    );
  }
}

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
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: valueColor)),
        ],
      ),
    );
  }
}
