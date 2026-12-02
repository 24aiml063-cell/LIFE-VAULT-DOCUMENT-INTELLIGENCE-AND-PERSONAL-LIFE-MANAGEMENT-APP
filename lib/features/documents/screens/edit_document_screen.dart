import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/file_attachment_card.dart';
import '../../../core/widgets/tag_input_field.dart';
import '../../../providers/document_provider.dart';
import '../../../models/document_model.dart';
import '../../../services/document_service.dart';
import '../../../core/utils/date_utils.dart' as du;

class EditDocumentScreen extends StatefulWidget {
  final DocumentModel document;
  const EditDocumentScreen({super.key, required this.document});

  @override
  State<EditDocumentScreen> createState() => _EditDocumentScreenState();
}

class _EditDocumentScreenState extends State<EditDocumentScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;

  late String _selectedCategory;
  DateTime? _issueDate;
  DateTime? _expiryDate;

  // Original file (from document)
  String? _existingFilePath;
  String? _existingFileType;

  // Replacement file picked by user
  String? _newFilePath;
  String? _newFileType;

  late List<String> _tags;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final doc = widget.document;
    _nameCtrl = TextEditingController(text: doc.name);
    _descCtrl = TextEditingController(text: doc.description ?? '');
    _selectedCategory = doc.category;
    _issueDate = doc.issueDate;
    _expiryDate = doc.expiryDate;
    _existingFilePath = doc.filePath;
    _existingFileType = doc.fileType;
    _tags = List<String>.from(doc.tagList);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isExpiry}) async {
    final initial = isExpiry
        ? (_expiryDate ?? DateTime.now().add(const Duration(days: 365)))
        : (_issueDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1970),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() =>
          isExpiry ? _expiryDate = picked : _issueDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    // Capture provider reference before any awaits
    final docProvider = context.read<DocumentProvider>();

    // Determine the final file path & type
    String? savedPath = _existingFilePath;
    String? savedType = _existingFileType;

    if (_newFilePath != null) {
      try {
        final storage = DocumentStorageService.instance;
        if (_newFileType == 'image') {
          savedPath = await storage.saveCompressedImage(
              _newFilePath!, _nameCtrl.text.trim());
          savedType = 'image';
        } else {
          savedPath =
              await storage.saveFile(_newFilePath!, _nameCtrl.text.trim());
          savedType = 'pdf';
        }
      } catch (_) {
        savedPath = _newFilePath;
        savedType = _newFileType;
      }
    } else if (_existingFilePath == null) {
      // File was cleared
      savedPath = null;
      savedType = null;
    }

    final tagsStr = _tags.isEmpty ? null : _tags.join(', ');

    final updated = widget.document.copyWith(
      name: _nameCtrl.text.trim(),
      category: _selectedCategory,
      description:
          _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
      filePath: savedPath,
      fileType: savedType,
      issueDate: _issueDate,
      expiryDate: _expiryDate,
      tags: tagsStr,
    );

    final success = await docProvider.updateDocument(updated);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Document updated')));
      Navigator.pop(context, updated);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update document')));
    }
  }

  // The currently displayed file path/type (new replaces existing)
  String? get _displayFilePath => _newFilePath ?? _existingFilePath;
  String? get _displayFileType => _newFilePath != null ? _newFileType : _existingFileType;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Document'),
        actions: [
          if (_isSaving)
            const Padding(
                padding: EdgeInsets.all(16),
                child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2)))
          else
            TextButton(
                onPressed: _save,
                child: const Text('Save',
                    style: TextStyle(fontWeight: FontWeight.w700))),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── File attachment ──
            FileAttachmentCard(
              filePath: _displayFilePath,
              fileType: _displayFileType,
              onFileChanged: (p) => setState(() {
                if (p == null) {
                  _newFilePath = null;
                  _newFileType = null;
                  _existingFilePath = null;
                  _existingFileType = null;
                } else {
                  _newFilePath = p;
                }
              }),
              onFileTypeChanged: (t) => setState(() => _newFileType = t),
            ),
            const SizedBox(height: 20),

            // ── Document name ──
            _buildLabel('Document Name *'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration:
                  const InputDecoration(hintText: 'Document name…'),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Name is required'
                  : null,
            ),
            const SizedBox(height: 16),

            // ── Category ──
            _buildLabel('Category *'),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: const InputDecoration(),
              items: AppConstants.documentCategories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedCategory = v!),
            ),
            const SizedBox(height: 16),

            // ── Description ──
            _buildLabel('Description (optional)'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Notes…'),
            ),
            const SizedBox(height: 16),

            // ── Tags ──
            _buildLabel('Tags (optional)'),
            const SizedBox(height: 6),
            TagInputField(
              tags: _tags,
              onTagsChanged: (updated) => setState(() => _tags = updated),
              hint: 'Add tags (comma or Enter to separate)',
            ),
            const SizedBox(height: 20),

            // ── Dates ──
            _buildLabel('Dates'),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                  child: _DateTile(
                      label: 'Issue Date',
                      date: _issueDate,
                      icon: Icons.calendar_today_rounded,
                      onTap: () => _pickDate(isExpiry: false),
                      onClear: () => setState(() => _issueDate = null))),
              const SizedBox(width: 12),
              Expanded(
                  child: _DateTile(
                      label: 'Expiry Date',
                      date: _expiryDate,
                      icon: Icons.event_rounded,
                      onTap: () => _pickDate(isExpiry: true),
                      onClear: () => setState(() => _expiryDate = null))),
            ]),
            const SizedBox(height: 32),

            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: const Icon(Icons.save_rounded),
                label: const Text('Update Document'),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) => Text(text,
      style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: AppTheme.textSecondary));
}

// ─── Date Tile ────────────────────────────────────────────────────────────────

class _DateTile extends StatelessWidget {
  final String label;
  final DateTime? date;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const _DateTile({
    required this.label,
    required this.date,
    required this.icon,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final hasDate = date != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: hasDate
              ? AppTheme.accentElectricBlue.withOpacity(0.07)
              : AppTheme.surfaceLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: hasDate
                  ? AppTheme.accentElectricBlue
                  : AppTheme.dividerColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon,
                  size: 16,
                  color: hasDate
                      ? AppTheme.accentElectricBlue
                      : AppTheme.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                  child: Text(label,
                      style: TextStyle(
                          fontSize: 11,
                          color: hasDate
                              ? AppTheme.accentElectricBlue
                              : AppTheme.textSecondary,
                          fontWeight: FontWeight.w500))),
              if (hasDate)
                GestureDetector(
                    onTap: onClear,
                    child: const Icon(Icons.close_rounded,
                        size: 14, color: AppTheme.textSecondary)),
            ]),
            const SizedBox(height: 6),
            Text(
              hasDate ? du.DateUtils.formatDisplay(date) : 'Tap to set',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight:
                      hasDate ? FontWeight.w600 : FontWeight.w400,
                  color: hasDate
                      ? AppTheme.textPrimary
                      : AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
