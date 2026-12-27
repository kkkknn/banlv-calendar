import 'dart:convert';

import 'package:banlv_calendar/data/local_store.dart';
import 'package:banlv_calendar/models/models.dart';
import 'package:banlv_calendar/state/app_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';
import 'support/fixtures.dart';

DateTime fixedNow() => DateTime(2026, 12, 20, 7);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('首次启动只加载基础班次；轮班模板默认为空且保持未排班', () async {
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
    expect(controller.data.templates, isEmpty);
    expect(controller.data.hasActiveSchedule, isFalse);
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
    controller.data = seededTestData();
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
    controller.data = seededTestData();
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
    controller.data = seededTestData();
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

  test('可新建、编辑班次类型；被模板使用的班次不可删除，旧版模板也可清理', () async {
    final FakeReminderGateway reminders = FakeReminderGateway();
    final AppController controller = AppController(
      clock: fixedNow,
      reminders: reminders,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    controller.data = seededTestData();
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
    // Previously bundled templates are ordinary legacy records now: inactive
    // ones can be removed so an upgraded user can reach an empty list too.
    expect(await controller.deleteTemplate('tpl_2d2n2o'), isTrue);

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
    controller.data = seededTestData();
    await controller.applyTemplate('tpl_2d2n2o', DateTime(2026, 12, 20));
    await controller.setOverride(DateTime(2026, 12, 21), 'night');
    expect(reminders.lastPlan, isNotEmpty);
    await controller.resetAll();
    expect(controller.data.activeTemplateId, isNull);
    expect(controller.data.overrides, isEmpty);
    expect(controller.data.shifts.length, 4);
    expect(controller.data.templates, isEmpty);
    expect(reminders.lastPlan, isEmpty);
  });

  test('按日期新增、勾选、删除备忘并持久化，不改排班或提醒但刷新桌面卡片', () async {
    final FakeReminderGateway reminders = FakeReminderGateway();
    final FakeHomeWidgetGateway widgets = FakeHomeWidgetGateway();
    final AppController controller = AppController(
      clock: fixedNow,
      reminders: reminders,
      homeWidgets: widgets,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    final int reminderCalls = reminders.syncCalls;
    final int widgetCalls = widgets.syncCalls;
    final DateTime date = DateTime(2026, 12, 20);

    await controller.addMemo(date, '  带工牌  ');
    await controller.addMemo(date, '   ');
    await controller.addMemo(date, '交班日志');
    expect(controller.data.memosFor(date).map((DayMemo m) => m.text), <String>[
      '带工牌',
      '交班日志',
    ]);
    expect(controller.data.memosFor(DateTime(2026, 12, 21)), isEmpty);
    expect(controller.data.overrides, isEmpty);
    expect(controller.data.activeTemplateId, isNull);
    expect(reminders.syncCalls, reminderCalls);
    // Empty text is ignored; the two valid adds each refresh the widget once.
    expect(widgets.syncCalls, widgetCalls + 2);
    Map<String, dynamic> widgetDay(String date) =>
        ((jsonDecode(widgets.lastSnapshot!)['days'] as List<dynamic>)
                .cast<Map<String, dynamic>>())
            .firstWhere((Map<String, dynamic> day) => day['date'] == date);
    expect(widgetDay('2026-12-20')['memos'], <dynamic>[
      <String, dynamic>{'text': '带工牌', 'done': false},
      <String, dynamic>{'text': '交班日志', 'done': false},
    ]);

    final DayMemo first = controller.data.memosFor(date).first;
    final DayMemo second = controller.data.memosFor(date).last;
    await controller.setMemoDone(date, first.id, true);
    await controller.removeMemo(date, second.id);
    expect(controller.data.memosFor(date), hasLength(1));
    expect(controller.data.memosFor(date).single.id, first.id);
    expect(controller.data.memosFor(date).single.done, isTrue);
    expect(reminders.syncCalls, reminderCalls);
    expect(widgets.syncCalls, widgetCalls + 4);
    expect(widgetDay('2026-12-20')['memos'], <dynamic>[
      <String, dynamic>{'text': '带工牌', 'done': true},
    ]);

    final AppController restored = AppController(
      clock: fixedNow,
      reminders: FakeReminderGateway(),
      homeWidgets: FakeHomeWidgetGateway(),
    );
    addTearDown(restored.dispose);
    await restored.initialize();
    expect(restored.data.memosFor(date).single.text, '带工牌');
    expect(restored.data.memosFor(date).single.done, isTrue);

    await restored.setMemoDone(date, first.id, false);
    expect(restored.data.memosFor(date).single.done, isFalse);
    await restored.removeMemo(date, first.id);
    expect(restored.data.memosFor(date), isEmpty);
    expect(restored.data.memos.containsKey('2026-12-20'), isFalse);
  });

  test('旧版存档没有备忘字段仍能读取，空文本不会生成备忘', () async {
    final Map<String, dynamic> legacy =
        AppData.defaults().toJson()..remove('memos');
    final AppData loaded = AppData.fromJson(legacy);
    expect(loaded.memos, isEmpty);
    expect(loaded.templates, isEmpty);

    final AppController controller = AppController(
      clock: fixedNow,
      reminders: FakeReminderGateway(),
      homeWidgets: FakeHomeWidgetGateway(),
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    await controller.addMemo(DateTime(2026, 12, 20), '   ');
    expect(controller.data.memos, isEmpty);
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
