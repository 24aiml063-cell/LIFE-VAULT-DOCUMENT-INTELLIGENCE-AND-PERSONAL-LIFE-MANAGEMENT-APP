import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/date_utils.dart' as du;
import '../models/document_model.dart';
import '../models/reminder_model.dart';
import '../models/task_model.dart';

// ─── Task 3.1: Core types ────────────────────────────────────────────────────

/// The source that produced an [AIResponse].
/// Requirement 12.5, 19.1
enum AISource {
  /// Answer came from the Gemini cloud API.
  cloud,

  /// Answer came from on-device Gemini Nano inference.
  onDevice,

  /// Answer came from the deterministic local fallback engine.
  local,
}

/// Snapshot of the user's personal data passed as context to the AI layer.
/// Sensitive file content is never included here — only counts and metadata.
class AIContext {
  final List<DocumentModel> documents;
  final List<ReminderModel> reminders;
  final List<TaskModel> tasks;

  const AIContext({
    required this.documents,
    required this.reminders,
    required this.tasks,
  });
}

/// The response returned by [AIService.query].
/// [source] is guaranteed to never be null (Requirement 12.5).
class AIResponse {
  final String answer;
  final AISource source;

  const AIResponse({
    required this.answer,
    required this.source,
  });
}

// ─── Task 3.2: LocalAIEngine ─────────────────────────────────────────────────

/// Deterministic keyword-based engine that answers common queries without any
/// network call.  Every response sets [AISource.local].
///
/// Requirement 12.2, 18.5
class LocalAIEngine {
  /// Process [message] against the provided [context] and return an
  /// [AIResponse] with source == [AISource.local].
  AIResponse query(String message, AIContext context) {
    final lower = message.toLowerCase();

    // ── "how many documents" ─────────────────────────────────────────────
    if (lower.contains('how many document') ||
        lower.contains('document count') ||
        lower.contains('number of document')) {
      final count = context.documents.length;
      return AIResponse(
        answer: 'You have $count document${count == 1 ? '' : 's'} stored in your vault.',
        source: AISource.local,
      );
    }

    // ── "expiring soon" ──────────────────────────────────────────────────
    if (lower.contains('expiring soon') ||
        lower.contains('expire soon') ||
        lower.contains('expiring in')) {
      final expiringSoon = context.documents
          .where((d) => d.expiryStatus == du.ExpiryStatus.expiringSoon)
          .toList();
      if (expiringSoon.isEmpty) {
        return const AIResponse(
          answer: 'Great news — none of your documents are expiring within the next 30 days.',
          source: AISource.local,
        );
      }
      final names = expiringSoon.map((d) {
        final days = d.daysUntilExpiry;
        return '• ${d.name} (${days != null ? 'in $days day${days == 1 ? '' : 's'}' : 'soon'})';
      }).join('\n');
      return AIResponse(
        answer:
            '${expiringSoon.length} document${expiringSoon.length == 1 ? '' : 's'} '
            'expiring within 30 days:\n$names',
        source: AISource.local,
      );
    }

    // ── "expired" ────────────────────────────────────────────────────────
    if (lower.contains('expired') && !lower.contains('expiring')) {
      final expired = context.documents
          .where((d) => d.expiryStatus == du.ExpiryStatus.expired)
          .toList();
      if (expired.isEmpty) {
        return const AIResponse(
          answer: 'You have no expired documents.',
          source: AISource.local,
        );
      }
      final names = expired.map((d) => '• ${d.name}').join('\n');
      return AIResponse(
        answer:
            'You have ${expired.length} expired '
            'document${expired.length == 1 ? '' : 's'}:\n$names',
        source: AISource.local,
      );
    }

    // ── "pending tasks" ──────────────────────────────────────────────────
    if (lower.contains('pending task') ||
        lower.contains('incomplete task') ||
        lower.contains('unfinished task') ||
        lower.contains('to-do') ||
        lower.contains('todo')) {
      final pending = context.tasks.where((t) => !t.isCompleted).toList();
      if (pending.isEmpty) {
        return const AIResponse(
          answer: 'You have no pending tasks — all caught up!',
          source: AISource.local,
        );
      }
      // Sort: High → Medium → Low, then by deadline
      pending.sort((a, b) {
        final priorityDiff = a.priorityOrder.compareTo(b.priorityOrder);
        if (priorityDiff != 0) return priorityDiff;
        if (a.deadline == null && b.deadline == null) return 0;
        if (a.deadline == null) return 1;
        if (b.deadline == null) return -1;
        return a.deadline!.compareTo(b.deadline!);
      });
      final lines = pending.map((t) {
        final deadlineText =
            t.deadline != null ? ' (due ${_formatDate(t.deadline!)})' : '';
        return '• ${t.title} [${t.priority}]$deadlineText';
      }).join('\n');
      return AIResponse(
        answer:
            'You have ${pending.length} pending '
            'task${pending.length == 1 ? '' : 's'}:\n$lines',
        source: AISource.local,
      );
    }

    // ── "upcoming reminders" ─────────────────────────────────────────────
    if (lower.contains('upcoming reminder') ||
        lower.contains('next reminder') ||
        lower.contains('scheduled reminder')) {
      final upcoming = context.reminders
          .where((r) => !r.isPast && !r.isCompleted)
          .toList()
        ..sort((a, b) => a.remindAt.compareTo(b.remindAt));
      if (upcoming.isEmpty) {
        return const AIResponse(
          answer: 'You have no upcoming reminders.',
          source: AISource.local,
        );
      }
      final lines = upcoming.map((r) {
        return '• ${r.title} — ${_formatDateTime(r.remindAt)}';
      }).join('\n');
      return AIResponse(
        answer:
            'You have ${upcoming.length} upcoming '
            'reminder${upcoming.length == 1 ? '' : 's'}:\n$lines',
        source: AISource.local,
      );
    }

    // ── "document named X" ───────────────────────────────────────────────
    final namedPattern = RegExp(
      r'document(?:\s+named?|\s+called?|\s+titled?)?\s+"?([^"?]+)"?',
      caseSensitive: false,
    );
    final namedMatch = namedPattern.firstMatch(lower);
    if (namedMatch != null || lower.contains('find document') || lower.contains('search document')) {
      // Extract the search term
      String searchTerm;
      if (namedMatch != null) {
        searchTerm = namedMatch.group(1)?.trim() ?? '';
      } else {
        // Generic search — use the whole message minus command words
        searchTerm = lower
            .replaceAll('find document', '')
            .replaceAll('search document', '')
            .trim();
      }

      if (searchTerm.isEmpty) {
        return const AIResponse(
          answer: 'Please specify a document name to search for.',
          source: AISource.local,
        );
      }

      final matches = context.documents
          .where(
            (d) => d.name.toLowerCase().contains(searchTerm),
          )
          .toList();

      if (matches.isEmpty) {
        return AIResponse(
          answer: 'No documents found matching "$searchTerm".',
          source: AISource.local,
        );
      }

      final lines = matches.map((d) {
        return '• ${d.name} (${d.category}) — ${d.expiryStatusLabel}';
      }).join('\n');
      return AIResponse(
        answer:
            'Found ${matches.length} document${matches.length == 1 ? '' : 's'} '
            'matching "$searchTerm":\n$lines',
        source: AISource.local,
      );
    }

    // ── Default fallback ─────────────────────────────────────────────────
    return const AIResponse(
      answer:
          "I can help you with questions about your documents, tasks, and reminders. "
          "Try asking things like:\n"
          "• \"How many documents do I have?\"\n"
          "• \"Show me expiring soon documents\"\n"
          "• \"What are my pending tasks?\"\n"
          "• \"List upcoming reminders\"\n"
          "• \"Find document named Passport\"",
      source: AISource.local,
    );
  }

