import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/file_attachment_card.dart';
import '../../../core/widgets/tag_input_field.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/document_provider.dart';
import '../../../providers/reminder_provider.dart';
import '../../../models/document_model.dart';
import '../../../models/reminder_model.dart';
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

  String _selectedCategory = AppConstants.documentCategories.first;
  DateTime? _issueDate;
  DateTime? _expiryDate;
  String? _filePath;
  String? _fileType;
  List<String> _tags = [];
  bool _isSaving = false;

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
    if (userId == null) {
      setState(() => _isSaving = false);
      return;
    }

    String? savedPath;
    String? savedType;

    // Save file if attached
    if (_filePath != null) {
      try {
        final storage = DocumentStorageService.instance;
        if (_fileType == 'image') {
          savedPath = await storage.saveCompressedImage(
              _filePath!, _nameCtrl.text.trim());
          savedType = 'image';
        } else {
          savedPath =
              await storage.saveFile(_filePath!, _nameCtrl.text.trim());
          savedType = 'pdf';
        }
      } catch (_) {
        savedPath = _filePath;
        savedType = _fileType;
      }
    }

    final tagsStr = _tags.isEmpty ? null : _tags.join(', ');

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
      tags: tagsStr,
    );

    final success = await docProvider.addDocument(doc);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Document saved successfully')),
      );

      // ── 30-day reminder prompt when expiry date is set ──────────────────
      if (_expiryDate != null && mounted) {
        final wantReminder = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Create Reminder?'),
            content: const Text(
                'Would you like to create a 30-day reminder before this document expires?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('No'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Yes'),
              ),
            ],
          ),
        );

        if (wantReminder == true && mounted) {
          final remindAt = _expiryDate!.subtract(const Duration(days: 30));
          // Only schedule if reminder date is in the future
          if (remindAt.isAfter(DateTime.now())) {
            final reminder = ReminderModel(
              userId: userId,
              title: '${_nameCtrl.text.trim()} expires soon',
              notes:
                  'Your document "${_nameCtrl.text.trim()}" expires on ${du.DateUtils.formatDisplay(_expiryDate)}',
              remindAt: remindAt,
              reminderType: AppConstants.reminderTypeDocumentExpiry,
            );
            await context.read<ReminderProvider>().addReminder(reminder);
          }
        }
      }

      if (mounted) Navigator.pop(context);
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
            // ── File attachment ──
            FileAttachmentCard(
              filePath: _filePath,
              fileType: _fileType,
              onFileChanged: (p) => setState(() => _filePath = p),
              onFileTypeChanged: (t) => setState(() => _fileType = t),
            ),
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
                : AppTheme.dividerColor,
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
