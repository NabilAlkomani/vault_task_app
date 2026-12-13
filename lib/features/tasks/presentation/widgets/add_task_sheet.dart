import 'package:flutter/material.dart';
import 'package:vault_task_app/core/utils/date_time_formatter.dart';
import 'package:vault_task_app/features/projects/domain/entities/project_entity.dart';
import 'package:vault_task_app/features/projects/presentation/widgets/project_style.dart';
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';

class AddTaskSheet extends StatefulWidget {
  final List<ProjectEntity> projects;
  final String? initialProjectId;
  final TaskEntity? initialTask;
  final void Function({
    required String title,
    String? description,
    required TaskPriority priority,
    DateTime? dueDate,
    String? projectId,
    int? estimatedMinutes,
  })
  onSubmit;

  const AddTaskSheet({
    super.key,
    this.projects = const [],
    this.initialProjectId,
    this.initialTask,
    required this.onSubmit,
  });

  @override
  State<AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<AddTaskSheet> {
  static const _durationPresets = [15, 30, 45, 60, 120];

  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late TaskPriority _priority;
  DateTime? _dueDate;
  TimeOfDay? _dueTime;
  String? _selectedProjectId;
  int? _estimatedMinutes;

  bool get _isEditing => widget.initialTask != null;

  @override
  void initState() {
    super.initState();
    final task = widget.initialTask;
    _titleController = TextEditingController(text: task?.title ?? '');
    _descController = TextEditingController(text: task?.description ?? '');
    _priority = task?.priority ?? TaskPriority.medium;
    _selectedProjectId = task != null
        ? task.projectId
        : widget.initialProjectId;
    _estimatedMinutes = task?.estimatedMinutes;

    if (task?.dueDate != null) {
      final d = task!.dueDate!;
      _dueDate = DateTime(d.year, d.month, d.day);
      if (DateTimeFormatter.hasSpecificTime(d)) {
        _dueTime = TimeOfDay(hour: d.hour, minute: d.minute);
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365 * 5)),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _dueTime ?? TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _dueTime = picked;
        _dueDate ??= DateTime.now();
      });
    }
  }

  Future<void> _pickCustomDuration() async {
    final minutes = await showDialog<int>(
      context: context,
      builder: (_) => _CustomDurationDialog(initialMinutes: _estimatedMinutes),
    );

    if (minutes != null && mounted) {
      setState(() => _estimatedMinutes = minutes);
    }
  }

  DateTime? _buildCombinedDueDate() {
    if (_dueDate == null && _dueTime == null) return null;
    final base = _dueDate ?? DateTime.now();
    if (_dueTime == null) {
      return DateTime(base.year, base.month, base.day);
    }
    final markerSecond = (_dueTime!.hour == 0 && _dueTime!.minute == 0) ? 1 : 0;
    return DateTime(
      base.year,
      base.month,
      base.day,
      _dueTime!.hour,
      _dueTime!.minute,
      markerSecond,
    );
  }

  void _submit() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    widget.onSubmit(
      title: title,
      description: _descController.text.trim(),
      priority: _priority,
      dueDate: _buildCombinedDueDate(),
      projectId: _selectedProjectId,
      estimatedMinutes: _estimatedMinutes,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEditing ? 'تعديل المهمة' : 'مهمة جديدة',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              autofocus: !_isEditing,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'ما الذي تريد إنجازه؟',
                prefixIcon: Icon(Icons.task_alt_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descController,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'وصف مختصر (اختياري)',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
            if (widget.projects.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'المشروع',
                style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        label: const Text('صندوق الوارد'),
                        selected: _selectedProjectId == null,
                        onSelected: (_) =>
                            setState(() => _selectedProjectId = null),
                      ),
                    ),
                    ...widget.projects.map((project) {
                      final color = ProjectStyle.colorFromHex(project.colorHex);
                      return Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: ChoiceChip(
                          avatar: Icon(
                            ProjectStyle.iconFromCode(project.iconCode),
                            size: 16,
                            color: color,
                          ),
                          label: Text(project.name),
                          selected: _selectedProjectId == project.id,
                          onSelected: (_) =>
                              setState(() => _selectedProjectId = project.id),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Text(
              'موعد الإنجاز (التاريخ والساعة ص/م)',
              style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_month_rounded, size: 18),
                  label: Text(
                    _dueDate == null
                        ? 'اختر التاريخ'
                        : '${_dueDate!.year}/${_dueDate!.month}/${_dueDate!.day}',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _pickTime,
                  icon: const Icon(Icons.schedule_rounded, size: 18),
                  label: Text(
                    _dueTime == null
                        ? 'الساعة (ص/م)'
                        : DateTimeFormatter.formatTimeOfDay(
                            _dueTime!.hour,
                            _dueTime!.minute,
                          ),
                  ),
                ),
                if (_dueDate != null || _dueTime != null)
                  IconButton(
                    tooltip: 'مسح الموعد',
                    onPressed: () => setState(() {
                      _dueDate = null;
                      _dueTime = null;
                    }),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'الوقت المحدد لإنجاز المهمة',
              style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: const Text('غير محدد'),
                      selected: _estimatedMinutes == null,
                      onSelected: (_) =>
                          setState(() => _estimatedMinutes = null),
                    ),
                  ),
                  ..._durationPresets.map((mins) {
                    return Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        label: Text(DateTimeFormatter.formatDuration(mins)),
                        selected: _estimatedMinutes == mins,
                        onSelected: (_) =>
                            setState(() => _estimatedMinutes = mins),
                      ),
                    );
                  }),
                  ActionChip(
                    avatar: const Icon(Icons.edit_rounded, size: 16),
                    label: Text(
                      _estimatedMinutes != null &&
                              !_durationPresets.contains(_estimatedMinutes)
                          ? DateTimeFormatter.formatDuration(_estimatedMinutes!)
                          : 'مخصص',
                    ),
                    onPressed: _pickCustomDuration,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'الأولوية',
              style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: TaskPriority.values.map((p) {
                return ChoiceChip(
                  label: Text(p.label),
                  selected: _priority == p,
                  onSelected: (_) => setState(() => _priority = p),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.check_rounded),
              label: Text(_isEditing ? 'حفظ التعديلات' : 'حفظ المهمة'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomDurationDialog extends StatefulWidget {
  final int? initialMinutes;

  const _CustomDurationDialog({this.initialMinutes});

  @override
  State<_CustomDurationDialog> createState() => _CustomDurationDialogState();
}

class _CustomDurationDialogState extends State<_CustomDurationDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialMinutes?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    final value = int.tryParse(_controller.text.trim());
    if (value != null && value > 0) {
      Navigator.of(context).pop(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('مدة مخصصة (بالدقائق)'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _confirm(),
        decoration: const InputDecoration(
          hintText: 'مثلاً: 20 أو 90',
          suffixText: 'دقيقة',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(onPressed: _confirm, child: const Text('تعيين')),
      ],
    );
  }
}
