import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vault_task_app/core/di/service_locator.dart';
import 'package:vault_task_app/core/security/app_lock_service.dart';

class AppLockSettingsPage extends StatefulWidget {
  const AppLockSettingsPage({super.key});

  @override
  State<AppLockSettingsPage> createState() => _AppLockSettingsPageState();
}

class _AppLockSettingsPageState extends State<AppLockSettingsPage> {
  static const List<(int, String)> _timeoutOptions = [
    (0, 'فوراً عند الخروج من التطبيق'),
    (30, 'بعد 30 ثانية'),
    (60, 'بعد دقيقة واحدة'),
    (300, 'بعد 5 دقائق'),
    (900, 'بعد 15 دقيقة'),
  ];

  late final AppLockService _lockService;
  bool _biometricAvailable = false;

  @override
  void initState() {
    super.initState();
    _lockService = sl<AppLockService>();
    _loadBiometricStatus();
  }

  Future<void> _loadBiometricStatus() async {
    final available = await _lockService.isBiometricAvailable();
    if (mounted) {
      setState(() => _biometricAvailable = available);
    }
  }

  String _timeoutLabel(int seconds) {
    for (final (value, label) in _timeoutOptions) {
      if (value == seconds) return label;
    }
    return 'بعد $seconds ثانية';
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleAppLock(bool enable) async {
    if (enable) {
      final newPin = await showDialog<String>(
        context: context,
        builder: (_) => const _PinDialog(
          title: 'تعيين رمز مرور التطبيق',
          confirmLabel: 'تفعيل القفل',
          requireConfirmation: true,
        ),
      );
      if (newPin == null) return;

      await _lockService.setPin(newPin);
      _showSnack('تم تفعيل قفل التطبيق بنجاح');
    } else {
      final currentPin = await showDialog<String>(
        context: context,
        builder: (_) => const _PinDialog(
          title: 'تأكيد إيقاف القفل',
          confirmLabel: 'إيقاف القفل',
          requireConfirmation: false,
          hint: 'أدخل رمز المرور الحالي لإيقاف قفل التطبيق',
        ),
      );
      if (currentPin == null) return;

      final valid = await _lockService.verifyPin(
        currentPin,
        unlockOnSuccess: false,
      );
      if (!valid) {
        _showSnack('رمز المرور الحالي غير صحيح');
        return;
      }

      await _lockService.disableLock();
      _showSnack('تم إيقاف قفل التطبيق');
    }
  }

  Future<void> _changePin() async {
    final currentPin = await showDialog<String>(
      context: context,
      builder: (_) => const _PinDialog(
        title: 'التحقق من الرمز الحالي',
        confirmLabel: 'التالي',
        requireConfirmation: false,
      ),
    );
    if (currentPin == null) return;

    final valid = await _lockService.verifyPin(
      currentPin,
      unlockOnSuccess: false,
    );
    if (!valid) {
      _showSnack('رمز المرور الحالي غير صحيح');
      return;
    }
    if (!mounted) return;

    final newPin = await showDialog<String>(
      context: context,
      builder: (_) => const _PinDialog(
        title: 'تعيين رمز مرور جديد',
        confirmLabel: 'حفظ الرمز',
        requireConfirmation: true,
      ),
    );
    if (newPin == null) return;

    await _lockService.setPin(newPin);
    _showSnack('تم تحديث رمز المرور بنجاح');
  }

  Future<void> _toggleBiometric(bool enable) async {
    if (!enable) {
      await _lockService.setBiometricEnabled(false);
      return;
    }

    final verified = await _lockService.authenticateWithBiometrics(
      reason: 'تأكيد البصمة لتفعيل الفتح السريع في VaultTask',
      unlockOnSuccess: false,
    );
    if (!verified) {
      _showSnack('لم يتم التحقق من البصمة');
      return;
    }

    await _lockService.setBiometricEnabled(true);
    _showSnack('تم تفعيل الفتح بالبصمة');
  }

  Future<void> _pickTimeout() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final current = _lockService.autoLockSeconds;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'مهلة القفل التلقائي',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              ..._timeoutOptions.map((option) {
                final (seconds, label) = option;
                final selected = seconds == current;
                return ListTile(
                  leading: Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: selected
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  title: Text(label),
                  onTap: () {
                    _lockService.setAutoLockSeconds(seconds);
                    Navigator.of(sheetContext).pop();
                  },
                );
              }),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final mutedColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      appBar: AppBar(title: const Text('قفل التطبيق')),
      body: ListenableBuilder(
        listenable: _lockService,
        builder: (context, _) {
          final enabled = _lockService.isEnabled;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.lock_outline_rounded),
                      title: const Text('تفعيل قفل التطبيق'),
                      subtitle: Text(
                        'طلب رمز المرور أو البصمة عند فتح VaultTask',
                        style: TextStyle(fontSize: 12, color: mutedColor),
                      ),
                      value: enabled,
                      onChanged: _toggleAppLock,
                    ),
                    if (enabled) ...[
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.pin_outlined),
                        title: const Text('تغيير رمز المرور (PIN)'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: _changePin,
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        secondary: const Icon(Icons.fingerprint_rounded),
                        title: const Text('الفتح بالبصمة'),
                        subtitle: Text(
                          _biometricAvailable
                              ? 'استخدم بصمة جهازك لفتح التطبيق بسرعة'
                              : 'البصمة غير مفعّلة أو غير مدعومة على هذا الجهاز',
                          style: TextStyle(fontSize: 12, color: mutedColor),
                        ),
                        value: _lockService.isBiometricEnabled,
                        onChanged: _biometricAvailable
                            ? _toggleBiometric
                            : null,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.timer_outlined),
                        title: const Text('مهلة القفل التلقائي'),
                        subtitle: Text(
                          _timeoutLabel(_lockService.autoLockSeconds),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: _pickTimeout,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.lock_clock_outlined),
                        title: const Text('قفل التطبيق الآن'),
                        subtitle: Text(
                          'اختبار شاشة القفل فوراً',
                          style: TextStyle(fontSize: 12, color: mutedColor),
                        ),
                        onTap: _lockService.lockNow,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.info_outline_rounded,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                  title: const Text('ملاحظة أمان'),
                  subtitle: Text(
                    'يُحفظ رمز المرور بصيغة مشفّرة داخل وحدة الأمان في جهازك ولا يُخزّن كنص صريح. تأكد من حفظ الرمز جيداً لأن استرجاعه غير ممكن دون إعادة تثبيت التطبيق.',
                    style: TextStyle(fontSize: 12, color: mutedColor),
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

class _PinDialog extends StatefulWidget {
  final String title;
  final String confirmLabel;
  final bool requireConfirmation;
  final String? hint;

  const _PinDialog({
    required this.title,
    required this.confirmLabel,
    required this.requireConfirmation,
    this.hint,
  });

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    final pin = _pinController.text.trim();
    if (pin.length < 4 || pin.length > 6) {
      setState(() => _error = 'أدخل رمزاً من 4 إلى 6 أرقام');
      return;
    }
    if (widget.requireConfirmation && pin != _confirmController.text.trim()) {
      setState(() => _error = 'الرمزان غير متطابقين');
      return;
    }
    Navigator.of(context).pop(pin);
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
            if (widget.hint != null) ...[
              Text(
                widget.hint!,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _pinController,
              autofocus: true,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textInputAction: widget.requireConfirmation
                  ? TextInputAction.next
                  : TextInputAction.done,
              onSubmitted: (_) {
                if (!widget.requireConfirmation) _submit();
              },
              decoration: const InputDecoration(
                labelText: 'رمز المرور (4 إلى 6 أرقام)',
                counterText: '',
              ),
            ),
            if (widget.requireConfirmation) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _confirmController,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: 'تأكيد رمز المرور',
                  counterText: '',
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
