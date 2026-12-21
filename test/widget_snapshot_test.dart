import 'package:banlv_calendar/domain/widget_snapshot.dart';
import 'package:banlv_calendar/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Android 桌面／侧屏排班卡片快照', () {
    final DateTime now = DateTime(2026, 12, 21, 10, 38, 27);
    AppData scheduled() => AppData.defaults().copyWith(
      activeTemplateId: 'tpl_2d2n2o',
      anchorDate: '2026-12-20',
      overrides: <String, String?>{'2026-12-22': 'off', '2026-12-23': null},
    );

    Map<String, dynamic> dayOf(Map<String, dynamic> snapshot, String date) =>
        (snapshot['days'] as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .firstWhere((Map<String, dynamic> item) => item['date'] == date);

    test('预计算今天、前一天跨夜、整周与下周，并覆盖一年多滚动', () {
      final Map<String, dynamic> snapshot = buildWidgetSnapshot(
        scheduled(),
        now,
      );
      final List<dynamic> days = snapshot['days'] as List<dynamic>;
      expect(snapshot['version'], 1);
      expect(snapshot['generatedAtMs'], now.millisecondsSinceEpoch);
      expect(days.length, widgetPastDays + widgetFutureDays + 1);
      expect(days.first['date'], '2026-12-13');
      expect(days.last['date'], '2028-01-25');

      final Map<String, dynamic> today = dayOf(snapshot, '2026-12-21');
      expect(today['name'], '白班');
      expect(today['shortLabel'], '白');
      expect(today['colorValue'], 0xFF1E6B60);
      expect(today['startMinute'], 480);
      expect(today['endMinute'], 1200);
      expect(today['isOff'], isFalse);

      // The template is 白白夜夜休休 from Dec 20.
      expect(dayOf(snapshot, '2026-12-20')['name'], '白班');
      expect(dayOf(snapshot, '2026-12-22')['name'], '休息');
      expect(dayOf(snapshot, '2026-12-22')['isOff'], isTrue);
      expect(dayOf(snapshot, '2026-12-24')['name'], '休息');
      expect(dayOf(snapshot, '2026-12-25')['name'], '休息');
      expect(dayOf(snapshot, '2026-12-26')['name'], '白班');
    });

    test('单日改班与显式清空准确反映，未启用模板则全部未排班', () {
      final Map<String, dynamic> snapshot = buildWidgetSnapshot(
        scheduled(),
        now,
      );
      // Dec 22 override → rest; Dec 23 explicit null → unscheduled.
      expect(dayOf(snapshot, '2026-12-22')['isOff'], isTrue);
      final Map<String, dynamic> cleared = dayOf(snapshot, '2026-12-23');
      expect(cleared['name'], isNull);
      expect(cleared['shortLabel'], isNull);
      expect(cleared['isOff'], isFalse);

      final Map<String, dynamic> empty = buildWidgetSnapshot(
        AppData.defaults(),
        now,
      );
      for (final Map<String, dynamic> day
          in (empty['days'] as List<dynamic>).cast<Map<String, dynamic>>()) {
        expect(day['name'], isNull);
        expect(day['isOff'], isFalse);
      }
    });

    test('周日晚间生成的快照仍包含本周一至下周日全部日期', () {
      final DateTime sunday = DateTime(2026, 12, 27, 23, 59);
      final AppData everyDayScheduled = AppData.defaults().copyWith(
        activeTemplateId: 'tpl_2d2n2o',
        anchorDate: '2026-12-20',
      );
      final Map<String, dynamic> snapshot = buildWidgetSnapshot(
        everyDayScheduled,
        sunday,
      );
      final List<dynamic> days = snapshot['days'] as List<dynamic>;
      final String first = days.first['date'] as String;
      final String last = days.last['date'] as String;
      // Current week Monday=Dec 21, next week Sunday=Jan 3.
      expect(first.compareTo('2026-12-21') <= 0, isTrue);
      expect(last.compareTo('2027-01-03') >= 0, isTrue);
      for (int offset = 0; offset < 14; offset++) {
        final DateTime date = addCalendarDays(DateTime(2026, 12, 21), offset);
        final Map<String, dynamic> item = days
            .cast<Map<String, dynamic>>()
            .firstWhere((Map<String, dynamic> d) => d['date'] == dateKey(date));
        expect(item['name'], isNotNull);
        expect(item['colorValue'], isNotNull);
      }
    });
  });
}
