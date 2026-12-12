import 'package:flutter/material.dart';
import 'package:vault_task_app/features/projects/domain/entities/project_entity.dart';
import 'package:vault_task_app/features/projects/presentation/widgets/project_style.dart';
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';

class AddTaskSheet extends StatefulWidget {
  final List<ProjectEntity> projects;
  final String? initialProjectId;
  final void Function({
    required String title,
    String? description,
    required TaskPriority priority,
    DateTime? dueDate,
    String? projectId,
  })
  onSubmit;

  const AddTaskSheet({
    super.key,
    this.projects = const [],
    this.initialProjectId,
    required this.onSubmit,
  });

  @override
  State<AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<AddTaskSheet> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  TaskPriority _priority = TaskPriority.medium;
  DateTime? _dueDate;
  late String? _selectedProjectId = widget.initialProjectId;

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

  void _submit() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    widget.onSubmit(
      title: title,
      description: _descController.text.trim(),
      priority: _priority,
      dueDate: _dueDate,
      projectId: _selectedProjectId,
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
            const Text(
              'مهمة جديدة',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              autofocus: true,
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
            const SizedBox(height: 16),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_month_rounded, size: 18),
                  label: Text(
                    _dueDate == null
                        ? 'تاريخ الاستحقاق'
                        : '${_dueDate!.year}/${_dueDate!.month}/${_dueDate!.day}',
                  ),
                ),
                if (_dueDate != null)
                  IconButton(
                    onPressed: () => setState(() => _dueDate = null),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('حفظ'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
