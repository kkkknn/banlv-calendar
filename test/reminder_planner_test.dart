import 'package:banlv_calendar/domain/reminder_planner.dart';
import 'package:banlv_calendar/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  AppData rotation({String anchor = '2026-12-20'}) => seededTestData().copyWith(
    activeTemplateId: 'tpl_2d2n2o',
    anchorDate: anchor,
    overrides: <String, String?>{},
  );

  test('按班次提前量生成下一次提醒与本地化正文', () {
    final List<PlannedReminder> plan = ReminderPlanner.upcoming(
      rotation(),
      DateTime(2026, 12, 20, 7),
    );
    expect(plan, isNotEmpty);
    final PlannedReminder first = plan.first;
    expect(first.id, 20261220);
    expect(first.date, '2026-12-20');
    expect(first.startMinute, 480);
    expect(first.leadMinutes, 30);
    expect(first.title, '白班提醒');
    expect(first.body, contains('12月20日 08:00–20:00'));
    expect(first.body, contains('30 分钟'));
    expect(first.triggerAt(), DateTime(2026, 12, 20, 7, 30));
  });

  test('已经过去的提醒不会进入计划，下一天仍会生成', () {
    final List<PlannedReminder> plan = ReminderPlanner.upcoming(
      rotation(),
      DateTime(2026, 12, 20, 7, 45),
    );
    expect(plan.first.date, '2026-12-21');
    expect(plan.any((PlannedReminder r) => r.date == '2026-12-20'), isFalse);
  });

  test('跨日夜班正文标注次日结束时间', () {
    final List<PlannedReminder> plan = ReminderPlanner.upcoming(
      rotation(),
      DateTime(2026, 12, 22, 10),
    );
    final PlannedReminder nightPlan = plan.firstWhere(
      (PlannedReminder r) => r.date == '2026-12-22',
    );
    // 12/22 is the third day: night shift begins at 20:00.
    expect(nightPlan.startMinute, 1200);
    expect(nightPlan.title, '夜班提醒');
    expect(nightPlan.body, contains('20:00–次日 08:00'));
    expect(nightPlan.triggerAt(), DateTime(2026, 12, 22, 19, 30));
  });

  test('休息日不生成提醒，单日改班后按当天生效的班次生成', () {
    final List<PlannedReminder> before = ReminderPlanner.upcoming(
      rotation(),
      DateTime(2026, 12, 23, 10),
    );
    expect(before.any((PlannedReminder r) => r.date == '2026-12-24'), isFalse);
    final AppData changed = rotation().copyWith(
      overrides: <String, String?>{'2026-12-24': 'early'},
    );
    final List<PlannedReminder> after = ReminderPlanner.upcoming(
      changed,
      DateTime(2026, 12, 23, 10),
    );
    final PlannedReminder reminder = after.firstWhere(
      (PlannedReminder r) => r.date == '2026-12-24',
    );
    expect(reminder.title, '早班提醒');
    expect(reminder.triggerAt(), DateTime(2026, 12, 24, 7, 30));
  });

  test('把提醒提前量设为0即可关闭该班次提醒', () {
    final AppData data = rotation();
    final List<ShiftType> shifts =
        data.shifts
            .map(
              (ShiftType s) =>
                  s.id == 'day' ? s.copyWith(reminderMinutes: 0) : s,
            )
            .toList();
    final AppData noDayReminder = data.copyWith(shifts: shifts);
    final List<PlannedReminder> plan = ReminderPlanner.upcoming(
      noDayReminder,
      DateTime(2026, 12, 20, 6),
    );
    expect(plan, isNotEmpty);
    expect(plan.any((PlannedReminder r) => r.title == '白班提醒'), isFalse);
  });

  test('支持预约前一日触发且计划按触发时间递增', () {
    final AppData data = rotation(anchor: '2026-12-21');
    final List<ShiftType> shifts =
        data.shifts
            .map(
              (ShiftType s) =>
                  s.id == 'day' ? s.copyWith(reminderMinutes: 120) : s,
            )
            .toList();
    final AppData earlyReminder = data.copyWith(shifts: shifts);
    final List<PlannedReminder> plan = ReminderPlanner.upcoming(
      earlyReminder,
      DateTime(2026, 12, 20, 23),
    );
    expect(plan.first.date, '2026-12-21');
    expect(plan.first.triggerAt(), DateTime(2026, 12, 21, 6));
    for (var index = 1; index < plan.length; index++) {
      expect(
        plan[index].triggerAt().isAfter(plan[index - 1].triggerAt()),
        isTrue,
      );
    }
  });

  test('提醒计划限制在约400天范围内并带原生载荷字段', () {
    final List<PlannedReminder> plan = ReminderPlanner.upcoming(
      rotation(),
      DateTime(2026, 12, 20, 0),
    );
    expect(plan, isNotEmpty);
    expect(plan.last.date.compareTo('2028-01-25'), lessThanOrEqualTo(0));
    final Map<String, dynamic> map = plan.first.toNativePlan();
    expect(
      map.keys,
      containsAll(<String>[
        'id',
        'date',
        'startMinute',
        'leadMinutes',
        'title',
        'body',
      ]),
    );
  });

  test('未启用模板不生成提醒', () {
    expect(
      ReminderPlanner.upcoming(AppData.defaults(), DateTime(2026, 12, 20)),
      isEmpty,
    );
  });
}
