import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/document_provider.dart';
import '../../../models/document_model.dart';
import '../../../core/utils/date_utils.dart' as du;

class DocumentListScreen extends StatefulWidget {
  const DocumentListScreen({super.key});

  @override
  State<DocumentListScreen> createState() => _DocumentListScreenState();
}

class _DocumentListScreenState extends State<DocumentListScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final docProvider = context.watch<DocumentProvider>();
    final auth = context.read<AuthProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Documents'),
        actions: [
          IconButton(
            icon: const Icon(Icons.grid_view_rounded),
            tooltip: 'Categories',
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.documentCategories),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort_rounded),
            tooltip: 'Sort',
            onSelected: (val) => docProvider.setSortBy(val),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'date',
                child: Row(
                  children: [
                    Icon(Icons.access_time_rounded,
                        size: 18,
                        color: docProvider.sortBy == 'date'
                            ? AppTheme.accentElectricBlue
                            : null),
                    const SizedBox(width: 8),
                    const Text('Date Added'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'name',
                child: Row(
                  children: [
                    Icon(Icons.sort_by_alpha_rounded,
                        size: 18,
                        color: docProvider.sortBy == 'name'
                            ? AppTheme.accentElectricBlue
                            : null),
                    const SizedBox(width: 8),
                    const Text('Name'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'expiry',
                child: Row(
                  children: [
                    Icon(Icons.timer_rounded,
                        size: 18,
                        color: docProvider.sortBy == 'expiry'
                            ? AppTheme.accentElectricBlue
                            : null),
                    const SizedBox(width: 8),
                    const Text('Expiry Date'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Search bar ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              controller: _searchCtrl,
              onChanged: docProvider.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Search documents…',
                prefixIcon:
                    const Icon(Icons.search_rounded, size: 20),
                suffixIcon: docProvider.searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          docProvider.setSearchQuery('');
                        },
                      )
                    : null,
              ),
            ),
          ),

          // ── Category chips ──
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              children: ['All', ...AppConstants.documentCategories].map((cat) {
                final selected = docProvider.selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(cat == 'All' ? 'All' : _shortCat(cat)),
                    selected: selected,
                    onSelected: (_) => docProvider.setCategory(cat),
                    selectedColor: AppTheme.accentElectricBlue.withOpacity(0.15),
                    checkmarkColor: AppTheme.accentElectricBlue,
                    labelStyle: TextStyle(
                      color: selected
                          ? AppTheme.accentElectricBlue
                          : AppTheme.textSecondary,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      fontSize: 12,
                    ),
                    side: BorderSide(
                      color: selected
                          ? AppTheme.accentElectricBlue
                          : AppTheme.dividerColor,
                    ),
                    backgroundColor: isDark
                        ? AppTheme.surfaceCardDark
                        : AppTheme.surfaceCard,
                  ),
                );
              }).toList(),
            ),
          ),

          // ── Document list ──
          Expanded(
            child: _buildList(docProvider, auth),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.pushNamed(context, AppRoutes.addDocument);
          final uid = auth.currentUserId;
          if (uid != null && mounted) {
            context.read<DocumentProvider>().loadDocuments(uid);
          }
        },
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _buildList(DocumentProvider docProvider, AuthProvider auth) {
    if (docProvider.state == DocumentLoadState.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (docProvider.documents.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.folder_outlined,
                size: 72, color: AppTheme.textSecondary.withOpacity(0.4)),
            const SizedBox(height: 16),
            Text(
              docProvider.searchQuery.isNotEmpty
                  ? 'No results found.'
                  : 'No documents yet.\nTap + to add one.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        final uid = auth.currentUserId;
        if (uid != null) await docProvider.loadDocuments(uid);
      },
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        itemCount: docProvider.documents.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) => _DocCard(
          doc: docProvider.documents[i],
          onDelete: () async {
            final uid = auth.currentUserId;
            if (uid == null) return;
            final confirm = await _confirmDelete(context);
            if (confirm == true) {
              await docProvider.deleteDocument(
                  docProvider.documents[i].id!, uid);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Document deleted')),
                );
              }
            }
          },
        ),
      ),
    );
  }

  Future<bool?> _confirmDelete(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Document'),
        content: const Text(
            'Are you sure you want to delete this document? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorRed),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  String _shortCat(String cat) => cat.replaceAll(' Documents', '').replaceAll(' Records', '');
}

// ─── Document Card ────────────────────────────────────────────────────────────

class _DocCard extends StatelessWidget {
  final DocumentModel doc;
  final VoidCallback onDelete;
  const _DocCard({required this.doc, required this.onDelete});

  Color get _statusColor {
    switch (doc.expiryStatus) {
      case du.ExpiryStatus.expired:
        return AppTheme.errorRed;
      case du.ExpiryStatus.expiringSoon:
        return AppTheme.expiringOrange;
      default:
        return AppTheme.successGreen;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, AppRoutes.documentDetail,
            arguments: doc),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Icon
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppTheme.accentElectricBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  doc.isPdf
                      ? Icons.picture_as_pdf_rounded
                      : Icons.description_rounded,
                  color: AppTheme.accentElectricBlue,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(doc.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(doc.category,
                        style: Theme.of(context).textTheme.bodySmall),
                    if (doc.expiryDate != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.timer_rounded,
                              size: 12, color: _statusColor),
                          const SizedBox(width: 4),
                          Text(
                            du.DateUtils.remainingText(doc.expiryDate),
                            style: TextStyle(
                              fontSize: 11,
                              color: _statusColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              // Menu
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded,
                    size: 20, color: AppTheme.textSecondary),
                onSelected: (val) {
                  if (val == 'edit') {
                    Navigator.pushNamed(context, AppRoutes.editDocument,
                        arguments: doc);
                  } else if (val == 'delete') {
                    onDelete();
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_rounded, size: 18),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_rounded,
                            size: 18, color: AppTheme.errorRed),
                        SizedBox(width: 8),
                        Text('Delete',
                            style: TextStyle(color: AppTheme.errorRed)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
