import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A text input that converts comma- or Enter-separated tokens into chips.
///
/// Each chip has a delete (×) button. The current list is exposed via
/// [onTagsChanged].
///
/// Requirements: 4.2, 4.9
class TagInputField extends StatefulWidget {
  /// Current tag list (controlled).
  final List<String> tags;

  /// Called whenever the tag list changes.
  final ValueChanged<List<String>> onTagsChanged;

  /// Optional hint text for the text field.
  final String hint;

  const TagInputField({
    super.key,
    required this.tags,
    required this.onTagsChanged,
    this.hint = 'Add tags (comma or Enter to separate)',
  });

  @override
  State<TagInputField> createState() => _TagInputFieldState();
}

class _TagInputFieldState extends State<TagInputField> {
  late final TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _commitText(String text) {
    // Split on commas and trim each part
    final parts = text.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty);
    if (parts.isEmpty) {
      _controller.clear();
      return;
    }

    final updated = List<String>.from(widget.tags);
    for (final tag in parts) {
      if (!updated.contains(tag)) {
        updated.add(tag);
      }
    }
    _controller.clear();
    widget.onTagsChanged(updated);
  }

  void _removeTag(String tag) {
    final updated = List<String>.from(widget.tags)..remove(tag);
    widget.onTagsChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Chip wrap ──────────────────────────────────────────────────
        if (widget.tags.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: widget.tags.map((tag) {
              return InputChip(
                label: Text(tag, style: const TextStyle(fontSize: 12)),
                onDeleted: () => _removeTag(tag),
                deleteIconColor: colorScheme.onSurface.withOpacity(0.5),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              );
            }).toList(),
          ),
        if (widget.tags.isNotEmpty) const SizedBox(height: 8),
        // ── Text field ─────────────────────────────────────────────────
        KeyboardListener(
          focusNode: FocusNode(),
          onKeyEvent: (event) {
            if (event is KeyDownEvent &&
                event.logicalKey == LogicalKeyboardKey.enter) {
              _commitText(_controller.text);
            }
          },
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            decoration: InputDecoration(
              hintText: widget.hint,
              suffixIcon: IconButton(
                icon: const Icon(Icons.add, size: 20),
                tooltip: 'Add tag',
                onPressed: () => _commitText(_controller.text),
              ),
            ),
            onSubmitted: _commitText,
            onChanged: (value) {
              // Auto-commit when the user types a comma
              if (value.contains(',')) {
                _commitText(value);
              }
            },
            textInputAction: TextInputAction.done,
          ),
        ),
      ],
    );
  }
}
