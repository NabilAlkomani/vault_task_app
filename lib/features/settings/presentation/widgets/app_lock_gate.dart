import 'package:flutter/material.dart';
import 'package:vault_task_app/core/security/app_lock_service.dart';

class AppLockGate extends StatefulWidget {
  final AppLockService lockService;
  final Widget child;

  const AppLockGate({
    super.key,
    required this.lockService,
    required this.child,
  });

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.lockService.addListener(_onLockServiceChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.lockService.removeListener(_onLockServiceChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      widget.lockService.handleAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      widget.lockService.handleAppResumed();
    }
  }

  void _onLockServiceChanged() {
    if (widget.lockService.isLocked) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isLocked = widget.lockService.isLocked;

    return Stack(
      children: [
        ExcludeSemantics(
          excluding: isLocked,
          child: IgnorePointer(ignoring: isLocked, child: widget.child),
        ),
        if (isLocked)
          Positioned.fill(
            child: HeroControllerScope.none(
              child: Navigator(
                onGenerateRoute: (_) => PageRouteBuilder<void>(
                  transitionDuration: Duration.zero,
                  reverseTransitionDuration: Duration.zero,
                  pageBuilder: (context, animation, secondaryAnimation) =>
                      PopScope(
                        canPop: false,
                        child: _LockScreenView(lockService: widget.lockService),
                      ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _LockScreenView extends StatefulWidget {
  final AppLockService lockService;

  const _LockScreenView({required this.lockService});

  @override
  State<_LockScreenView> createState() => _LockScreenViewState();
}

class _LockScreenViewState extends State<_LockScreenView> {
  String _pin = '';
  String? _error;
  bool _isVerifying = false;

  @override
  void initState() {
    super.initState();
    if (widget.lockService.isBiometricEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _triggerBiometric();
      });
    }
  }

  Future<void> _triggerBiometric() async {
    if (!mounted || !widget.lockService.isLocked) return;
    await widget.lockService.authenticateWithBiometrics();
  }

  void _appendDigit(String digit) {
    if (_isVerifying || _pin.length >= 6) return;
    setState(() {
      _pin += digit;
      _error = null;
    });
  }

  void _removeDigit() {
    if (_isVerifying || _pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  Future<void> _submitPin() async {
    if (_isVerifying || _pin.length < 4) return;
    setState(() {
      _isVerifying = true;
      _error = null;
    });

    final ok = await widget.lockService.verifyPin(_pin);
    if (!mounted) return;

    setState(() {
      _isVerifying = false;
      if (!ok) {
        _pin = '';
        _error = 'رمز المرور غير صحيح، حاول مرة أخرى';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final biometricEnabled = widget.lockService.isBiometricEnabled;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.lock_outline_rounded,
                      size: 34,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'VaultTask مقفل',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'أدخل رمز المرور للمتابعة',
                    style: TextStyle(
                      fontSize: 13,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(6, (index) {
                      final filled = index < _pin.length;
                      final optionalSlot = index >= 4 && !filled;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        margin: const EdgeInsets.symmetric(horizontal: 7),
                        width: filled ? 15 : 13,
                        height: filled ? 15 : 13,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: filled
                              ? colorScheme.primary
                              : Colors.transparent,
                          border: Border.all(
                            width: 1.8,
                            color: filled
                                ? colorScheme.primary
                                : colorScheme.outline.withValues(
                                    alpha: optionalSlot ? 0.35 : 0.75,
                                  ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 22,
                    child: _isVerifying
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : _error != null
                        ? Text(
                            _error!,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.error,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 18),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Column(
                      children: [
                        _buildKeypadRow(['1', '2', '3']),
                        const SizedBox(height: 12),
                        _buildKeypadRow(['4', '5', '6']),
                        const SizedBox(height: 12),
                        _buildKeypadRow(['7', '8', '9']),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _ActionKey(
                              icon: biometricEnabled
                                  ? Icons.fingerprint_rounded
                                  : null,
                              tooltip: 'فتح بالبصمة',
                              onTap: biometricEnabled
                                  ? _triggerBiometric
                                  : null,
                            ),
                            _DigitKey(
                              digit: '0',
                              onTap: () => _appendDigit('0'),
                            ),
                            _ActionKey(
                              icon: Icons.backspace_outlined,
                              tooltip: 'مسح',
                              onTap: _pin.isNotEmpty ? _removeDigit : null,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: (!_isVerifying && _pin.length >= 4)
                          ? _submitPin
                          : null,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'فتح التطبيق',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadRow(List<String> digits) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: digits
          .map((d) => _DigitKey(digit: d, onTap: () => _appendDigit(d)))
          .toList(),
    );
  }
}

class _DigitKey extends StatelessWidget {
  final String digit;
  final VoidCallback onTap;

  const _DigitKey({required this.digit, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 70,
      height: 70,
      child: Material(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Text(
              digit,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionKey extends StatelessWidget {
  final IconData? icon;
  final String tooltip;
  final VoidCallback? onTap;

  const _ActionKey({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (icon == null) return const SizedBox(width: 70, height: 70);
    return SizedBox(
      width: 70,
      height: 70,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, size: 28),
      ),
    );
  }
}
