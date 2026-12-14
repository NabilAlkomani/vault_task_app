import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vault_task_app/core/security/app_lock_service.dart';
import 'package:vault_task_app/features/settings/presentation/widgets/app_lock_gate.dart';

class _MockAppLockService extends Mock implements AppLockService {}

void main() {
  late _MockAppLockService lockService;

  setUp(() {
    lockService = _MockAppLockService();
    when(() => lockService.isBiometricEnabled).thenReturn(false);
    when(() => lockService.isEnabled).thenReturn(true);
  });

  Widget buildTestApp() {
    return MaterialApp(
      builder: (context, child) => AppLockGate(
        lockService: lockService,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const Scaffold(body: Center(child: Text('الشاشة الرئيسية'))),
    );
  }

  group('AppLockGate Widget', () {
    testWidgets('يعرض محتوى التطبيق مباشرة عندما يكون غير مقفل', (
      tester,
    ) async {
      when(() => lockService.isLocked).thenReturn(false);

      await tester.pumpWidget(buildTestApp());

      expect(find.text('الشاشة الرئيسية'), findsOneWidget);
      expect(find.text('VaultTask مقفل'), findsNothing);
    });

    testWidgets(
      'يعرض شاشة القفل ويفعّل زر الفتح بعد 4 أرقام ويعرض الخطأ للرمز الخاطئ',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        when(() => lockService.isLocked).thenReturn(true);
        when(() => lockService.verifyPin('1234'))
            .thenAnswer((_) async => false);

        await tester.pumpWidget(buildTestApp());

        expect(find.text('VaultTask مقفل'), findsOneWidget);

        // زر الفتح معطّل قبل إدخال 4 أرقام
        var unlockButton = tester.widget<FilledButton>(
          find.byType(FilledButton),
        );
        expect(unlockButton.onPressed, isNull);

        for (final digit in ['1', '2', '3', '4']) {
          await tester.tap(find.text(digit));
          await tester.pump();
        }

        unlockButton = tester.widget<FilledButton>(find.byType(FilledButton));
        expect(unlockButton.onPressed, isNotNull);

        final unlockFinder = find.text('فتح التطبيق');
        await tester.ensureVisible(unlockFinder);
        await tester.pumpAndSettle();

        await tester.tap(unlockFinder);
        await tester.pumpAndSettle();

        verify(() => lockService.verifyPin('1234')).called(1);
        expect(find.text('رمز المرور غير صحيح، حاول مرة أخرى'), findsOneWidget);
      },
    );
  });
}
