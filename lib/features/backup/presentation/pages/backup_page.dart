import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vault_task_app/core/di/service_locator.dart';
import 'package:vault_task_app/core/utils/date_time_formatter.dart';
import 'package:vault_task_app/features/backup/presentation/bloc/backup_cubit.dart';

class BackupPage extends StatelessWidget {
  const BackupPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<BackupCubit>()..init(),
      child: const _BackupView(),
    );
  }
}

class _BackupView extends StatelessWidget {
  const _BackupView();

  Future<String?> _askPassword(
    BuildContext context, {
    required String title,
    required String confirmLabel,
    required bool requireConfirmation,
    String? warningText,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => _BackupPasswordDialog(
        title: title,
        confirmLabel: confirmLabel,
        requireConfirmation: requireConfirmation,
        warningText: warningText,
      ),
    );
  }

  Future<void> _onExportAndShare(BuildContext context) async {
    final cubit = context.read<BackupCubit>();
    final password = await _askPassword(
      context,
      title: 'تعيين كلمة مرور للنسخة',
      confirmLabel: 'تصدير ومشاركة',
      requireConfirmation: true,
    );
    if (password == null) return;
    await cubit.exportAndShare(password);
  }

  Future<void> _onRestoreLocal(BuildContext context) async {
    final cubit = context.read<BackupCubit>();
    final files = await FilePicker.pickFiles();
    if (files.isEmpty || !context.mounted) return;

    final path = files.first.path;
    if (path == null) return;

    final password = await _askPassword(
      context,
      title: 'استعادة من ملف النسخة',
      confirmLabel: 'استعادة الآن',
      requireConfirmation: false,
      warningText: 'سيتم استبدال البيانات الحالية على هذا الجهاز بمحتوى النسخة المختارة.',
    );
    if (password == null) return;
    await cubit.restoreFromLocalFile(filePath: path, password: password);
  }

  Future<void> _onDriveUpload(BuildContext context) async {
    final cubit = context.read<BackupCubit>();
    final password = await _askPassword(
      context,
      title: 'حفظ نسخة على Google Drive',
      confirmLabel: 'حفظ الآن',
      requireConfirmation: true,
    );
    if (password == null) return;
    await cubit.backupToGoogleDrive(password);
  }

