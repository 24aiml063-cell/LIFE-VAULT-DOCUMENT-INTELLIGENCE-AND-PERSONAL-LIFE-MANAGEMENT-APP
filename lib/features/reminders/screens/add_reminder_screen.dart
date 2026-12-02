import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/reminder_provider.dart';
import '../../../models/reminder_model.dart';
import '../../../core/utils/date_utils.dart' as du;

class AddReminderScreen extends StatefulWidget {
  final Map<String, dynamic>? initialArgs;
  const AddReminderScreen({super.key, this.initialArgs});

  @override
  State<AddReminderScreen> createState() => _AddReminderScreenState();
}

class _AddReminderScreenState extends State<AddReminderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  DateTime _remindAt = DateTime.now().add(const Duration(hours: 1));
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Pre-fill from args if provided
    final args = widget.initialArgs;
    if (args != null) {
      if (args['title'] != null) {
        _titleCtrl.text = args['title'] as String;
      }
      if (args['remindAt'] != null) {
        _remindAt = args['remindAt'] as DateTime;
      }
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _remindAt,
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_remindAt),
    );
    if (!mounted) return;

    setState(() {
      _remindAt = DateTime(
        picked.year,
        picked.month,
        picked.day,
        pickedTime?.hour ?? _remindAt.hour,
        pickedTime?.minute ?? _remindAt.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final auth = context.read<AuthProvider>();
    final provider = context.read<ReminderProvider>();
    final userId = auth.currentUserId;
    if (userId == null) {
      setState(() => _isSaving = false);
      return;
    }

    final reminder = ReminderModel(
      userId: userId,
      title: _titleCtrl.text.trim(),
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      remindAt: _remindAt,
      reminderType: 'custom',
    );

    final success = await provider.addReminder(reminder);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reminder set successfully')),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save reminder. The time may be in the past.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Reminder'),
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
            // ── Date time selector ──
            _buildDateTimeTile(isDark),
            const SizedBox(height: 20),

            // ── Title ──
            _buildLabel('Reminder Title *'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _titleCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'What do you want to be reminded about?',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Title is required' : null,
            ),
            const SizedBox(height: 16),

            // ── Notes ──
            _buildLabel('Notes (optional)'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Add more details…',
              ),
            ),
            const SizedBox(height: 32),

            // ── Quick picks ──
            _buildLabel('Quick Times'),
            const SizedBox(height: 10),
            _buildQuickPicks(),
            const SizedBox(height: 32),

            // ── Save ──
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: const Icon(Icons.alarm_add_rounded),
                label: const Text('Set Reminder'),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildDateTimeTile(bool isDark) {
    return GestureDetector(
      onTap: _pickDate,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.primaryDeepNavy, AppTheme.primaryRoyalBlue],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            const Icon(Icons.event_rounded, color: Colors.white, size: 28),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    du.DateUtils.formatDisplay(_remindAt),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTime(_remindAt),
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.8), fontSize: 14),
                  ),
                ],
              ),
            ),
            Icon(Icons.edit_rounded,
                color: Colors.white.withOpacity(0.7), size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickPicks() {
    final now = DateTime.now();
    final todayAt8pm = DateTime(now.year, now.month, now.day, 20);
    final options = [
      _QuickTime('In 1 hour', now.add(const Duration(hours: 1))),
      _QuickTime(
        'Tonight 8PM',
        // If 8PM is already past today, push to tomorrow
        todayAt8pm.isAfter(now)
            ? todayAt8pm
            : todayAt8pm.add(const Duration(days: 1)),
      ),
      _QuickTime('Tomorrow 9AM',
          DateTime(now.year, now.month, now.day, 9).add(const Duration(days: 1))),
      _QuickTime('Next week',
          DateTime(now.year, now.month, now.day, 9).add(const Duration(days: 7))),
    ];

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: options.map((o) {
        final isSelected = _remindAt.year == o.time.year &&
            _remindAt.month == o.time.month &&
            _remindAt.day == o.time.day &&
            _remindAt.hour == o.time.hour;
        return GestureDetector(
          onTap: () => setState(() => _remindAt = o.time),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppTheme.accentElectricBlue
                  : AppTheme.accentElectricBlue.withOpacity(0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: isSelected
                      ? AppTheme.accentElectricBlue
                      : AppTheme.accentElectricBlue.withOpacity(0.3)),
            ),
            child: Text(o.label,
                style: TextStyle(
                    color: isSelected
                        ? Colors.white
                        : AppTheme.accentElectricBlue,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
        );
      }).toList(),
    );
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour < 12 ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  Widget _buildLabel(String text) => Text(text,
      style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: AppTheme.textSecondary));
}

class _QuickTime {
  final String label;
  final DateTime time;
  const _QuickTime(this.label, this.time);
}
