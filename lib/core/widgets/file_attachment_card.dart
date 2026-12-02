import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import '../../app/theme.dart';

/// A card that lets the user attach a PDF or image file.
///
/// Shows the attached filename and type when a file is selected, and provides
/// buttons to pick a PDF, pick an image, or remove the current attachment.
///
/// Requirements: 4.2, 4.9
class FileAttachmentCard extends StatelessWidget {
  /// Currently attached file path (null when no file attached).
  final String? filePath;

  /// Currently attached file type: 'pdf' | 'image' | null.
  final String? fileType;

  /// Called when the file path changes (null = removed).
  final ValueChanged<String?>? onFileChanged;

  /// Called when the file type changes (null = removed).
  final ValueChanged<String?>? onFileTypeChanged;

  const FileAttachmentCard({
    super.key,
    this.filePath,
    this.fileType,
    this.onFileChanged,
    this.onFileTypeChanged,
  });

  bool get _hasFile => filePath != null && filePath!.isNotEmpty;

  String get _fileName {
    if (filePath == null) return '';
    final parts = filePath!.replaceAll('\\', '/').split('/');
    return parts.last;
  }

  IconData get _fileIcon {
    if (fileType == 'pdf') return Icons.picture_as_pdf_outlined;
    if (fileType == 'image') return Icons.image_outlined;
    return Icons.attach_file;
  }

  Color get _fileColor {
    if (fileType == 'pdf') return AppTheme.errorRed;
    if (fileType == 'image') return AppTheme.accentElectricBlue;
    return AppTheme.textSecondary;
  }

  Future<void> _pickPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result != null && result.files.single.path != null) {
      onFileChanged?.call(result.files.single.path);
      onFileTypeChanged?.call('pdf');
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      onFileChanged?.call(image.path);
      onFileTypeChanged?.call('image');
    }
  }

  void _removeFile() {
    onFileChanged?.call(null);
    onFileTypeChanged?.call(null);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────────
            Row(
              children: [
                const Icon(Icons.attach_file, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Attachment',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // ── Attached file preview ──────────────────────────────────
            if (_hasFile) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _fileColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _fileColor.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(_fileIcon, color: _fileColor, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _fileName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            fileType?.toUpperCase() ?? '',
                            style: TextStyle(
                              fontSize: 11,
                              color: _fileColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: _removeFile,
                      tooltip: 'Remove attachment',
                      color: colorScheme.onSurface.withOpacity(0.5),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            // ── Pick buttons ────────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                    label: const Text('PDF', style: TextStyle(fontSize: 13)),
                    onPressed: _pickPdf,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.errorRed,
                      side: BorderSide(
                        color: AppTheme.errorRed.withOpacity(0.5),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.image_outlined, size: 16),
                    label: const Text('Image', style: TextStyle(fontSize: 13)),
                    onPressed: _pickImage,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.accentElectricBlue,
                      side: BorderSide(
                        color: AppTheme.accentElectricBlue.withOpacity(0.5),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
