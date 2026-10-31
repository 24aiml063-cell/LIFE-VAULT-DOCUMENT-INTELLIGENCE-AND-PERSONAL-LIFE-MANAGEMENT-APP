import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/document_provider.dart';
import '../../../models/document_model.dart';
import '../../../services/document_service.dart';
import '../../../core/utils/date_utils.dart' as du;

class AddDocumentScreen extends StatefulWidget {
  const AddDocumentScreen({super.key});

  @override
  State<AddDocumentScreen> createState() => _AddDocumentScreenState();
}

class _AddDocumentScreenState extends State<AddDocumentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _tagsCtrl = TextEditingController();

  String _selectedCategory = AppConstants.documentCategories.first;
  DateTime? _issueDate;
  DateTime? _expiryDate;
  String? _pickedFilePath;
  String? _fileType;
  bool _isSaving = false;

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
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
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
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (result == null) return;

    String? path;
    String? type;

    if (result == 'pdf') {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (res != null && res.files.single.path != null) {
        path = res.files.single.path;
        type = 'pdf';
      }
    } else if (result == 'gallery') {
      final img =
          await ImagePicker().pickImage(source: ImageSource.gallery);
      if (img != null) {
        path = img.path;
        type = 'image';
      }
    } else if (result == 'camera') {
      final img =
          await ImagePicker().pickImage(source: ImageSource.camera);
      if (img != null) {
        path = img.path;
        type = 'image';
      }
    }

    if (path != null) {
      setState(() {
        _pickedFilePath = path;
        _fileType = type;
      });
    }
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
      setState(() {
        if (isExpiry) {
          _expiryDate = picked;
        } else {
          _issueDate = picked;
        }
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final auth = context.read<AuthProvider>();
    final docProvider = context.read<DocumentProvider>();
    final userId = auth.currentUserId;
    if (userId == null) return;

    String? savedPath;
    String? savedType;

    // Save file if picked
    if (_pickedFilePath != null) {
      try {
        final storage = DocumentStorageService.instance;
        if (_fileType == 'image') {
          savedPath = await storage.saveCompressedImage(
              _pickedFilePath!, _nameCtrl.text.trim());
          savedType = 'image';
        } else {
          savedPath = await storage.saveFile(
              _pickedFilePath!, _nameCtrl.text.trim());
          savedType = 'pdf';
        }
      } catch (_) {
        savedPath = _pickedFilePath;
        savedType = _fileType;
      }
    }

    final doc = DocumentModel(
      userId: userId,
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

    final success = await docProvider.addDocument(doc);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Document saved successfully')),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to save document')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Document'),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else
            TextButton(
              onPressed: _save,
              child: const Text('Save',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── File picker ──
            _buildFilePicker(),
            const SizedBox(height: 20),

            // ── Document name ──
            _buildLabel('Document Name *'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'e.g., Passport, Driving License…',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Name is required' : null,
            ),
            const SizedBox(height: 16),

            // ── Category ──
            _buildLabel('Category *'),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: const InputDecoration(hintText: 'Select category'),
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
              decoration: const InputDecoration(hintText: 'Add notes…'),
            ),
            const SizedBox(height: 16),

            // ── Tags ──
            _buildLabel('Tags (optional, comma-separated)'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _tagsCtrl,
              decoration: const InputDecoration(
                  hintText: 'e.g., important, government, travel'),
            ),
            const SizedBox(height: 20),

            // ── Dates ──
            _buildLabel('Dates'),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _DateTile(
                    label: 'Issue Date',
                    date: _issueDate,
                    icon: Icons.calendar_today_rounded,
                    onTap: () => _pickDate(isExpiry: false),
                    onClear: () => setState(() => _issueDate = null),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DateTile(
                    label: 'Expiry Date',
                    date: _expiryDate,
                    icon: Icons.event_rounded,
                    onTap: () => _pickDate(isExpiry: true),
                    onClear: () => setState(() => _expiryDate = null),
                    isExpiry: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // ── Save button ──
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: const Icon(Icons.save_rounded),
                label: const Text('Save Document'),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildFilePicker() {
    final hasFile = _pickedFilePath != null;
    return GestureDetector(
      onTap: _pickFile,
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          color: hasFile
              ? AppTheme.accentElectricBlue.withOpacity(0.06)
              : AppTheme.surfaceLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: hasFile ? AppTheme.accentElectricBlue : AppTheme.dividerColor,
            width: hasFile ? 1.5 : 1,
            style: BorderStyle.solid,
          ),
        ),
        child: hasFile
            ? _fileType == 'image'
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.file(File(_pickedFilePath!),
                            fit: BoxFit.cover),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: () => setState(
                                () => _pickedFilePath = null),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Icon(Icons.close,
                                  color: Colors.white, size: 16),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.picture_as_pdf_rounded,
                          color: AppTheme.errorRed, size: 36),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _pickedFilePath!.split('/').last,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(() => _pickedFilePath = null),
                      ),
                    ],
                  )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.upload_file_rounded,
                      size: 36, color: AppTheme.textSecondary.withOpacity(0.5)),
                  const SizedBox(height: 8),
                  Text('Tap to attach PDF or Image',
                      style: TextStyle(
                          color: AppTheme.textSecondary.withOpacity(0.7),
                          fontSize: 13)),
                ],
              ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(text,
        style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: AppTheme.textSecondary));
  }
}

// ─── Date Tile ────────────────────────────────────────────────────────────────

class _DateTile extends StatelessWidget {
  final String label;
  final DateTime? date;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback onClear;
  final bool isExpiry;

  const _DateTile({
    required this.label,
    required this.date,
    required this.icon,
    required this.onTap,
    required this.onClear,
    this.isExpiry = false,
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
            color: hasDate ? AppTheme.accentElectricBlue : AppTheme.dividerColor,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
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
                          fontWeight: FontWeight.w500)),
                ),
                if (hasDate)
                  GestureDetector(
                    onTap: onClear,
                    child: const Icon(Icons.close_rounded,
                        size: 14, color: AppTheme.textSecondary),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              hasDate ? du.DateUtils.formatDisplay(date) : 'Tap to set',
              style: TextStyle(
                fontSize: 13,
                fontWeight: hasDate ? FontWeight.w600 : FontWeight.w400,
                color:
                    hasDate ? AppTheme.textPrimary : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
