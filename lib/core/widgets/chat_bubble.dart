import 'package:flutter/material.dart';
import '../../services/ai_service.dart';
import '../../app/theme.dart';

/// A chat message bubble with two layout variants.
///
/// * [isUser] == true  → right-aligned, primary color background, white text
/// * [isUser] == false → left-aligned, surface color background;
///   shows a small source badge when [source] is provided.
///
/// Requirement: 12.5
class ChatBubble extends StatelessWidget {
  final String message;
  final bool isUser;

  /// AI source label shown on AI bubbles. Ignored when [isUser] is true.
  final AISource? source;

  const ChatBubble({
    super.key,
    required this.message,
    required this.isUser,
    this.source,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            _AiAvatar(),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: isUser ? _UserBubble(message: message) : _AiBubble(message: message, source: source),
          ),
          if (isUser) ...[
            const SizedBox(width: 8),
            _UserAvatar(),
          ],
        ],
      ),
    );
  }
}

// ─── User bubble ─────────────────────────────────────────────────────────────

class _UserBubble extends StatelessWidget {
  final String message;

  const _UserBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: primary,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(18),
          topRight: Radius.circular(18),
          bottomLeft: Radius.circular(18),
          bottomRight: Radius.circular(4),
        ),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          height: 1.4,
        ),
      ),
    );
  }
}

// ─── AI bubble ───────────────────────────────────────────────────────────────

class _AiBubble extends StatelessWidget {
  final String message;
  final AISource? source;

  const _AiBubble({required this.message, this.source});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(18),
            ),
            border: Border.all(
              color: colorScheme.outline.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: Text(
            message,
            style: TextStyle(
              color: colorScheme.onSurface,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ),
        if (source != null) ...[
          const SizedBox(height: 4),
          _SourceBadge(source: source!),
        ],
      ],
    );
  }
}

// ─── Source badge ─────────────────────────────────────────────────────────────

class _SourceBadge extends StatelessWidget {
  final AISource source;

  const _SourceBadge({required this.source});

  @override
  Widget build(BuildContext context) {
    final (label, icon, color) = _resolve();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: color),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  (String, IconData, Color) _resolve() {
    switch (source) {
      case AISource.cloud:
        return ('Cloud AI', Icons.cloud_outlined, AppTheme.accentElectricBlue);
      case AISource.onDevice:
        return ('On-Device AI', Icons.phone_android_outlined, AppTheme.successGreen);
      case AISource.local:
        return ('Local', Icons.offline_bolt_outlined, AppTheme.textSecondary);
    }
  }
}

// ─── Avatars ──────────────────────────────────────────────────────────────────

class _AiAvatar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 14,
      backgroundColor: AppTheme.accentElectricBlue.withOpacity(0.12),
      child: const Icon(
        Icons.auto_awesome,
        size: 14,
        color: AppTheme.accentElectricBlue,
      ),
    );
  }
}

class _UserAvatar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 14,
      backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.15),
      child: Icon(
        Icons.person,
        size: 14,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}
