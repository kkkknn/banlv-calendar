import 'package:banlv_calendar/domain/schedule_engine.dart';
import 'package:banlv_calendar/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  AppData rotation({String anchor = '2026-12-20'}) => seededTestData().copyWith(
    activeTemplateId: 'tpl_2d2n2o',
    anchorDate: anchor,
    overrides: <String, String?>{},
  );

  group('轮班模板解析', () {
    test('白白夜夜休休从开始日期起按六天循环', () {
      final AppData data = rotation();
      final List<String?> ids = List<String?>.generate(
        8,
        (int offset) => ScheduleEngine.effectiveShiftId(
          data,
          addCalendarDays(DateTime(2026, 12, 20), offset),
        ),
      );
      expect(ids, <String?>[
        'day',
        'day',
        'night',
        'night',
        'off',
        'off',
        'day',
        'day',
      ]);
    });

    test('开始日期之前的日期不会自动铺班', () {
      final AppData data = rotation();
      expect(ScheduleEngine.shiftFor(data, DateTime(2026, 12, 19)), isNull);
      expect(ScheduleEngine.baseShiftId(data, DateTime(2026, 12, 19)), isNull);
    });

    test('跨月与闰年按真实日历天数连续循环', () {
      final AppData data = rotation(anchor: '2028-02-28');
      expect(ScheduleEngine.baseShiftId(data, DateTime(2028, 2, 28)), 'day');
      expect(ScheduleEngine.baseShiftId(data, DateTime(2028, 2, 29)), 'day');
      expect(ScheduleEngine.baseShiftId(data, DateTime(2028, 3, 1)), 'night');
      expect(ScheduleEngine.baseShiftId(data, DateTime(2028, 3, 2)), 'night');
      expect(ScheduleEngine.baseShiftId(data, DateTime(2028, 3, 3)), 'off');
    });

    test('上二休二模板四天循环', () {
      final AppData data = seededTestData().copyWith(
        activeTemplateId: 'tpl_2on2off',
        anchorDate: '2026-12-20',
      );
      expect(
        List<String?>.generate(
          6,
          (int i) => ScheduleEngine.baseShiftId(
            data,
            addCalendarDays(DateTime(2026, 12, 20), i),
          ),
        ),
        <String?>['day', 'day', 'off', 'off', 'day', 'day'],
      );
    });

    test('未启用模板时返回未排班', () {
      final AppData data = AppData.defaults();
      expect(data.hasActiveSchedule, isFalse);
      expect(ScheduleEngine.shiftFor(data, DateTime(2026, 12, 20)), isNull);
    });
  });

  group('单日调整', () {
    test('只覆盖所选日期，前后与模板原班次不变', () {
      final AppData base = rotation();
      final DateTime changedDay = DateTime(2026, 12, 21);
      final Map<String, String?> overrides = Map<String, String?>.from(
        base.overrides,
      )..[dateKey(changedDay)] = 'off';
      final AppData data = base.copyWith(overrides: overrides);

      expect(ScheduleEngine.shiftFor(data, changedDay)?.name, '休息');
      expect(
        ScheduleEngine.effectiveShiftId(data, DateTime(2026, 12, 20)),
        'day',
      );
      expect(
        ScheduleEngine.effectiveShiftId(data, DateTime(2026, 12, 22)),
        'night',
      );
      expect(ScheduleEngine.baseShiftId(data, changedDay), 'day');
      expect(ScheduleEngine.hasOverride(data, changedDay), isTrue);
      expect(ScheduleEngine.hasOverride(data, DateTime(2026, 12, 20)), isFalse);
    });

    test('可把休息日临时调整为工作班', () {
      final AppData base = rotation();
      final DateTime restDay = DateTime(2026, 12, 24);
      expect(ScheduleEngine.baseShiftId(base, restDay), 'off');
      final AppData data = base.copyWith(
        overrides: <String, String?>{dateKey(restDay): 'early'},
      );
      expect(ScheduleEngine.effectiveShiftId(data, restDay), 'early');
      expect(ScheduleEngine.baseShiftId(data, DateTime(2026, 12, 30)), 'off');
    });

    test('空值覆盖表示显式不排班，而不是回退模板', () {
      final AppData data = rotation().copyWith(
        overrides: <String, String?>{'2026-12-21': null},
      );
      expect(ScheduleEngine.hasOverride(data, DateTime(2026, 12, 21)), isTrue);
      expect(ScheduleEngine.shiftFor(data, DateTime(2026, 12, 21)), isNull);
      expect(ScheduleEngine.shiftFor(data, DateTime(2026, 12, 20))?.id, 'day');
    });
  });

  group('下一班与倒计时', () {
    test('上班前倒计时到今天白班', () {
      final DutySnapshot duty = ScheduleEngine.nextShift(
        rotation(),
        DateTime(2026, 12, 20, 7, 30),
      );
      expect(duty.phase, DutyPhase.upcomingToday);
      expect(duty.isWorking, isFalse);
      expect(duty.nextShift?.name, '白班');
      expect(duty.nextStart, DateTime(2026, 12, 20, 8));
      expect(duty.countdown, const Duration(minutes: 30));
    });

    test('正在当班时倒计时到下班，进度按班次真实跨度计算', () {
      final DutySnapshot duty = ScheduleEngine.nextShift(
        rotation(),
        DateTime(2026, 12, 20, 9),
      );
      expect(duty.phase, DutyPhase.working);
      expect(duty.activeShift?.name, '白班');
      expect(duty.activeEnd, DateTime(2026, 12, 20, 20));
      expect(duty.countdown, const Duration(hours: 11));
      // 08:00–20:00 is 12 hours; one hour has elapsed.
      expect(duty.remainingPercent, 8);
    });

    test('当天班次结束后找下一班，状态为已下班', () {
      final DutySnapshot duty = ScheduleEngine.nextShift(
        rotation(),
        DateTime(2026, 12, 20, 20, 1),
      );
      expect(duty.phase, DutyPhase.betweenShifts);
      expect(duty.nextDay, DateTime(2026, 12, 21));
      expect(duty.nextShift?.name, '白班');
      expect(duty.countdown, const Duration(hours: 11, minutes: 59));
    });

    test('跨夜的夜班在次日凌晨仍算正在当班，并归属于开始日', () {
      final DutySnapshot duty = ScheduleEngine.nextShift(
        rotation(),
        DateTime(2026, 12, 23, 2),
      );
      expect(duty.phase, DutyPhase.working);
      expect(duty.activeShift?.name, '夜班');
      expect(duty.activeDay, DateTime(2026, 12, 22));
      expect(duty.activeEnd, DateTime(2026, 12, 23, 8));
      expect(duty.countdown, const Duration(hours: 6));
    });

    test('夜班结束的整点不再算当班', () {
      final DutySnapshot duty = ScheduleEngine.nextShift(
        rotation(),
        DateTime(2026, 12, 24, 8),
      );
      expect(duty.isWorking, isFalse);
      expect(duty.phase, DutyPhase.restingToday);
      expect(duty.nextDay, DateTime(2026, 12, 26));
      expect(duty.countdown, const Duration(days: 2));
    });

    test('休息日显示距下一班倒计时', () {
      final DutySnapshot duty = ScheduleEngine.nextShift(
        rotation(),
        DateTime(2026, 12, 25, 12),
      );
      expect(duty.phase, DutyPhase.restingToday);
      expect(duty.nextDay, DateTime(2026, 12, 26));
      expect(duty.nextShift?.name, '白班');
      expect(duty.countdown, const Duration(hours: 20));
    });

    test('未来才开始的首班会被正确找出', () {
      final AppData data = rotation(anchor: '2026-12-25');
      final DutySnapshot duty = ScheduleEngine.nextShift(
        data,
        DateTime(2026, 12, 20, 9),
      );
      expect(duty.phase, DutyPhase.unscheduled);
      expect(duty.nextDay, DateTime(2026, 12, 25));
      expect(duty.nextShift?.name, '白班');
      expect(duty.countdown, const Duration(days: 4, hours: 23));
    });

    test('完全未排班时没有下一班', () {
      final DutySnapshot duty = ScheduleEngine.nextShift(
        AppData.defaults(),
        DateTime(2026, 12, 20, 9),
      );
      expect(duty.phase, DutyPhase.unscheduled);
      expect(duty.nextShift, isNull);
      expect(duty.countdown, Duration.zero);
    });
  });
}