  Future<void> _onDriveRestore(BuildContext context) async {
    final cubit = context.read<BackupCubit>();
    final password = await _askPassword(
      context,
      title: 'استعادة من Google Drive',
      confirmLabel: 'استعادة الآن',
      requireConfirmation: false,
      warningText: 'سيتم استبدال البيانات الحالية على هذا الجهاز بالنسخة المحفوظة على Google Drive.',
    );
    if (password == null) return;
    await cubit.restoreFromGoogleDrive(password);
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final mutedColor = colorScheme.onSurfaceVariant;

    return Scaffold(
      appBar: AppBar(title: const Text('النسخ الاحتياطي والاستعادة')),
      body: BlocConsumer<BackupCubit, BackupState>(
        listenWhen: (prev, curr) =>
            (curr.successMessage != null &&
                curr.successMessage != prev.successMessage) ||
            (curr.errorMessage != null &&
                curr.errorMessage != prev.errorMessage),
        listener: (context, state) {
          final msg = state.errorMessage ?? state.successMessage;
          if (msg != null) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(msg)));
            context.read<BackupCubit>().clearMessages();
          }
        },
        builder: (context, state) {
          return Stack(
            children: [
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // 1. النسخ المحلي والمشاركة المباشرة
                  Padding(
                    padding: const EdgeInsets.only(right: 4, bottom: 8),
                    child: Text(
                      'النسخ المحلي والمشاركة',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: mutedColor,
                      ),
                    ),
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.inventory_2_outlined,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'ملف نسخة شاملة (.vault)',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      state.lastLocalBackupAt == null
                                          ? 'لم يتم التصدير بعد'
                                          : 'آخر تصدير: ${DateTimeFormatter.formatDueDate(state.lastLocalBackupAt!)}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: mutedColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: state.isBusy
                                ? null
                                : () => _onExportAndShare(context),
                            icon: const Icon(Icons.ios_share_rounded),
                            label: const Text('تصدير ومشاركة النسخة'),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: state.isBusy
                                ? null
                                : () => _onRestoreLocal(context),
                            icon: const Icon(Icons.restore_rounded),
                            label: const Text('استعادة من ملف (.vault)'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 2. النسخ السحابي عبر Google Drive
                  Padding(
                    padding: const EdgeInsets.only(right: 4, bottom: 8),
                    child: Text(
                      'النسخ السحابي عبر Google Drive',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: mutedColor,
                      ),
                    ),
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.cloud_done_outlined,
                                color: state.driveEmail != null
                                    ? colorScheme.secondary
                                    : mutedColor,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      state.driveEmail ??
                                          'غير مرتبط بحساب Google',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      state.lastDriveBackupAt == null
                                          ? 'تُحفظ النسخة في مساحة التطبيق الخاصة على Drive'
                                          : 'آخر نسخة: ${DateTimeFormatter.formatDueDate(state.lastDriveBackupAt!)}'
                                                '${state.driveBackupSizeBytes != null && state.driveBackupSizeBytes! > 0 ? " • ${_formatSize(state.driveBackupSizeBytes!)}" : ""}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: mutedColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (state.driveEmail != null)
                                TextButton(
                                  onPressed: state.isBusy
                                      ? null
                                      : () => context
                                            .read<BackupCubit>()
                                            .disconnectGoogleDrive(),
                                  child: const Text('فصل'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (state.driveEmail == null)
                            FilledButton.tonalIcon(
                              onPressed: state.isBusy
                                  ? null
                                  : () => context
                                        .read<BackupCubit>()
                                        .connectGoogleDrive(),
                              icon: const Icon(Icons.login_rounded),
                              label: const Text('ربط حساب Google Drive'),
                            )
                          else ...[
                            FilledButton.icon(
                              onPressed: state.isBusy
                                  ? null
                                  : () => _onDriveUpload(context),
                              icon: const Icon(Icons.cloud_upload_outlined),
                              label: const Text('حفظ نسخة الآن على Drive'),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: state.isBusy
                                  ? null
                                  : () => _onDriveRestore(context),
                              icon: const Icon(Icons.cloud_download_outlined),
                              label: const Text('استعادة من Google Drive'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 3. توضيح مختصر وهادئ
                  Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.verified_user_outlined,
                        color: colorScheme.secondary,
                      ),
                      title: const Text('ماذا تشمل النسخة الاحتياطية؟'),
                      subtitle: Text(
                        'تشمل جميع المهام والمشاريع والمقالات والمرفقات وسجل الإنجاز الدائم، وتُحمى بكلمة المرور التي تختارها لاستعادتها على أي جهاز بسهولة.',
                        style: TextStyle(fontSize: 12, color: mutedColor),
                      ),
                    ),
                  ),
                ],
              ),
              if (state.isBusy)
                Container(
                  color: Colors.black54,
                  child: Center(
                    child: Card(
                      margin: const EdgeInsets.all(24),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 20,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(),
                            const SizedBox(height: 14),
                            Text(
                              state.busyLabel ?? 'جاري المعالجة...',
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _BackupPasswordDialog extends StatefulWidget {
  final String title;
  final String confirmLabel;
  final bool requireConfirmation;
  final String? warningText;

  const _BackupPasswordDialog({
    required this.title,
    required this.confirmLabel,
    required this.requireConfirmation,
    this.warningText,
  });

  @override
  State<_BackupPasswordDialog> createState() => _BackupPasswordDialogState();
}

class _BackupPasswordDialogState extends State<_BackupPasswordDialog> {
  final _passController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _passController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    final pass = _passController.text;
    if (pass.length < 4) {
      setState(() => _error = 'أدخل كلمة مرور من 4 أحرف على الأقل');
      return;
    }
    if (widget.requireConfirmation && pass != _confirmController.text) {
      setState(() => _error = 'كلمتا المرور غير متطابقتين');
      return;
    }
    Navigator.of(context).pop(pass);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.warningText != null) ...[
              Text(
                widget.warningText!,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _passController,
              obscureText: _obscure,
              autofocus: true,
              textInputAction: widget.requireConfirmation
                  ? TextInputAction.next
                  : TextInputAction.done,
              onSubmitted: (_) {
                if (!widget.requireConfirmation) _submit();
              },
              decoration: InputDecoration(
                labelText: 'كلمة مرور النسخة',
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
            if (widget.requireConfirmation) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _confirmController,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: 'تأكيد كلمة المرور',
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}
