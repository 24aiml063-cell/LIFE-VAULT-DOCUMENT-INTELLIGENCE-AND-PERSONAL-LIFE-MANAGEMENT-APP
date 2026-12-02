import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/document_provider.dart';
import '../../../core/widgets/document_list_tile.dart';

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
        title: const Text('Documents'),
        actions: [
          // ── Categories button ──
          IconButton(
            icon: const Icon(Icons.grid_view_rounded),
            tooltip: 'Categories',
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.documentCategories),
          ),
          // ── Sort menu ──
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
                    const Text('Name A–Z'),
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
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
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

          // ── Category filter chips ──
          SizedBox(
            height: 44,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: ['All', ...AppConstants.documentCategories].map((cat) {
                  final selected = docProvider.selectedCategory == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(cat == 'All' ? 'All' : _shortCat(cat)),
                      selected: selected,
                      onSelected: (_) => docProvider.setCategory(cat),
                      selectedColor:
                          AppTheme.accentElectricBlue.withOpacity(0.15),
                      checkmarkColor: AppTheme.accentElectricBlue,
                      labelStyle: TextStyle(
                        color: selected
                            ? AppTheme.accentElectricBlue
                            : AppTheme.textSecondary,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w400,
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
          ),

          // ── Document list ──
          Expanded(
            child: _buildList(docProvider, auth),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_document_list',
        onPressed: () async {
          final docProv = context.read<DocumentProvider>();
          await Navigator.pushNamed(context, AppRoutes.addDocument);
          final uid = auth.currentUserId;
          if (uid != null && mounted) {
            docProv.loadDocuments(uid);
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
                size: 72,
                color: AppTheme.textSecondary.withOpacity(0.4)),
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
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 100),
        itemCount: docProvider.documents.length,
        itemBuilder: (_, i) => DocumentListTile(
          document: docProvider.documents[i],
        ),
      ),
    );
  }

  String _shortCat(String cat) =>
      cat.replaceAll(' Documents', '').replaceAll(' Records', '');
}
