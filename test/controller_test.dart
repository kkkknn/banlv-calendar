import 'dart:convert';

import 'package:banlv_calendar/data/local_store.dart';
import 'package:banlv_calendar/models/models.dart';
import 'package:banlv_calendar/state/app_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

DateTime fixedNow() => DateTime(2026, 12, 20, 7);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('首次启动加载默认班次与模板，并保持未排班状态', () async {
    final FakeReminderGateway reminders = FakeReminderGateway();
    final AppController controller = AppController(
      clock: fixedNow,
      reminders: reminders,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    expect(controller.loaded, isTrue);
    expect(controller.data.hasActiveSchedule, isFalse);
    expect(controller.data.workingShifts.map((ShiftType s) => s.id), <String>[
      'day',
      'night',
      'early',
    ]);
    expect(controller.data.offShifts.single.id, 'off');
    expect(controller.data.templates.length, 3);
    expect(controller.data.templates.first.sequence, <String>[
      'day',
      'day',
      'night',
      'night',
      'off',
      'off',
    ]);
    expect(reminders.lastPlan, isEmpty);
    expect(controller.reminderStatus.supported, isTrue);
  });

  test('启动、应用模板、单日改班与删除调整都会同步原生桌面卡片', () async {
    final FakeReminderGateway reminders = FakeReminderGateway();
    final FakeHomeWidgetGateway widgets = FakeHomeWidgetGateway();
    final AppController controller = AppController(
      clock: fixedNow,
      reminders: reminders,
      homeWidgets: widgets,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    expect(widgets.syncCalls, 1);
    Map<String, dynamic> decode() =>
        jsonDecode(widgets.lastSnapshot!) as Map<String, dynamic>;
    List<Map<String, dynamic>> days() =>
        (decode()['days'] as List<dynamic>).cast<Map<String, dynamic>>();
    Map<String, dynamic> day(String date) =>
        days().firstWhere((Map<String, dynamic> item) => item['date'] == date);
    expect(day('2026-12-20')['name'], isNull);

    await controller.applyTemplate('tpl_2d2n2o', DateTime(2026, 12, 20));
    expect(widgets.syncCalls, 2);
    expect(decode()['version'], 1);
    expect(day('2026-12-20')['name'], '白班');
    expect(day('2026-12-22')['name'], '夜班');
    expect(day('2026-12-24')['isOff'], isTrue);

    await controller.setOverride(DateTime(2026, 12, 21), 'night');
    expect(widgets.syncCalls, 3);
    expect(day('2026-12-21')['name'], '夜班');
    expect(day('2026-12-21')['colorValue'], 0xFF4053A0);

    await controller.restoreToTemplate(DateTime(2026, 12, 21));
    expect(widgets.syncCalls, 4);
    expect(day('2026-12-21')['name'], '白班');
  });

  test('应用模板后生成提醒计划，并通过 SharedPreferences 完整恢复', () async {
    final FakeReminderGateway reminders = FakeReminderGateway();
    final AppController controller = AppController(
      clock: fixedNow,
      reminders: reminders,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    await controller.applyTemplate('tpl_2d2n2o', DateTime(2026, 12, 20));
    expect(controller.data.activeTemplateId, 'tpl_2d2n2o');
    expect(controller.data.anchorDate, '2026-12-20');
    expect(reminders.lastPlan, isNotEmpty);
    expect(reminders.lastPlan.first['date'], '2026-12-20');
    expect(reminders.lastPlan.first['title'], '白班提醒');
    expect(controller.reminderStatus.plannedCount, reminders.lastPlan.length);

    await controller.setOverride(DateTime(2026, 12, 21), 'night');
    await controller.setOverride(DateTime(2026, 12, 22), null);
    await controller.saveSettings(
      const AppSettings(
        standardDailyMinutes: 600,
        nightStartMinute: 1200,
        nightEndMinute: 480,
      ),
    );

    final AppController restored = AppController(
      clock: fixedNow,
      reminders: FakeReminderGateway(),
    );
    addTearDown(restored.dispose);
    await restored.initialize();
    expect(restored.data.activeTemplateId, 'tpl_2d2n2o');
    expect(restored.data.anchorDate, '2026-12-20');
    expect(restored.data.overrides['2026-12-21'], 'night');
    expect(restored.data.overrides.containsKey('2026-12-22'), isTrue);
    expect(restored.data.overrides['2026-12-22'], isNull);
    expect(restored.data.settings.standardDailyMinutes, 600);
    expect(restored.data.settings.nightStartMinute, 1200);
    expect(restored.data.settings.nightEndMinute, 480);
  });

  test('单日调整与恢复只影响指定日期并同步刷新提醒', () async {
    final FakeReminderGateway reminders = FakeReminderGateway();
    final AppController controller = AppController(
      clock: fixedNow,
      reminders: reminders,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    await controller.applyTemplate('tpl_2d2n2o', DateTime(2026, 12, 20));
    final int syncBefore = reminders.syncCalls;

    await controller.setOverride(DateTime(2026, 12, 21), 'off');
    expect(controller.data.overrides['2026-12-21'], 'off');
    expect(controller.data.overrides.length, 1);
    expect(reminders.syncCalls, syncBefore + 1);
    expect(
      reminders.lastPlan.any(
        (Map<String, dynamic> m) => m['date'] == '2026-12-21',
      ),
      isFalse,
    );

    await controller.restoreToTemplate(DateTime(2026, 12, 21));
    expect(controller.data.overrides, isEmpty);
    expect(
      reminders.lastPlan.any(
        (Map<String, dynamic> m) => m['date'] == '2026-12-21',
      ),
      isTrue,
    );
  });

  test('只需通知授权，授权后状态会刷新', () async {
    final FakeReminderGateway reminders = FakeReminderGateway();
    final AppController controller = AppController(
      clock: fixedNow,
      reminders: reminders,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    expect(controller.reminderStatus.notificationsEnabled, isFalse);
    expect(controller.reminderStatus.supported, isTrue);
    final bool granted = await controller.requestNotificationPermission();
    expect(granted, isTrue);
    expect(reminders.requestCalls, 1);
    expect(controller.reminderStatus.notificationsEnabled, isTrue);
    await controller.openNotificationSettings();
    expect(reminders.notificationSettingsCalls, 1);
  });

  test('可新建、编辑班次类型；被模板使用的班次和内置班次不可删除', () async {
    final FakeReminderGateway reminders = FakeReminderGateway();
    final AppController controller = AppController(
      clock: fixedNow,
      reminders: reminders,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    const ShiftType custom = ShiftType(
      id: 'patrol',
      name: '巡检夜班',
      shortLabel: '巡',
      colorValue: 0xFF76477F,
      startMinute: 1260,
      endMinute: 420,
      breakMinutes: 30,
      reminderMinutes: 15,
    );
    await controller.saveShiftType(custom);
    expect(controller.data.shiftById('patrol')?.workMinutes, 570);
    await controller.saveShiftType(
      custom.copyWith(name: '巡检晚班', endMinute: 360),
    );
    expect(controller.data.shiftById('patrol')?.name, '巡检晚班');
    expect(
      controller.data.shifts.where((ShiftType s) => s.id == 'patrol').length,
      1,
    );

    expect(
      await controller.deleteShiftType('day'),
      isFalse,
    ); // built in and used
    expect(await controller.deleteShiftType('patrol'), isTrue);
    expect(controller.data.shiftById('patrol'), isNull);

    await controller.saveShiftType(custom);
    final RotationTemplate template = RotationTemplate(
      id: 'tpl_patrol',
      name: '巡检循环',
      sequence: const <String>['patrol', 'patrol', 'off'],
    );
    await controller.saveTemplate(template);
    expect(
      await controller.deleteShiftType('patrol'),
      isFalse,
    ); // used by template
    expect(await controller.deleteTemplate('tpl_patrol'), isTrue);
    expect(await controller.deleteTemplate('tpl_2d2n2o'), isFalse); // built in

    await controller.saveTemplate(template);
    await controller.applyTemplate('tpl_patrol', DateTime(2026, 12, 20));
    expect(await controller.deleteTemplate('tpl_patrol'), isFalse); // active
    expect(reminders.lastPlan.first['title'], '巡检夜班提醒');
    expect(reminders.lastPlan.first['leadMinutes'], 15);
  });

  test('清除本机数据会恢复初始配置、清空班表并撤销提醒计划', () async {
    final FakeReminderGateway reminders = FakeReminderGateway();
    final AppController controller = AppController(
      clock: fixedNow,
      reminders: reminders,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    await controller.applyTemplate('tpl_2d2n2o', DateTime(2026, 12, 20));
    await controller.setOverride(DateTime(2026, 12, 21), 'night');
    expect(reminders.lastPlan, isNotEmpty);
    await controller.resetAll();
    expect(controller.data.activeTemplateId, isNull);
    expect(controller.data.overrides, isEmpty);
    expect(controller.data.shifts.length, 4);
    expect(controller.data.templates.length, 3);
    expect(reminders.lastPlan, isEmpty);
  });

  test('损坏或空泛的本地数据不会让应用崩溃，会回退默认值', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      LocalStore.storageKey: '{broken json',
    });
    final LocalStore store = LocalStore();
    expect(await store.load(), isNull);
    SharedPreferences.setMockInitialValues(<String, Object>{
      LocalStore.storageKey: '{"shifts":[]}',
    });
    expect(await store.load(), isNull);
  });
}
