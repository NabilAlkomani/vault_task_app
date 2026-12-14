import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vault_task_app/core/security/app_lock_service.dart';

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

class _MockLocalAuth extends Mock implements LocalAuthentication {}

void main() {
  late _MockSecureStorage secureStorage;
  late _MockLocalAuth localAuth;
  late Map<String, String> memoryStore;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    secureStorage = _MockSecureStorage();
    localAuth = _MockLocalAuth();
    memoryStore = <String, String>{};

    when(() => secureStorage.read(key: any(named: 'key'))).thenAnswer(
      (inv) async => memoryStore[inv.namedArguments[#key] as String],
    );
    when(
      () => secureStorage.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((inv) async {
      final key = inv.namedArguments[#key] as String;
      final value = inv.namedArguments[#value] as String?;
      if (value == null) {
        memoryStore.remove(key);
      } else {
        memoryStore[key] = value;
      }
    });
    when(() => secureStorage.delete(key: any(named: 'key'))).thenAnswer(
      (inv) async => memoryStore.remove(inv.namedArguments[#key] as String),
    );
  });

  group('AppLockService', () {
    test('يبدأ معطّلاً وغير مقفل عندما لا يوجد رمز مرور محفوظ', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = AppLockService(secureStorage, prefs, localAuth);

      await service.init();

      expect(service.isEnabled, isFalse);
      expect(service.isLocked, isFalse);
      expect(service.isBiometricEnabled, isFalse);
    });

    test('يرفض رموز PIN الأقصر من 4 أرقام أو الأطول من 6 أرقام', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = AppLockService(secureStorage, prefs, localAuth);

      await expectLater(service.setPin('123'), throwsArgumentError);
      await expectLater(service.setPin('1234567'), throwsArgumentError);
    });

    test(
      'يحفظ رمز PIN بصيغة مشفّرة ويقفل التطبيق عند الإقلاع التالي',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final service = AppLockService(secureStorage, prefs, localAuth);

        await service.setPin('2468');
        expect(service.isEnabled, isTrue);
        expect(service.isLocked, isFalse);
        expect(memoryStore.values.first, isNot(contains('2468')));

        // محاكاة إعادة تشغيل التطبيق
        final nextLaunch = AppLockService(secureStorage, prefs, localAuth);
        await nextLaunch.init();
        expect(nextLaunch.isEnabled, isTrue);
        expect(nextLaunch.isLocked, isTrue);

        // الرمز الخاطئ يبقي التطبيق مقفلاً
        expect(await nextLaunch.verifyPin('9999'), isFalse);
        expect(nextLaunch.isLocked, isTrue);

        // الرمز الصحيح يفتح التطبيق
        expect(await nextLaunch.verifyPin('2468'), isTrue);
        expect(nextLaunch.isLocked, isFalse);
      },
    );

    test('إيقاف القفل يحذف الرمز المحفوظ ويعيد ضبط الحالة', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = AppLockService(secureStorage, prefs, localAuth);

      await service.setPin('1357');
      await service.setBiometricEnabled(true);
      await service.disableLock();

      expect(service.isEnabled, isFalse);
      expect(service.isBiometricEnabled, isFalse);
      expect(service.isLocked, isFalse);
      expect(memoryStore, isEmpty);
    });

    test('القفل التلقائي يلتزم بالمهلة المحددة عند الخروج والعودة', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = AppLockService(secureStorage, prefs, localAuth);

      await service.setPin('1234');

      // مهلة طويلة (5 دقائق): العودة الفورية لا تقفل التطبيق
      await service.setAutoLockSeconds(300);
      service.handleAppPaused();
      service.handleAppResumed();
      expect(service.isLocked, isFalse);

      // مهلة فورية (0 ثانية): العودة تقفل التطبيق مباشرة
      await service.setAutoLockSeconds(0);
      service.handleAppPaused();
      service.handleAppResumed();
      expect(service.isLocked, isTrue);
    });

    test(
      'الفتح بالبصمة يفك القفل عند النجاح ويبقيه مقفلاً عند الفشل',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final service = AppLockService(secureStorage, prefs, localAuth);

        await service.setPin('1234');
        service.lockNow();
        expect(service.isLocked, isTrue);

        when(
          () => localAuth.authenticate(
            localizedReason: any(named: 'localizedReason'),
            biometricOnly: any(named: 'biometricOnly'),
            persistAcrossBackgrounding: any(
              named: 'persistAcrossBackgrounding',
            ),
          ),
        ).thenAnswer((_) async => false);

        expect(await service.authenticateWithBiometrics(), isFalse);
        expect(service.isLocked, isTrue);

        when(
          () => localAuth.authenticate(
            localizedReason: any(named: 'localizedReason'),
            biometricOnly: any(named: 'biometricOnly'),
            persistAcrossBackgrounding: any(
              named: 'persistAcrossBackgrounding',
            ),
          ),
        ).thenAnswer((_) async => true);

        expect(await service.authenticateWithBiometrics(), isTrue);
        expect(service.isLocked, isFalse);
      },
    );
  });
}