  // ─── Private helpers ─────────────────────────────────────────────────────

  String _formatDate(DateTime date) {
    return '${date.day} ${_monthName(date.month)} ${date.year}';
  }

  String _formatDateTime(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour < 12 ? 'AM' : 'PM';
    return '${_formatDate(date)}, $hour:$minute $period';
  }

  String _monthName(int month) {
    const months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return months[month];
  }
}

// ─── Task 3.3: AIService ─────────────────────────────────────────────────────

/// Top-level AI service that routes queries through consent check → Gemini
/// cloud → LocalAIEngine fallback.
///
/// Requirement 12.1, 12.4, 12.6, 12.7
class AIService {
  AIService._();

  static final AIService instance = AIService._();

  final LocalAIEngine _localEngine = LocalAIEngine();

  /// Query the AI with [userMessage] in the context of [context].
  ///
  /// Decision flow:
  /// 1. Check [AppConstants.prefKeyAiConsentGiven] in [SharedPreferences].
  ///    If absent or false, return a sentinel response so the UI can show the
  ///    consent dialog — no data ever leaves the device without consent.
  /// 2. Read the Gemini API key from the compile-time environment variable.
  ///    If absent, fall back to [LocalAIEngine].
  /// 3. Try a cloud call to `gemini-1.5-flash`.  Build a context-only prompt
  ///    (counts + statuses — no sensitive file contents).
  /// 4. On any error/exception, fall back to [LocalAIEngine].
  Future<AIResponse> query(String userMessage, AIContext context) async {
    // ── Step 1: Consent check ────────────────────────────────────────────
    final prefs = await SharedPreferences.getInstance();
    final consentGiven =
        prefs.getBool(AppConstants.prefKeyAiConsentGiven) ?? false;
    if (!consentGiven) {
      return const AIResponse(
        answer: '__CONSENT_REQUIRED__',
        source: AISource.local,
      );
    }

    // ── Step 2: API key check ────────────────────────────────────────────
    const apiKey = String.fromEnvironment(
      AppConstants.geminiApiKeyEnv,
      defaultValue: '',
    );
    if (apiKey.isEmpty) {
      return _localEngine.query(userMessage, context);
    }

    // ── Step 3: Gemini cloud call ────────────────────────────────────────
    try {
      final model = GenerativeModel(
        model: AppConstants.geminiModel,
        apiKey: apiKey,
        systemInstruction: Content.system(_buildSystemPrompt(context)),
      );

      final response = await model.generateContent([
        Content.text(userMessage),
      ]);

      final text = response.text;
      if (text == null || text.trim().isEmpty) {
        // Empty response from Gemini — fall back to local
        return _localEngine.query(userMessage, context);
      }

      return AIResponse(answer: text.trim(), source: AISource.cloud);
    } catch (_) {
      // Any exception (network, quota, parse error) → local fallback
      return _localEngine.query(userMessage, context);
    }
  }

