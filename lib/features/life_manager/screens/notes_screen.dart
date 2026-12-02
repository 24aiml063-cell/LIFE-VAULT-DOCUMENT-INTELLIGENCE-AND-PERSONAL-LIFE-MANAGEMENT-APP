import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/task_provider.dart';
import '../../../models/task_model.dart';
import '../../../core/utils/date_utils.dart' as du;

class NotesScreen extends StatelessWidget {
  const NotesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();
    final notes = provider.notes;

    return Scaffold(
      appBar: AppBar(title: const Text('Notes')),
      body: notes.isEmpty
          ? _EmptyState()
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.9,
              ),
              itemCount: notes.length,
              itemBuilder: (_, i) => _NoteCard(note: notes[i]),
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_notes',
        onPressed: () => _showAddNoteSheet(context),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  void _showAddNoteSheet(BuildContext context, {NoteModel? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _NoteEditSheet(existing: existing),
    );
  }
}

// ─── Note Card ────────────────────────────────────────────────────────────────

const _noteColors = [
  Color(0xFFFEF3C7), // amber
  Color(0xFFDCFCE7), // green
  Color(0xFFDBEAFE), // blue
  Color(0xFFFCE7F3), // pink
  Color(0xFFEDE9FE), // purple
  Color(0xFFFFEDD5), // orange
];

class _NoteCard extends StatelessWidget {
  final NoteModel note;
  const _NoteCard({required this.note});

  Color get _cardColor {
    final idx = (note.id ?? 0) % _noteColors.length;
    return _noteColors[idx];
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<TaskProvider>();

    return InkWell(
      onTap: () => _edit(context),
      onLongPress: () => _showOptions(context, provider),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(note.title,
                style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: Color(0xFF1F2937)),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            Expanded(
              child: Text(note.content,
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFF4B5563)),
                  maxLines: 6,
                  overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(height: 8),
            Text(
              du.DateUtils.formatDisplay(note.updatedAt),
              style: TextStyle(
                  fontSize: 10,
                  color: const Color(0xFF6B7280).withOpacity(0.8)),
            ),
          ],
        ),
      ),
    );
  }

  void _edit(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _NoteEditSheet(existing: note),
    );
  }

  void _showOptions(BuildContext context, TaskProvider provider) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_rounded),
              title: const Text('Edit'),
              onTap: () {
                Navigator.pop(context);
                _edit(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_rounded,
                  color: AppTheme.errorRed),
              title: const Text('Delete',
                  style: TextStyle(color: AppTheme.errorRed)),
              onTap: () {
                Navigator.pop(context);
                provider.deleteNote(note.id!);
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Empty State ──────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.note_alt_outlined,
              size: 80, color: AppTheme.textSecondary.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text('No notes yet',
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(color: AppTheme.textSecondary)),
          const SizedBox(height: 8),
          Text('Tap + to create your first note',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}

// ─── Note Edit Sheet ──────────────────────────────────────────────────────────

class _NoteEditSheet extends StatefulWidget {
  final NoteModel? existing;
  const _NoteEditSheet({this.existing});

  @override
  State<_NoteEditSheet> createState() => _NoteEditSheetState();
}

class _NoteEditSheetState extends State<_NoteEditSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _contentCtrl;

  @override
  void initState() {
    super.initState();
    _titleCtrl =
        TextEditingController(text: widget.existing?.title ?? '');
    _contentCtrl =
        TextEditingController(text: widget.existing?.content ?? '');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppTheme.dividerColor,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text(isEdit ? 'Edit Note' : 'New Note',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 16),

            TextFormField(
              controller: _titleCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration:
                  const InputDecoration(hintText: 'Note title…'),
              style: const TextStyle(fontWeight: FontWeight.w600),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _contentCtrl,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Write your note…'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Content required' : null,
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _submit,
                child: Text(isEdit ? 'Update Note' : 'Add Note'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<TaskProvider>();
    final auth = context.read<AuthProvider>();
    final userId = auth.currentUserId;
    if (userId == null) return;

    if (widget.existing != null) {
      await provider.updateNote(widget.existing!.copyWith(
        title: _titleCtrl.text.trim(),
        content: _contentCtrl.text.trim(),
      ));
    } else {
      await provider.addNote(NoteModel(
        userId: userId,
        title: _titleCtrl.text.trim(),
        content: _contentCtrl.text.trim(),
      ));
    }
    if (mounted) Navigator.pop(context);
  }
}
