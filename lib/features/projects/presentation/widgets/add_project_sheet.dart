import 'package:flutter/material.dart';
import 'package:vault_task_app/features/projects/presentation/widgets/project_style.dart';

class AddProjectSheet extends StatefulWidget {
  final void Function({
    required String name,
    required String colorHex,
    required int iconCode,
  })
  onSubmit;

  const AddProjectSheet({super.key, required this.onSubmit});

  @override
  State<AddProjectSheet> createState() => _AddProjectSheetState();
}

class _AddProjectSheetState extends State<AddProjectSheet> {
  final _nameController = TextEditingController();
  String _selectedColor = ProjectStyle.palette.first;
  int _selectedIcon = ProjectStyle.icons.keys.first;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    widget.onSubmit(
      name: name,
      colorHex: _selectedColor,
      iconCode: _selectedIcon,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final activeColor = ProjectStyle.colorFromHex(_selectedColor);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'مشروع جديد',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: 'اسم المشروع (مثلاً: الجامعة، البرمجة، شخصي)',
                prefixIcon: Icon(
                  ProjectStyle.iconFromCode(_selectedIcon),
                  color: activeColor,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'اللون',
              style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: ProjectStyle.palette.map((hex) {
                final color = ProjectStyle.colorFromHex(hex);
                final isSelected = _selectedColor == hex;
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = hex),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: isSelected
                          ? Border.all(color: Colors.white, width: 2.5)
                          : null,
                    ),
                    child: isSelected
                        ? const Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: Colors.white,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            const Text(
              'الأيقونة',
              style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: ProjectStyle.icons.entries.map((entry) {
                final isSelected = _selectedIcon == entry.key;
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _selectedIcon = entry.key),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? activeColor.withValues(alpha: 0.22)
                          : const Color(0xFF0B0F17),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? activeColor
                            : const Color(0xFF232F46),
                      ),
                    ),
                    child: Icon(
                      entry.value,
                      color: isSelected ? activeColor : const Color(0xFF94A3B8),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.check_rounded),
              label: const Text('إنشاء المشروع'),
            ),
          ],
        ),
      ),
    );
  }
}
