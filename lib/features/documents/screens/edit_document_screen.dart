import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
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
  late final TextEditingController _tagsCtrl;

  late String _selectedCategory;
  DateTime? _issueDate;
  DateTime? _expiryDate;
  String? _newFilePath;
  String? _newFileType;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final doc = widget.document;
    _nameCtrl = TextEditingController(text: doc.name);
    _descCtrl = TextEditingController(text: doc.description ?? '');
    _tagsCtrl = TextEditingController(text: doc.tags ?? '');
    _selectedCategory = doc.category;
    _issueDate = doc.issueDate;
    _expiryDate = doc.expiryDate;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _tagsCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_rounded,
                  color: AppTheme.errorRed),
              title: const Text('Pick PDF'),
              onTap: () => Navigator.pop(context, 'pdf'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded,
                  color: AppTheme.accentElectricBlue),
              title: const Text('Pick Image from Gallery'),
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded,
                  color: AppTheme.successGreen),
              title: const Text('Take Photo'),
              onTap: () => Navigator.pop(context, 'camera'),
            ),
          ],
        ),
      ),
    );
    if (result == null) return;

    String? path;
    String? type;
    if (result == 'pdf') {
      final res = await FilePicker.platform
          .pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
      if (res != null && res.files.single.path != null) {
        path = res.files.single.path;
        type = 'pdf';
      }
    } else if (result == 'gallery') {
      final img =
          await ImagePicker().pickImage(source: ImageSource.gallery);
      if (img != null) { path = img.path; type = 'image'; }
    } else {
      final img =
          await ImagePicker().pickImage(source: ImageSource.camera);
      if (img != null) { path = img.path; type = 'image'; }
    }
    if (path != null) setState(() { _newFilePath = path; _newFileType = type; });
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
    if (picked != null) setState(() => isExpiry ? _expiryDate = picked : _issueDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    String? savedPath = widget.document.filePath;
    String? savedType = widget.document.fileType;

    if (_newFilePath != null) {
      try {
        final storage = DocumentStorageService.instance;
        if (_newFileType == 'image') {
          savedPath = await storage.saveCompressedImage(
              _newFilePath!, _nameCtrl.text.trim());
          savedType = 'image';
        } else {
          savedPath = await storage.saveFile(
              _newFilePath!, _nameCtrl.text.trim());
          savedType = 'pdf';
        }
      } catch (_) {
        savedPath = _newFilePath;
        savedType = _newFileType;
      }
    }

    final updated = widget.document.copyWith(
      name: _nameCtrl.text.trim(),
      category: _selectedCategory,
      description:
          _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
      filePath: savedPath,
      fileType: savedType,
      issueDate: _issueDate,
      expiryDate: _expiryDate,
      tags: _tagsCtrl.text.trim().isEmpty ? null : _tagsCtrl.text.trim(),
    );

    final success =
        await context.read<DocumentProvider>().updateDocument(updated);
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

  @override
  Widget build(BuildContext context) {
    final currentFilePath =
        _newFilePath ?? widget.document.filePath;
    final currentFileType =
        _newFilePath != null ? _newFileType : widget.document.fileType;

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
            // ── File preview / picker ──
            if (currentFilePath != null)
              _buildFilePreviewer(currentFilePath, currentFileType),
            GestureDetector(
              onTap: _pickFile,
              child: Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  border: Border.all(color: AppTheme.accentElectricBlue),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.attach_file_rounded,
                        color: AppTheme.accentElectricBlue, size: 18),
                    SizedBox(width: 8),
                    Text('Change File',
                        style: TextStyle(color: AppTheme.accentElectricBlue,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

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

            _buildLabel('Description (optional)'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Notes…'),
            ),
            const SizedBox(height: 16),

            _buildLabel('Tags (comma-separated)'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _tagsCtrl,
              decoration:
                  const InputDecoration(hintText: 'tag1, tag2…'),
            ),
            const SizedBox(height: 20),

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

  Widget _buildFilePreviewer(String path, String? type) {
    if (type == 'image' && File(path).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(File(path),
            height: 120, width: double.infinity, fit: BoxFit.cover),
      );
    }
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: AppTheme.errorRed.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.errorRed.withOpacity(0.2)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          const Icon(Icons.picture_as_pdf_rounded,
              color: AppTheme.errorRed),
          const SizedBox(width: 12),
          Expanded(
            child: Text(path.split('/').last,
                maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) => Text(text,
      style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: AppTheme.textSecondary));
}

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
