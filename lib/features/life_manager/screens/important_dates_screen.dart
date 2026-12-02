import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/task_provider.dart';
import '../../../models/task_model.dart';
import '../../../core/utils/date_utils.dart' as du;

class ImportantDatesScreen extends StatelessWidget {
  const ImportantDatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();
    final dates = provider.importantDates;

    return Scaffold(
      appBar: AppBar(title: const Text('Important Dates')),
      body: dates.isEmpty
          ? _EmptyState()
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              itemCount: dates.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _DateCard(date: dates[i]),
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_important_dates',
        onPressed: () => _showAddDialog(context),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _AddDateSheet(),
    );
  }
}

// ─── Date Card ────────────────────────────────────────────────────────────────

class _DateCard extends StatelessWidget {
  final ImportantDateModel date;
  const _DateCard({required this.date});

  IconData get _typeIcon {
    switch (date.type) {
      case 'Birthday':
        return Icons.cake_rounded;
      case 'Anniversary':
        return Icons.favorite_rounded;
      case 'Medical Appointment':
        return Icons.medical_services_rounded;
      case 'Meeting':
        return Icons.groups_rounded;
      case 'Deadline':
        return Icons.warning_rounded;
      case 'Holiday':
        return Icons.beach_access_rounded;
      default:
        return Icons.event_rounded;
    }
  }

  Color get _typeColor {
    switch (date.type) {
      case 'Birthday':
        return const Color(0xFFEC4899);
      case 'Anniversary':
        return const Color(0xFFEF4444);
      case 'Medical Appointment':
        return const Color(0xFF0891B2);
      case 'Meeting':
        return const Color(0xFF7C3AED);
      case 'Deadline':
        return AppTheme.expiringOrange;
      case 'Holiday':
        return AppTheme.successGreen;
      default:
        return AppTheme.accentElectricBlue;
    }
  }

  String get _daysLabel {
    final d = date.daysUntilNext;
    if (d == 0) return 'Today!';
    if (d == 1) return 'Tomorrow';
    if (d < 0) return 'Past';
    return 'In $d days';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<TaskProvider>();
    final daysUntil = date.daysUntilNext;
    final isUrgent = daysUntil <= 7 && daysUntil >= 0;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onLongPress: () => _showOptions(context, provider),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: _typeColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(_typeIcon, color: _typeColor, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(date.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14)),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(date.type,
                            style: Theme.of(context).textTheme.bodySmall),
                        if (date.isRecurringAnnually)
                          const Padding(
                            padding: EdgeInsets.only(left: 6),
                            child: Icon(Icons.repeat_rounded,
                                size: 12, color: AppTheme.textSecondary),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      du.DateUtils.formatDisplay(date.date),
                      style: TextStyle(
                          fontSize: 12,
                          color: _typeColor,
                          fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isUrgent
                          ? AppTheme.expiringOrange.withOpacity(0.1)
                          : _typeColor.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _daysLabel,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isUrgent ? AppTheme.expiringOrange : _typeColor),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showOptions(BuildContext context, TaskProvider provider) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.delete_rounded,
                  color: AppTheme.errorRed),
              title: const Text('Delete',
                  style: TextStyle(color: AppTheme.errorRed)),
              onTap: () {
                Navigator.pop(context);
                provider.deleteDate(date.id!);
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Empty State ──────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_outlined,
              size: 80, color: AppTheme.textSecondary.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text('No important dates',
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(color: AppTheme.textSecondary)),
          const SizedBox(height: 8),
          Text('Tap + to add birthdays, anniversaries and more',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}

// ─── Add Date Sheet ───────────────────────────────────────────────────────────

class _AddDateSheet extends StatefulWidget {
  @override
  State<_AddDateSheet> createState() => _AddDateSheetState();
}

class _AddDateSheetState extends State<_AddDateSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _type = AppConstants.importantDateTypes.first;
  DateTime _date = DateTime.now();
  bool _recurring = true;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: AppTheme.dividerColor,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              Text('New Important Date',
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 16),

              TextFormField(
                controller: _titleCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration:
                    const InputDecoration(hintText: 'e.g., Mom\'s Birthday'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _type,
                decoration: const InputDecoration(labelText: 'Type'),
                items: AppConstants.importantDateTypes
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) => setState(() => _type = v!),
              ),
              const SizedBox(height: 12),

              // Date picker
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(1900),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setState(() => _date = picked);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppTheme.dividerColor),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded,
                          size: 18, color: AppTheme.textSecondary),
                      const SizedBox(width: 8),
                      Text(du.DateUtils.formatDisplay(_date),
                          style: const TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              SwitchListTile(
                value: _recurring,
                onChanged: (v) => setState(() => _recurring = v),
                title: const Text('Repeats annually'),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _submit,
                  child: const Text('Save Date'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<TaskProvider>();
    final auth = context.read<AuthProvider>();
    final userId = auth.currentUserId;
    if (userId == null) return;

    await provider.addDate(ImportantDateModel(
      userId: userId,
      title: _titleCtrl.text.trim(),
      type: _type,
      date: _date,
      notes:
          _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      isRecurringAnnually: _recurring,
    ));
    if (mounted) Navigator.pop(context);
  }
}
