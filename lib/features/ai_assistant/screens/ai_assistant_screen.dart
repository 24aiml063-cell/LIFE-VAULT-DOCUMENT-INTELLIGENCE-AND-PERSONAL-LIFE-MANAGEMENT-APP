import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/document_provider.dart';
import '../../../providers/task_provider.dart';
import '../../../providers/reminder_provider.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _isLoading = false;
  GenerativeModel? _model;
  ChatSession? _chat;

  // API key — in production, use flutter_secure_storage or env
  static const String _apiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  @override
  void initState() {
    super.initState();
    _initializeAI();
    _addWelcomeMessage();
  }

  void _initializeAI() {
    if (_apiKey.isEmpty) return;
    try {
      _model = GenerativeModel(
        model: AppConstants.geminiModel,
        apiKey: _apiKey,
      );
      _chat = _model!.startChat();
    } catch (_) {}
  }

  void _addWelcomeMessage() {
    _messages.add(const _ChatMessage(
      role: _Role.assistant,
      text:
          "Hi! I'm your LifeVault AI assistant 🤖\n\nI can help you with:\n• Document management tips\n• Reminders & scheduling advice\n• Task prioritization\n• General life organization\n\nHow can I assist you today?",
    ));
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add(_ChatMessage(role: _Role.user, text: text));
      _isLoading = true;
    });
    _inputCtrl.clear();
    _scrollToBottom();

    try {
      final response = await _generateResponse(text);
      setState(() {
        _messages.add(_ChatMessage(role: _Role.assistant, text: response));
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _messages.add(const _ChatMessage(
          role: _Role.assistant,
          text:
              "I'm sorry, I couldn't process that request. Please check your API key or try again.",
        ));
        _isLoading = false;
      });
    }
    _scrollToBottom();
  }

  Future<String> _generateResponse(String userMessage) async {
    // Build context from user's data
    final docProvider = context.read<DocumentProvider>();
    final taskProvider = context.read<TaskProvider>();
    final reminderProvider = context.read<ReminderProvider>();
    final auth = context.read<AuthProvider>();

    final docCount = docProvider.allDocuments.length;
    final expiringCount = docProvider.expiringDocuments.length;
    final pendingTasks = taskProvider.pendingTasks.length;
    final upcomingReminders = reminderProvider.upcoming.length;
    final userName = auth.currentUser?.name ?? 'User';

    final systemContext = '''
You are LifeVault AI, a personal assistant embedded in a document management and life organization app.
User's name: $userName
Their data summary:
- Total documents: $docCount
- Documents expiring soon: $expiringCount
- Pending tasks: $pendingTasks
- Upcoming reminders: $upcomingReminders
- Overdue tasks: ${taskProvider.overdueTasks.length}

Be concise, helpful, and friendly. Format responses clearly with line breaks.
If API key is not configured, provide helpful offline responses about document management and life organization.
''';

    if (_chat != null) {
      // First message includes system context
      if (_messages.length == 2) {
        final response = await _chat!.sendMessage(
          Content.text('$systemContext\n\nUser: $userMessage'),
        );
        return response.text ?? 'I could not generate a response.';
      } else {
        final response =
            await _chat!.sendMessage(Content.text(userMessage));
        return response.text ?? 'I could not generate a response.';
      }
    } else {
      // Offline mode — smart local responses
      return _offlineResponse(userMessage, docCount, expiringCount,
          pendingTasks, upcomingReminders);
    }
  }

  String _offlineResponse(String msg, int docs, int expiring, int tasks,
      int reminders) {
    final lower = msg.toLowerCase();

    if (lower.contains('document') || lower.contains('doc')) {
      if (expiring > 0) {
        return 'You have $docs documents in LifeVault. ⚠️ $expiring document${expiring > 1 ? 's are' : ' is'} expiring soon — tap "Documents" to review them.';
      }
      return 'You have $docs documents stored safely in LifeVault. All documents are currently active! 📂';
    }

    if (lower.contains('task') || lower.contains('todo')) {
      return 'You have $tasks pending task${tasks == 1 ? '' : 's'}. Tap the "Life Manager" → "Tasks" to manage them efficiently.';
    }

    if (lower.contains('reminder')) {
      return 'You have $reminders upcoming reminder${reminders == 1 ? '' : 's'}. Head to the Reminders tab to view and manage them.';
    }

    if (lower.contains('tip') || lower.contains('advice') || lower.contains('help')) {
      final tips = [
        '📄 Keep your important documents organized by category for easy access.',
        '⏰ Set reminders 30 days before document expiry to avoid last-minute hassle.',
        '✅ Break large tasks into smaller ones and prioritize by High/Medium/Low.',
        '📝 Use Notes to jot down ideas before they slip away.',
        '🎂 Add birthdays and anniversaries so you never miss them!',
      ];
      return tips[DateTime.now().second % tips.length];
    }

    if (lower.contains('hello') || lower.contains('hi') || lower.contains('hey')) {
      return 'Hello! 👋 I\'m your LifeVault assistant. You have $docs documents, $tasks pending tasks, and $reminders upcoming reminders. How can I help you today?';
    }

    return 'To use AI features, please configure your Gemini API key in settings. In the meantime, I can tell you that you have $docs documents, $tasks tasks, and $reminders reminders. Try asking me about your documents, tasks, or reminders!';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.accentElectricBlue, AppTheme.primaryRoyalBlue],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.auto_awesome_rounded,
                  color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            const Text('AI Assistant'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Clear chat',
            onPressed: () {
              setState(() {
                _messages.clear();
                _addWelcomeMessage();
                if (_model != null) _chat = _model!.startChat();
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // ── API key warning ──
          if (_apiKey.isEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.warningAmber.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: AppTheme.warningAmber.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      color: AppTheme.warningAmber, size: 16),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'AI is in offline mode. Set GEMINI_API_KEY for full AI features.',
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.warningAmber),
                    ),
                  ),
                ],
              ),
            ),

          // ── Suggestion chips ──
          if (_messages.length <= 1) _buildSuggestions(),

          // ── Chat messages ──
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              itemCount: _messages.length + (_isLoading ? 1 : 0),
              itemBuilder: (_, i) {
                if (_isLoading && i == _messages.length) {
                  return const _TypingIndicator();
                }
                return _MessageBubble(message: _messages[i]);
              },
            ),
          ),

          // ── Input bar ──
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildSuggestions() {
    final suggestions = [
      'How many documents are expiring?',
      'Give me a productivity tip',
      'What tasks are pending?',
      'Summarize my reminders',
    ];

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: suggestions.map((s) {
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              label: Text(s, style: const TextStyle(fontSize: 12)),
              onPressed: () {
                _inputCtrl.text = s;
                _send();
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(
          16, 8, 16, MediaQuery.of(context).viewInsets.bottom + 12),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).dividerColor,
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _inputCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Ask me anything…',
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onSubmitted: (_) => _send(),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _isLoading ? null : _send,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _isLoading
                    ? AppTheme.textSecondary
                    : AppTheme.accentElectricBlue,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.send_rounded,
                  color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Data ─────────────────────────────────────────────────────────────────────

enum _Role { user, assistant }

class _ChatMessage {
  final _Role role;
  final String text;
  const _ChatMessage({required this.role, required this.text});
}

// ─── Widgets ──────────────────────────────────────────────────────────────────

class _MessageBubble extends StatelessWidget {
  final _ChatMessage message;
  const _MessageBubble({required this.message});

  bool get _isUser => message.role == _Role.user;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            _isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!_isUser) ...[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    AppTheme.accentElectricBlue,
                    AppTheme.primaryRoyalBlue
                  ],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.auto_awesome_rounded,
                  color: Colors.white, size: 16),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: _isUser
                    ? AppTheme.accentElectricBlue
                    : Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: _isUser
                      ? const Radius.circular(16)
                      : const Radius.circular(4),
                  bottomRight: _isUser
                      ? const Radius.circular(4)
                      : const Radius.circular(16),
                ),
                border: _isUser
                    ? null
                    : Border.all(color: AppTheme.dividerColor),
              ),
              child: Text(
                message.text,
                style: TextStyle(
                  color: _isUser ? Colors.white : null,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ),
          ),
          if (_isUser) ...[
            const SizedBox(width: 8),
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: AppTheme.accentElectricBlue.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.person_rounded,
                  color: AppTheme.accentElectricBlue, size: 16),
            ),
          ],
        ],
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.3, end: 1.0).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppTheme.accentElectricBlue,
                  AppTheme.primaryRoyalBlue
                ],
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.auto_awesome_rounded,
                color: Colors.white, size: 16),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.dividerColor),
            ),
            child: AnimatedBuilder(
              animation: _animation,
              builder: (_, __) => Row(
                children: List.generate(3, (i) {
                  return Padding(
                    padding: EdgeInsets.only(right: i < 2 ? 4 : 0),
                    child: Opacity(
                      opacity: i == 0
                          ? _animation.value
                          : i == 1
                              ? (_animation.value + 0.3).clamp(0.3, 1.0)
                              : (1.3 - _animation.value).clamp(0.3, 1.0),
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: AppTheme.textSecondary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