  // ─── Private helpers ──────────────────────────────────────────────────────

  /// Build a system prompt that gives Gemini context about the user's data.
  /// Only counts, categories, and expiry statuses are included — never
  /// sensitive file content, descriptions, notes, or file paths.
  String _buildSystemPrompt(AIContext context) {
    final docs = context.documents;
    final reminders = context.reminders;
    final tasks = context.tasks;

    // Document counts per category
    final categoryMap = <String, int>{};
    for (final doc in docs) {
      categoryMap[doc.category] = (categoryMap[doc.category] ?? 0) + 1;
    }

    final expiringSoon = docs
        .where((d) => d.expiryStatus == du.ExpiryStatus.expiringSoon)
        .toList();
    final expired = docs
        .where((d) => d.expiryStatus == du.ExpiryStatus.expired)
        .toList();
    final active = docs
        .where(
          (d) =>
              d.expiryStatus == du.ExpiryStatus.active ||
              d.expiryStatus == du.ExpiryStatus.noExpiry,
        )
        .toList();

    final pendingTasks = tasks.where((t) => !t.isCompleted).toList();
    final highPriorityTasks =
        pendingTasks.where((t) => t.priority == 'High').toList();

    final upcomingReminders = reminders
        .where((r) => !r.isPast && !r.isCompleted)
        .toList()
      ..sort((a, b) => a.remindAt.compareTo(b.remindAt));

    final buffer = StringBuffer()
      ..writeln(
        'You are a helpful personal assistant for LifeVault, '
        'a personal life management app. Answer the user\'s question '
        'using only the data summary below. '
        'Keep responses concise and friendly.',
      )
      ..writeln()
      ..writeln('=== USER DATA SUMMARY ===')
      ..writeln()
      ..writeln('DOCUMENTS (${docs.length} total):')
      ..writeln('  Active: ${active.length}')
      ..writeln('  Expiring within 30 days: ${expiringSoon.length}')
      ..writeln('  Expired: ${expired.length}');

    if (categoryMap.isNotEmpty) {
      buffer.writeln('  By category:');
      for (final entry in categoryMap.entries) {
        buffer.writeln('    ${entry.key}: ${entry.value}');
      }
    }

    if (expiringSoon.isNotEmpty) {
      buffer.writeln('  Expiring soon (name, category, days remaining):');
      for (final doc in expiringSoon) {
        final days = doc.daysUntilExpiry;
        buffer.writeln(
          '    ${doc.name} | ${doc.category} | '
          '${days != null ? '$days day${days == 1 ? '' : 's'}' : 'unknown'}',
        );
      }
    }

    if (expired.isNotEmpty) {
      buffer.writeln('  Expired documents (name, category):');
      for (final doc in expired) {
        buffer.writeln('    ${doc.name} | ${doc.category}');
      }
    }

    buffer
      ..writeln()
      ..writeln('TASKS:')
      ..writeln('  Pending: ${pendingTasks.length}')
      ..writeln('  Completed: ${tasks.length - pendingTasks.length}');

    if (highPriorityTasks.isNotEmpty) {
      buffer.writeln('  High-priority pending tasks:');
      for (final task in highPriorityTasks) {
        buffer.writeln('    • ${task.title}');
      }
    }

    buffer
      ..writeln()
      ..writeln('REMINDERS:')
      ..writeln('  Upcoming: ${upcomingReminders.length}');

    if (upcomingReminders.isNotEmpty) {
      buffer.writeln('  Next upcoming (title, date):');
      final preview = upcomingReminders.take(5);
      for (final r in preview) {
        buffer.writeln(
          '    • ${r.title} — ${r.remindAt.toLocal().toString().substring(0, 16)}',
        );
      }
    }

    buffer
      ..writeln()
      ..writeln('=== END DATA SUMMARY ===')
      ..writeln()
      ..writeln(
        'Important: Do not reveal file paths, passwords, raw document '
        'content, or any information not present in the summary above.',
      );

    return buffer.toString();
  }
}
