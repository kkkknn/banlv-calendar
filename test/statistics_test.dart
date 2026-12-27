import 'package:banlv_calendar/domain/statistics.dart';
import 'package:banlv_calendar/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  const ShiftType day = ShiftType(
    id: 'day',
    name: '白班',
    shortLabel: '白',
    colorValue: 0xFF1E6B60,
    startMinute: 480,
    endMinute: 1200,
  );
  const ShiftType night = ShiftType(
    id: 'night',
    name: '夜班',
    shortLabel: '夜',
    colorValue: 0xFF4053A0,
    startMinute: 1200,
    endMinute: 480,
  );
  const ShiftType off = ShiftType(
    id: 'off',
    name: '休息',
    shortLabel: '休',
    colorValue: 0xFFE4DCCB,
    startMinute: 0,
    endMinute: 0,
    isOff: true,
  );

  AppData data({
    String anchor = '2026-04-01',
    AppSettings settings = const AppSettings(),
    Map<String, String?> overrides = const <String, String?>{},
  }) {
    return seededTestData().copyWith(
      activeTemplateId: 'tpl_2d2n2o',
      anchorDate: anchor,
      overrides: overrides,
      settings: settings,
    );
  }

  group('工时规则', () {
    test('普通白班12小时、无夜班，超过8小时部分计4小时加班', () {
      final PeriodStats stats = StatisticsEngine.forMonth(data(), 2026, 4);
      final ShiftStat dayStat = stats.byShift.firstWhere(
        (ShiftStat s) => s.shift.id == 'day',
      );
      expect(dayStat.count, 10);
      expect(dayStat.workMinutes, 7200);
      expect(dayStat.nightMinutes, 0);
      expect(dayStat.overtimeMinutes, 2400);
      expect(dayStat.nightCount, 0);
    });

    test('20:00–次日08:00的夜班与22:00–06:00重叠8小时', () {
      final int minutes = StatisticsEngine.nightMinutes(
        night,
        const AppSettings(),
      );
      expect(minutes, 480);
    });

    test('夜间时段可自定义为20:00–08:00，夜班重叠12小时', () {
      final int minutes = StatisticsEngine.nightMinutes(
        night,
        const AppSettings(nightStartMinute: 1200, nightEndMinute: 480),
      );
      expect(minutes, 720);
    });

    test('非跨日夜班18:00–02:00只统计落入夜间时段的4小时', () {
      const ShiftType evening = ShiftType(
        id: 'evening',
        name: '晚班',
        shortLabel: '晚',
        colorValue: 0xFF475B63,
        startMinute: 1080,
        endMinute: 120,
      );
      expect(StatisticsEngine.nightMinutes(evening, const AppSettings()), 240);
    });

    test('休息扣除会减少实际工时与加班，不影响班次跨度', () {
      final ShiftType withBreak = day.copyWith(breakMinutes: 60);
      expect(withBreak.spanMinutes, 720);
      expect(withBreak.workMinutes, 660);
      final AppData d = data(
        overrides: <String, String?>{'2026-04-01': 'night'},
      );
      // Use a dedicated custom type with break to inspect dayWork.
      final AppData custom = AppData(
        shifts: <ShiftType>[withBreak, off],
        templates: const <RotationTemplate>[
          RotationTemplate(
            id: 'custom',
            name: '测试',
            sequence: <String>['day', 'off'],
          ),
        ],
        overrides: const <String, String?>{},
        activeTemplateId: 'custom',
        anchorDate: '2026-04-01',
      );
      expect(d.overrides['2026-04-01'], 'night');
      final DayWork work =
          StatisticsEngine.dayWork(custom, DateTime(2026, 4, 1))!;
      expect(work.workMinutes, 660);
      expect(work.overtimeMinutes, 180);
    });

    test('不足两小时的夜间重叠只计夜班工时，不计夜班次数', () {
      const ShiftType dawn = ShiftType(
        id: 'dawn',
        name: '凌晨班',
        shortLabel: '凌',
        colorValue: 0xFF475B63,
        startMinute: 300,
        endMinute: 660,
      );
      // 05:00–06:00 overlaps the default 22:00–06:00 window by one hour.
      expect(StatisticsEngine.nightMinutes(dawn, const AppSettings()), 60);
      final AppData custom = AppData(
        shifts: <ShiftType>[dawn, off],
        templates: const <RotationTemplate>[
          RotationTemplate(id: 't', name: '测试', sequence: <String>['dawn']),
        ],
        overrides: const <String, String?>{},
        activeTemplateId: 't',
        anchorDate: '2026-04-01',
      );
      final PeriodStats stats = StatisticsEngine.forMonth(custom, 2026, 4);
      expect(stats.nightMinutes, 60 * 30);
      expect(stats.nightShiftCount, 0);
      expect(stats.byShift.single.nightMinutes, 1800);
    });

    test('自定义标准工时10小时会减少加班', () {
      final PeriodStats stats = StatisticsEngine.forMonth(
        data(settings: const AppSettings(standardDailyMinutes: 600)),
        2026,
        4,
      );
      expect(stats.overtimeMinutes, 20 * 120);
    });

    test('圆形重叠工具处理跨午夜与无重叠区间', () {
      expect(StatisticsEngine.circularOverlap(1320, 360, 1320, 480), 360);
      expect(StatisticsEngine.circularOverlap(480, 720, 1320, 480), 0);
      expect(StatisticsEngine.circularOverlap(0, 0, 1320, 480), 0);
    });
  });

  group('月度汇总', () {
    test('2026年4月30天 = 五个白白夜夜休休周期', () {
      final PeriodStats stats = StatisticsEngine.forMonth(data(), 2026, 4);
      expect(stats.workDayCount, 20);
      expect(stats.workMinutes, 14400); // 240 hours
      expect(stats.nightMinutes, 4800); // 80 hours
      expect(stats.overtimeMinutes, 4800); // 80 hours
      expect(stats.nightShiftCount, 10);
      expect(stats.averageWorkMinutes, 720);
      expect(stats.days.length, 20);
      expect(stats.days.every((DayWork d) => d.date.month == 4), isTrue);
      expect(stats.byShift.length, 2);
      final ShiftStat nightStat = stats.byShift.firstWhere(
        (ShiftStat s) => s.shift.id == 'night',
      );
      expect(nightStat.count, 10);
      expect(nightStat.nightCount, 10);
      expect(nightStat.nightMinutes, 4800);
      expect(nightStat.overtimeMinutes, 2400);
    });

    test('单日改班立即反映到总数和班次分布', () {
      final PeriodStats before = StatisticsEngine.forMonth(data(), 2026, 4);
      final PeriodStats after = StatisticsEngine.forMonth(
        data(
          overrides: <String, String?>{
            '2026-04-01': 'off',
            '2026-04-03': 'early',
          },
        ),
        2026,
        4,
      );
      expect(after.workDayCount, before.workDayCount - 1);
      expect(after.workMinutes, before.workMinutes - 720 - 720 + 480);
      expect(after.overtimeMinutes, before.overtimeMinutes - 240 - 240);
      expect(after.nightMinutes, before.nightMinutes - 480);
      expect(after.nightShiftCount, before.nightShiftCount - 1);
      expect(
        after.byShift.firstWhere((ShiftStat s) => s.shift.id == 'day').count,
        9,
      );
      expect(
        after.byShift.firstWhere((ShiftStat s) => s.shift.id == 'night').count,
        9,
      );
      expect(
        after.byShift.firstWhere((ShiftStat s) => s.shift.id == 'early').count,
        1,
      );
    });

    test('整点跨月夜班按开始日期归入月份', () {
      final AppData d = seededTestData().copyWith(
        activeTemplateId: 'tpl_2d2n2o',
        anchorDate: '2026-04-29',
      );
      // Apr 29 day, Apr 30 day, May 1 night, May 2 night...
      final PeriodStats april = StatisticsEngine.forMonth(d, 2026, 4);
      final PeriodStats may = StatisticsEngine.forMonth(d, 2026, 5);
      expect(april.workDayCount, 2);
      expect(april.nightMinutes, 0);
      expect(may.days.first.date, DateTime(2026, 5, 1));
      expect(may.days.first.shift.id, 'night');
      expect(may.nightMinutes, greaterThanOrEqualTo(480));
    });

    test('空月份返回全零且 isEmpty', () {
      final PeriodStats stats = StatisticsEngine.forMonth(data(), 2026, 3);
      expect(stats.isEmpty, isTrue);
      expect(stats.workMinutes, 0);
      expect(stats.nightShiftCount, 0);
      expect(stats.overtimeMinutes, 0);
      expect(stats.byShift, isEmpty);
      expect(stats.averageWorkMinutes, 0);
    });
  });
}
