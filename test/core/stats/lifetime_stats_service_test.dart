import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vault_task_app/core/stats/lifetime_stats_service.dart';

void main() {
  group('LifetimeStatsService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('يبدأ من الصفر عند عدم وجود بيانات محفوظة مسبقاً', () async {
      final prefs = await SharedPreferences.getInstance();
      final stats = LifetimeStatsService(prefs);

      expect(stats.completedTasks, 0);
      expect(stats.focusMinutes, 0);
    });

    test(
      'يحافظ على الإنجاز الدائم عند التهيئة ولا ينخفض تحت القيمة الأكبر',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final stats = LifetimeStatsService(prefs);

        await stats.initializeIfNeeded(
          currentCompletedTasks: 12,
          currentFocusMinutes: 180,
        );
        expect(stats.completedTasks, 12);
        expect(stats.focusMinutes, 180);

        // لو حُذفت مهام لاحقاً من القاعدة، يجب ألا ينقص الرقم الدائم
        await stats.initializeIfNeeded(
          currentCompletedTasks: 3,
          currentFocusMinutes: 45,
        );
        expect(stats.completedTasks, 12);
        expect(stats.focusMinutes, 180);
      },
    );

    test('الزيادة والنقصان تعملان بدقة ولا ينزل العدّاد تحت الصفر', () async {
      final prefs = await SharedPreferences.getInstance();
      final stats = LifetimeStatsService(prefs);

      await stats.decrementCompletedTasks();
      expect(stats.completedTasks, 0);

      await stats.incrementCompletedTasks();
      await stats.incrementCompletedTasks();
      expect(stats.completedTasks, 2);

      await stats.decrementCompletedTasks();
      expect(stats.completedTasks, 1);

      // التحقق من الحفظ الفعلي في SharedPreferences
      final reloaded = LifetimeStatsService(prefs);
      expect(reloaded.completedTasks, 1);
    });

    test('تجاهل دقائق التركيز غير الموجبة وتراكم الدقائق الصحيحة', () async {
      final prefs = await SharedPreferences.getInstance();
      final stats = LifetimeStatsService(prefs);

      await stats.addFocusMinutes(0);
      await stats.addFocusMinutes(-10);
      expect(stats.focusMinutes, 0);

      await stats.addFocusMinutes(25);
      await stats.addFocusMinutes(15);
      expect(stats.focusMinutes, 40);
    });

    test(
      'استعادة الإحصائيات من نسخة احتياطية تستبدل القيم وتمنع الأرقام السالبة',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final stats = LifetimeStatsService(prefs);

        await stats.restoreStats(completedTasks: 40, focusMinutes: 600);
        expect(stats.completedTasks, 40);
        expect(stats.focusMinutes, 600);

        await stats.restoreStats(completedTasks: -5, focusMinutes: -20);
        expect(stats.completedTasks, 0);
        expect(stats.focusMinutes, 0);
      },
    );
  });
}
