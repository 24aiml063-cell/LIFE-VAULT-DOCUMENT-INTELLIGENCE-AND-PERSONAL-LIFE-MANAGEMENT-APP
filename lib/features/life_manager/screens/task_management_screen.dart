import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/task_provider.dart';
import '../../../models/task_model.dart';
import '../../../core/utils/date_utils.dart' as du;

class TaskManagementScreen extends StatefulWidget {
  const TaskManagementScreen({super.key});

  @override
  State<TaskManagementScreen> createState() => _TaskManagementScreenState();
}

class _TaskManagementScreenState extends State<TaskManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks'),
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: [
            Tab(
                text:
                    'Pending (${provider.pendingTasks.length})'),
            Tab(
                text:
                    'Completed (${provider.completedTasks.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _TaskList(
              tasks: provider.pendingTasks, isPending: true),
          _TaskList(
              tasks: provider.completedTasks, isPending: false),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_tasks',
        onPressed: () => _showAddTaskDialog(context),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  void _showAddTaskDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => _AddTaskSheet(),
    );
  }
}

// ─── Task List ────────────────────────────────────────────────────────────────

class _TaskList extends StatelessWidget {
  final List<TaskModel> tasks;
  final bool isPending;
  const _TaskList({required this.tasks, required this.isPending});

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
                isPending
                    ? Icons.task_alt_rounded
                    : Icons.check_circle_outline_rounded,
                size: 72,
                color: AppTheme.textSecondary.withOpacity(0.3)),
            const SizedBox(height: 16),
            Text(
              isPending ? 'No pending tasks' : 'No completed tasks',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppTheme.textSecondary),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: tasks.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) => _TaskCard(task: tasks[i]),
    );
  }
}

// ─── Task Card ────────────────────────────────────────────────────────────────

class _TaskCard extends StatelessWidget {
  final TaskModel task;
  const _TaskCard({required this.task});

  Color get _priorityColor {
    switch (task.priority) {
      case 'High':
        return AppTheme.errorRed;
      case 'Medium':
        return AppTheme.warningAmber;
      default:
        return AppTheme.successGreen;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<TaskProvider>();

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onLongPress: () => _showOptions(context, task, provider),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // ── Checkbox ──
              GestureDetector(
                onTap: () => provider.toggleTask(task),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: task.isCompleted
                        ? AppTheme.successGreen
                        : Colors.transparent,
                    border: Border.all(
                      color: task.isCompleted
                          ? AppTheme.successGreen
                          : _priorityColor,
                      width: 2,
                    ),
                  ),
                  child: task.isCompleted
                      ? const Icon(Icons.check_rounded,
                          size: 15, color: Colors.white)
                      : null,
                ),
              ),
              const SizedBox(width: 12),

              // ── Content ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            task.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              decoration: task.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: task.isCompleted
                                  ? AppTheme.textSecondary
                                  : null,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _priorityColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(task.priority,
                              style: TextStyle(
                                  fontSize: 10,
                                  color: _priorityColor,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    if (task.description != null &&
                        task.description!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(task.description!,
                          style: Theme.of(context).textTheme.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                    ],
                    if (task.deadline != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.schedule_rounded,
                              size: 12,
                              color: task.isOverdue
                                  ? AppTheme.errorRed
                                  : AppTheme.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            du.DateUtils.formatDisplay(task.deadline),
                            style: TextStyle(
                                fontSize: 11,
                                color: task.isOverdue
                                    ? AppTheme.errorRed
                                    : AppTheme.textSecondary,
                                fontWeight: task.isOverdue
                                    ? FontWeight.w600
                                    : FontWeight.w400),
                          ),
                          if (task.isOverdue)
                            const Text('  · Overdue',
                                style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.errorRed,
                                    fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              // ── Delete ──
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded,
                    size: 20, color: AppTheme.textSecondary),
                onPressed: () => provider.deleteTask(task.id!),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showOptions(
      BuildContext context, TaskModel task, TaskProvider provider) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.check_circle_rounded,
                  color: AppTheme.successGreen),
              title: Text(task.isCompleted
                  ? 'Mark as Pending'
                  : 'Mark as Complete'),
              onTap: () {
                Navigator.pop(context);
                provider.toggleTask(task);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_rounded,
                  color: AppTheme.errorRed),
              title: const Text('Delete',
                  style: TextStyle(color: AppTheme.errorRed)),
              onTap: () {
                Navigator.pop(context);
                provider.deleteTask(task.id!);
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Add Task Sheet ───────────────────────────────────────────────────────────

class _AddTaskSheet extends StatefulWidget {
  @override
  State<_AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<_AddTaskSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _priority = 'Medium';
  DateTime? _deadline;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _formKey,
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
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('New Task',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 16),

            TextFormField(
              controller: _titleCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Task title…'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _descCtrl,
              decoration: const InputDecoration(
                  hintText: 'Description (optional)'),
              maxLines: 2,
            ),
            const SizedBox(height: 12),

            // ── Priority ──
            Row(
              children: AppConstants.taskPriorities.map((p) {
                final isSelected = _priority == p;
                final color = p == 'High'
                    ? AppTheme.errorRed
                    : p == 'Medium'
                        ? AppTheme.warningAmber
                        : AppTheme.successGreen;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _priority = p),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? color.withOpacity(0.15)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected ? color : AppTheme.dividerColor,
                        ),
                      ),
                      child: Text(p,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: isSelected ? color : AppTheme.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontSize: 13)),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),

            // ── Deadline ──
            GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _deadline ?? DateTime.now(),
                  firstDate: DateTime.now(),
                  lastDate: DateTime(2100),
                );
                if (picked != null) setState(() => _deadline = picked);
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
                    const Icon(Icons.event_rounded,
                        size: 18, color: AppTheme.textSecondary),
                    const SizedBox(width: 8),
                    Text(
                      _deadline != null
                          ? du.DateUtils.formatDisplay(_deadline)
                          : 'Set deadline (optional)',
                      style: TextStyle(
                          color: _deadline != null
                              ? AppTheme.textPrimary
                              : AppTheme.textSecondary,
                          fontSize: 14),
                    ),
                    if (_deadline != null) ...[
                      const Spacer(),
                      GestureDetector(
                        onTap: () => setState(() => _deadline = null),
                        child: const Icon(Icons.close_rounded,
                            size: 16, color: AppTheme.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _submit,
                child: const Text('Add Task'),
              ),
            ),
          ],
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

    await provider.addTask(TaskModel(
      userId: userId,
      title: _titleCtrl.text.trim(),
      description:
          _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
      priority: _priority,
      deadline: _deadline,
    ));
    if (mounted) Navigator.pop(context);
  }
}
