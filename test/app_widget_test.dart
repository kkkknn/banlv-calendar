import 'dart:convert';

import 'package:banlv_calendar/app.dart';
import 'package:banlv_calendar/data/local_store.dart';
import 'package:banlv_calendar/domain/chinese_almanac.dart';
import 'package:banlv_calendar/models/models.dart';
import 'package:banlv_calendar/state/app_controller.dart';
import 'package:banlv_calendar/theme/app_theme.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';
import 'support/fixtures.dart';

DateTime fixedNow() => DateTime(2026, 12, 20, 7);

Future<void> pumpFrames(WidgetTester tester, [int count = 5]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 160));
  }
}

Future<AppController> pumpApp(
  WidgetTester tester, {
  Size size = const Size(412, 915),
  bool applyTemplate = false,
  bool seedTemplates = true,
  FakeReminderGateway? gateway,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  final FakeReminderGateway reminders = gateway ?? FakeReminderGateway();
  final AppController controller = AppController(
    clock: fixedNow,
    reminders: reminders,
    homeWidgets: FakeHomeWidgetGateway(),
  );
  if (seedTemplates) {
    SharedPreferences.setMockInitialValues(<String, Object>{
      LocalStore.storageKey: jsonEncode(seededTestData().toJson()),
    });
  }
  await controller.initialize();
  if (applyTemplate) {
    await controller.applyTemplate('tpl_2d2n2o', DateTime(2026, 12, 20));
  }
  await tester.pumpWidget(BanlvApp(controller: controller));
  await tester.pump();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    controller.dispose();
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  return controller;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('首次打开顶部展示今日黄历和排班入口，没有倒计时，选择模板后自动铺班', (WidgetTester tester) async {
    final AppController controller = await pumpApp(tester);
    expect(
      find.byKey(const ValueKey<String>('today-almanac-hero')),
      findsOneWidget,
    );
    expect(find.text('今日黄历'), findsOneWidget);
    expect(find.textContaining('去排一套轮班'), findsOneWidget);
    final ChineseDayInfo todayInfo = ChineseAlmanac.forDate(fixedNow());
    expect(
      find.byKey(const ValueKey<String>('today-lunar-date')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey<String>('today-lunar-date')))
          .data,
      todayInfo.lunarMonthDay,
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey<String>('today-ganzhi')))
          .data,
      '${todayInfo.yearGanZhi}年 · ${todayInfo.monthGanZhi}月 · ${todayInfo.dayGanZhi}日',
    );
    expect(
      find.byKey(const ValueKey<String>('today-almanac-yi')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('today-almanac-ji')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('duty-countdown')), findsNothing);
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('selected-shift-name')),
          )
          .data,
      '未排班',
    );

    await tester.tap(find.byKey(const ValueKey<String>('empty-start-button')));
    await pumpFrames(tester);
    expect(find.text('还没有启用轮班'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('template-tpl_2d2n2o')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('template-tpl_2d2n2o')));
    await pumpFrames(tester);
    expect(find.textContaining('用《白白夜夜休休》铺班'), findsOneWidget);
    expect(find.text('今天'), findsWidgets);

    await tester.tap(
      find.byKey(const ValueKey<String>('confirm-apply-template')),
    );
    await pumpFrames(tester, 6);
    expect(controller.data.activeTemplateId, 'tpl_2d2n2o');
    expect(controller.data.anchorDate, '2026-12-20');
    expect(find.text('正在使用'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('nav-calendar')));
    await pumpFrames(tester);
    final Text countdown = tester.widget<Text>(
      find.byKey(const ValueKey<String>('duty-countdown')),
    );
    expect(countdown.data, '01:00:00');
    expect(find.text('今天有班'), findsOneWidget);
    // Almanac is the hero at the top; countdown now lives below the
    // selected-day almanac details as a quiet footer.
    expect(
      tester
          .getBottomLeft(
            find.byKey(const ValueKey<String>('today-almanac-hero')),
          )
          .dy,
      lessThan(
        tester.getTopLeft(find.byKey(const ValueKey<String>('month-pager'))).dy,
      ),
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey<String>('duty-footer'))).dy,
      greaterThan(
        tester
            .getBottomLeft(
              find.byKey(const ValueKey<String>('day-almanac-card')),
            )
            .dy,
      ),
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('day-2026-12-20')),
        matching: find.text('白班'),
      ),
      findsOneWidget,
    );
    expect(find.text('正在使用'), findsNothing);
  });

  testWidgets('点选日期后单日改班，不改模板，并可一键撤销', (WidgetTester tester) async {
    final AppController controller = await pumpApp(tester, applyTemplate: true);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey<String>('duty-countdown')))
          .data,
      '01:00:00',
    );
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('selected-shift-name')),
          )
          .data,
      '白班',
    );

    final Finder editDay = find.byKey(
      const ValueKey<String>('edit-selected-day'),
    );
    await tester.ensureVisible(editDay);
    await pumpFrames(tester, 2);
    await tester.tap(editDay);
    await pumpFrames(tester);
    expect(find.text('改这一天为'), findsOneWidget);
    expect(find.textContaining('只改这一天'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('pick-shift-off')));
    await pumpFrames(tester, 7);

    expect(controller.data.overrides['2026-12-20'], 'off');
    expect(controller.data.baseShiftIdForTest('2026-12-20'), 'day');
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('selected-shift-name')),
          )
          .data,
      '休息',
    );
    expect(find.text('单日调整'), findsOneWidget);
    expect(find.text('撤销'), findsOneWidget);

    await tester.tap(find.text('撤销'));
    await pumpFrames(tester, 6);
    expect(controller.data.overrides.containsKey('2026-12-20'), isFalse);
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('selected-shift-name')),
          )
          .data,
      '白班',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey<String>('duty-countdown')))
          .data,
      '01:00:00',
    );
  });

  testWidgets('月历点选其他日期、翻月与回到今天保持选择同步', (WidgetTester tester) async {
    await pumpApp(tester, applyTemplate: true);
    await tester.tap(find.byKey(const ValueKey<String>('day-2026-12-22')));
    await pumpFrames(tester, 3);
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('selected-shift-name')),
          )
          .data,
      '夜班',
    );
    expect(find.textContaining('20:00–08:00'), findsWidgets);
    // A tap on an in-month day opens the quick day sheet. Choosing the
    // already-effective shift simply dismisses it without creating an override.
    expect(find.text('改这一天为'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('pick-shift-night')));
    await pumpFrames(tester, 4);
    expect(find.text('改这一天为'), findsNothing);

    await tester.tap(find.byTooltip('下个月'));
    await pumpFrames(tester, 5);
    expect(find.text('2027年 1月'), findsOneWidget);
    expect(find.text('回到今天'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('day-2027-01-22')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('go-today-2027-1')));
    await pumpFrames(tester, 5);
    expect(find.text('2026年 12月'), findsOneWidget);
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('selected-shift-name')),
          )
          .data,
      '白班',
    );
  });

  testWidgets('快速排班：选笔刷后点日期直接铺班，可恢复模板并撤销', (WidgetTester tester) async {
    final AppController controller = await pumpApp(tester, applyTemplate: true);
    await tester.tap(find.byKey(const ValueKey<String>('quick-mode-toggle')));
    await pumpFrames(tester, 3);
    expect(
      find.byKey(const ValueKey<String>('quick-paint-bar')),
      findsOneWidget,
    );
    expect(find.text('快速排班中'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('quick-brush-night')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('day-2026-12-21')));
    await pumpFrames(tester, 5);
    expect(controller.data.overrides['2026-12-21'], 'night');
    expect(find.text('改这一天为'), findsNothing);
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('selected-shift-name')),
          )
          .data,
      '夜班',
    );
    expect(find.textContaining('已铺 夜班'), findsOneWidget);

    // Day 22 is already a template night shift: painting night is a no-op.
    ScaffoldMessenger.of(
      tester.element(find.byKey(const ValueKey<String>('day-2026-12-22'))),
    ).removeCurrentSnackBar();
    await pumpFrames(tester, 3);
    await tester.tap(find.byKey(const ValueKey<String>('day-2026-12-22')));
    await pumpFrames(tester, 3);
    expect(controller.data.overrides.containsKey('2026-12-22'), isFalse);

    final Finder offBrush = find.byKey(
      const ValueKey<String>('quick-brush-off'),
    );
    await tester.ensureVisible(offBrush);
    await pumpFrames(tester, 2);
    await tester.tap(offBrush);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('day-2026-12-22')));
    await pumpFrames(tester, 5);
    expect(controller.data.overrides['2026-12-22'], 'off');
    expect(find.textContaining('已铺 休息'), findsOneWidget);

    await tester.tap(find.text('撤销'));
    await pumpFrames(tester, 6);
    expect(controller.data.overrides.containsKey('2026-12-22'), isFalse);
    expect(controller.data.overrides['2026-12-21'], 'night');

    final Finder restoreBrush = find.byKey(
      const ValueKey<String>('quick-brush-restore'),
    );
    await tester.ensureVisible(restoreBrush);
    await pumpFrames(tester, 2);
    await tester.tap(restoreBrush);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('day-2026-12-21')));
    await pumpFrames(tester, 5);
    expect(controller.data.overrides.containsKey('2026-12-21'), isFalse);
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('selected-shift-name')),
          )
          .data,
      '白班',
    );

    await tester.tap(find.byKey(const ValueKey<String>('quick-mode-done')));
    await pumpFrames(tester, 3);
    expect(find.byKey(const ValueKey<String>('quick-paint-bar')), findsNothing);
  });

  testWidgets('月历左右翻页：下一页从右侧进入，鼠标横向拖动时页面跟随并吸附', (WidgetTester tester) async {
    await pumpApp(tester, applyTemplate: true);
    final PageView pager = tester.widget<PageView>(
      find.byKey(const ValueKey<String>('month-pager')),
    );
    expect(pager.scrollDirection, Axis.horizontal);
    final PageController pages = pager.controller!;
    final int startPage = pages.page!.round();
    expect(pages.page, closeTo(startPage.toDouble(), 0.001));

    // Arrow button: the next month slides in from the right.
    await tester.tap(find.byTooltip('下个月'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    final double arrowMid = pages.page!;
    expect(arrowMid, greaterThan(startPage + 0.05));
    expect(arrowMid, lessThan(startPage + 1));
    final Finder december = find.byKey(
      const ValueKey<String>('month-view-2026-12'),
    );
    final Finder january = find.byKey(
      const ValueKey<String>('month-view-2027-01'),
    );
    expect(december, findsOneWidget);
    expect(january, findsOneWidget);
    expect(
      tester.getTopLeft(january).dx,
      greaterThan(tester.getTopLeft(december).dx),
    );
    await tester.pump(const Duration(milliseconds: 380));
    expect(pages.page!.round(), startPage + 1);
    expect(find.text('2027年 1月'), findsOneWidget);
    expect(find.text('2026年 12月'), findsNothing);

    // Mouse drag: the page tracks the pointer before release (browser+desktop).
    final Offset calendarCenter = tester.getCenter(
      find.byKey(const ValueKey<String>('month-pager')),
    );
    final TestGesture drag = await tester.startGesture(
      calendarCenter,
      kind: PointerDeviceKind.mouse,
      buttons: kPrimaryMouseButton,
    );
    await drag.moveBy(const Offset(-30, 0));
    await tester.pump(const Duration(milliseconds: 16));
    await drag.moveBy(const Offset(-60, 0));
    await tester.pump(const Duration(milliseconds: 16));
    expect(pages.page!, greaterThan(startPage + 1.05));
    expect(pages.page!, lessThan(startPage + 2));
    await drag.moveBy(const Offset(-180, 0));
    await tester.pump(const Duration(milliseconds: 40));
    await drag.up();
    await pumpFrames(tester, 10);
    expect(pages.page!.round(), startPage + 2);
    expect(find.text('2027年 2月'), findsOneWidget);

    // Drag in the opposite direction to go back; selected day follows month.
    final TestGesture back = await tester.startGesture(
      calendarCenter,
      kind: PointerDeviceKind.mouse,
      buttons: kPrimaryMouseButton,
    );
    await back.moveBy(const Offset(30, 0));
    await tester.pump(const Duration(milliseconds: 16));
    await back.moveBy(const Offset(190, 0));
    await tester.pump(const Duration(milliseconds: 16));
    expect(pages.page!, lessThan(startPage + 1.95));
    await back.up();
    await pumpFrames(tester, 10);
    expect(pages.page!.round(), startPage + 1);
    expect(find.textContaining('1月20日'), findsWidgets);
  });

  testWidgets('班次只占袖珍色块：日期格统一纸色，并显示农历、节假日和黄历', (WidgetTester tester) async {
    final AppController controller = await pumpApp(tester, applyTemplate: true);
    BoxDecoration surfaceOf(String key) =>
        tester
                .widget<AnimatedContainer>(find.byKey(ValueKey<String>(key)))
                .decoration!
            as BoxDecoration;

    // Day 21 has a working shift, day 24 is rest, day 15 is unscheduled.
    final BoxDecoration working = surfaceOf('day-bg-2026-12-21');
    final BoxDecoration resting = surfaceOf('day-bg-2026-12-24');
    final BoxDecoration unscheduled = surfaceOf('day-bg-2026-12-15');
    expect(working.color, AppColors.surface.withValues(alpha: 0.76));
    expect(resting.color, working.color);
    expect(unscheduled.color, working.color);
    expect(
      tester
          .getSize(find.byKey(const ValueKey<String>('day-bg-2026-12-21')))
          .height,
      68,
    );

    final Finder chipFinder = find.byKey(
      const ValueKey<String>('shift-chip-2026-12-21'),
    );
    final Container chip = tester.widget<Container>(chipFinder);
    final BoxDecoration chipDecoration = chip.decoration! as BoxDecoration;
    expect(
      chipDecoration.color,
      Color(controller.data.shiftById('day')!.colorValue),
    );
    expect(tester.getSize(chipFinder).height, lessThan(24));
    expect(
      find.descendant(of: chipFinder, matching: find.text('白班')),
      findsOneWidget,
    );
    // Dec 21 2026 is 冬月十三; rest uses its own compact chip too.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('day-2026-12-21')),
        matching: find.text('十三'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('shift-chip-2026-12-24')),
        matching: find.text('休息'),
      ),
      findsOneWidget,
    );

    // The bottom almanac follows the selected day and exposes Yi/Ji details.
    final ChineseDayInfo todayInfo = ChineseAlmanac.forDate(fixedNow());
    expect(
      find.byKey(const ValueKey<String>('day-almanac-card')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('almanac-lunar-date')),
          )
          .data,
      '冬月十二',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey<String>('almanac-yi')))
          .data,
      todayInfo.yi.join(' · '),
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey<String>('almanac-ji')))
          .data,
      todayInfo.ji.join(' · '),
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey<String>('almanac-ganzhi')))
          .data,
      '${todayInfo.yearGanZhi}年 · ${todayInfo.monthGanZhi}月 · ${todayInfo.dayGanZhi}日',
    );
    expect(tester.takeException(), isNull);

    // January 2027: statutory New Year holiday labels and rest badges appear
    // inside neutral cells; the selected day and almanac both follow the swipe.
    await tester.tap(find.byTooltip('下个月'));
    await pumpFrames(tester, 5);
    expect(find.text('2027年 1月'), findsOneWidget);
    final Finder newYear = find.byKey(const ValueKey<String>('day-2027-01-01'));
    expect(
      find.descendant(of: newYear, matching: find.text('元旦')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: newYear, matching: find.text('休')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('day-status-2027-01-01')),
      findsOneWidget,
    );
    expect(
      surfaceOf('day-bg-2027-01-01').color,
      AppColors.surface.withValues(alpha: 0.76),
    );
    final ChineseDayInfo jan20 = ChineseAlmanac.forDate(DateTime(2027, 1, 20));
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('almanac-lunar-date')),
          )
          .data,
      jan20.lunarMonthDay,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('360×800 窄屏下农历、节假日徽标、袖珍色块与黄历不溢出', (WidgetTester tester) async {
    await pumpApp(tester, applyTemplate: true, size: const Size(360, 800));
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('下个月'));
    await pumpFrames(tester, 5);
    expect(
      find.byKey(const ValueKey<String>('day-status-2027-01-01')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull, reason: '窄屏节假日日期格不应溢出');
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('day-almanac-card')),
    );
    await pumpFrames(tester, 3);
    expect(tester.takeException(), isNull, reason: '窄屏黄历卡片不应溢出');
  });

  testWidgets('统计页展示工时、夜班与加班，设置只保留通知提醒', (WidgetTester tester) async {
    final FakeReminderGateway reminders = FakeReminderGateway();
    final AppController controller = await pumpApp(
      tester,
      applyTemplate: true,
      gateway: reminders,
    );
    await tester.tap(find.byKey(const ValueKey<String>('nav-stats')));
    await pumpFrames(tester);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey<String>('stats-work-hours')))
          .data,
      '96',
    );
    expect(find.textContaining('夜间累计 32 小时'), findsOneWidget);
    expect(find.text('每日工时'), findsOneWidget);
    expect(find.text('班次分布'), findsOneWidget);

    final Finder openSettings = find.byKey(
      const ValueKey<String>('stats-open-settings'),
    );
    await tester.ensureVisible(openSettings);
    await pumpFrames(tester, 3);
    await tester.tap(openSettings);
    await pumpFrames(tester);
    expect(find.text('每日标准工时'), findsOneWidget);
    expect(find.text('夜间时段'), findsOneWidget);

    await tester.tap(find.text('每日标准工时'));
    await pumpFrames(tester);
    await tester.tap(find.byKey(const ValueKey<String>('standard-600')));
    await pumpFrames(tester, 7);
    expect(controller.data.settings.standardDailyMinutes, 600);

    final Finder notificationRow = find.byKey(
      const ValueKey<String>('notification-permission-row'),
    );
    await tester.ensureVisible(notificationRow);
    await pumpFrames(tester, 4);
    await tester.tap(notificationRow);
    await pumpFrames(tester, 7);
    expect(reminders.requestCalls, 1);
    expect(controller.reminderStatus.notificationsEnabled, isTrue);
    expect(find.byKey(const ValueKey<String>('exact-alarm-row')), findsNothing);
    expect(find.text('准时送达'), findsNothing);
    expect(find.textContaining('闹钟'), findsNothing);
    expect(find.textContaining('未来通知'), findsOneWidget);
  });

  testWidgets('设置里新建自定义班次并立即出现在班次列表', (WidgetTester tester) async {
    final AppController controller = await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey<String>('nav-settings')));
    await pumpFrames(tester);
    final Finder typesRow = find.text('班次类型');
    await tester.ensureVisible(typesRow);
    await pumpFrames(tester, 3);
    await tester.tap(typesRow);
    await pumpFrames(tester);
    expect(
      find.byKey(const ValueKey<String>('new-shift-type-button')),
      findsOneWidget,
    );
    expect(find.text('白班'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('new-shift-type-button')),
    );
    await pumpFrames(tester);
    expect(find.text('班次预览'), findsOneWidget);
    expect(find.text('先给它一个名字'), findsOneWidget);
    expect(find.text('它是怎样的班？'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey<String>('shift-name-field')),
      '巡检班',
    );
    await tester.pump();
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('shift-preview-name')),
          )
          .data,
      '巡检班',
    );
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey<String>('shift-short-field')),
          )
          .controller
          ?.text,
      '巡',
    );
    await tester.tap(find.byKey(const ValueKey<String>('save-shift-type')));
    await pumpFrames(tester, 7);
    expect(
      controller.data.shifts.any(
        (ShiftType s) => s.name == '巡检班' && s.shortLabel == '巡',
      ),
      isTrue,
    );
    expect(find.text('巡检班'), findsOneWidget);
  });

  testWidgets('新建轮班模板后自动进入开始日期预览', (WidgetTester tester) async {
    final AppController controller = await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey<String>('nav-roster')));
    await pumpFrames(tester);
    await tester.tap(find.byKey(const ValueKey<String>('new-template-button')));
    await pumpFrames(tester);
    expect(find.text('新建模板'), findsOneWidget);
    expect(find.text('第 1 天'), findsWidgets);
    expect(find.text('轮班节奏预览'), findsOneWidget);
    expect(find.text('排一个循环节奏'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey<String>('template-name-field')),
      '做四休二',
    );
    await tester.pump();
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('template-preview-name')),
          )
          .data,
      '做四休二',
    );
    await tester.tap(find.byKey(const ValueKey<String>('save-template')));
    await pumpFrames(tester, 8);

    expect(
      controller.data.templates.any(
        (RotationTemplate t) => t.name == '做四休二' && t.sequence.length == 4,
      ),
      isTrue,
    );
    expect(find.textContaining('用《做四休二》铺班'), findsOneWidget);
    await tester.tap(find.byTooltip('关闭'));
    await pumpFrames(tester);
    expect(find.text('做四休二'), findsOneWidget);
  });

  testWidgets('底部导航是带留白的悬浮圆角胶囊，不再使用贴底 NavigationBar', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, size: const Size(412, 915));
    expect(find.byType(NavigationBar), findsNothing);
    final Finder barFinder = find.byKey(
      const ValueKey<String>('floating-nav-bar'),
    );
    expect(barFinder, findsOneWidget);
    final Material bar = tester.widget<Material>(barFinder);
    final RoundedRectangleBorder shape = bar.shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(34));
    final Rect rect = tester.getRect(barFinder);
    expect(rect.left, 18);
    expect(rect.right, 412 - 18);
    expect(rect.bottom, 915 - 10);
    expect(rect.height, 62);
    expect(tester.takeException(), isNull);
  });

  testWidgets('两位日期完整显示且用 FittedBox 缩放，不再把 10 截成 1', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, size: const Size(360, 800));
    for (final int day in <int>[10, 11, 12, 19, 20, 21, 29, 30, 31]) {
      final Finder number = find.byKey(
        ValueKey<String>('day-number-2026-12-$day'),
      );
      expect(number, findsOneWidget);
      expect(tester.widget<Text>(number).data, '$day');
      final Finder fitted = find.ancestor(
        of: number,
        matching: find.byType(FittedBox),
      );
      expect(fitted, findsOneWidget);
      expect(tester.widget<FittedBox>(fitted).fit, BoxFit.scaleDown);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('轮班模板默认空白，首屏提示手动创建并能保存第一套模板', (WidgetTester tester) async {
    final AppController controller = await pumpApp(
      tester,
      seedTemplates: false,
    );
    expect(controller.data.templates, isEmpty);
    await tester.tap(find.byKey(const ValueKey<String>('nav-roster')));
    await pumpFrames(tester, 3);
    expect(find.text('还没有轮班模板'), findsOneWidget);
    expect(find.textContaining('现在不预置模板了'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('create-first-template')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('template-tpl_2d2n2o')),
      findsNothing,
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('create-first-template')),
    );
    await pumpFrames(tester, 4);
    expect(find.text('新建模板'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey<String>('template-name-field')),
      '我的四班循环',
    );
    await tester.tap(find.byKey(const ValueKey<String>('save-template')));
    await pumpFrames(tester, 8);
    expect(controller.data.templates, hasLength(1));
    expect(controller.data.templates.single.name, '我的四班循环');
    expect(find.textContaining('用《我的四班循环》铺班'), findsOneWidget);
  });

  testWidgets('日期弹层更紧凑，可直接新增、勾选和删除当天备忘并持久化', (WidgetTester tester) async {
    final AppController controller = await pumpApp(tester);
    final Finder editDay = find.byKey(
      const ValueKey<String>('edit-selected-day'),
    );
    await tester.ensureVisible(editDay);
    await pumpFrames(tester, 2);
    await tester.tap(editDay);
    await pumpFrames(tester, 2);

    final Finder surface = find.byKey(
      const ValueKey<String>('day-sheet-surface'),
    );
    expect(surface, findsOneWidget);
    expect(tester.getSize(surface).height, lessThanOrEqualTo(915 * 0.76));
    // The four basic shift choices share one row instead of a tall 2×2 grid.
    for (final String id in <String>['day', 'night', 'early', 'off']) {
      expect(find.byKey(ValueKey<String>('pick-shift-$id')), findsOneWidget);
    }
    expect(
      tester
          .getTopLeft(find.byKey(const ValueKey<String>('pick-shift-day')))
          .dy,
      tester
          .getTopLeft(find.byKey(const ValueKey<String>('pick-shift-off')))
          .dy,
    );
    expect(find.text('当天备忘'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('memo-empty')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('memo-dot-2026-12-20')),
      findsNothing,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('memo-input')),
      '带工牌',
    );
    await tester.tap(find.byKey(const ValueKey<String>('add-memo')));
    await pumpFrames(tester, 3);
    final DateTime date = DateTime(2026, 12, 20);
    expect(controller.data.memosFor(date), hasLength(1));
    expect(controller.data.memosFor(date).single.text, '带工牌');
    expect(find.text('带工牌'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('memo-empty')), findsNothing);
    final Finder memoDot = find.byKey(
      const ValueKey<String>('memo-dot-2026-12-20'),
    );
    expect(memoDot, findsOneWidget);
    final Container dot = tester.widget<Container>(memoDot);
    expect((dot.decoration! as BoxDecoration).color, const Color(0xFFF2A51F));
    expect((dot.decoration! as BoxDecoration).shape, BoxShape.circle);
    // Adding a memo leaves the compact sheet open for follow-up editing.
    expect(surface, findsOneWidget);

    final String id = controller.data.memosFor(date).single.id;
    await tester.tap(find.byKey(ValueKey<String>('toggle-memo-$id')));
    await pumpFrames(tester, 3);
    expect(controller.data.memosFor(date).single.done, isTrue);
    await tester.tap(find.byKey(ValueKey<String>('delete-memo-$id')));
    await pumpFrames(tester, 3);
    expect(controller.data.memosFor(date), isEmpty);
    expect(find.byKey(const ValueKey<String>('memo-empty')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('memo-dot-2026-12-20')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('360×800 紧凑手机尺寸下四个主页面无布局溢出', (WidgetTester tester) async {
    await pumpApp(tester, applyTemplate: true, size: const Size(360, 800));
    expect(tester.takeException(), isNull);
    for (final String key in <String>[
      'nav-roster',
      'nav-stats',
      'nav-settings',
      'nav-calendar',
    ]) {
      await tester.tap(find.byKey(ValueKey<String>(key)));
      await pumpFrames(tester, 3);
      expect(tester.takeException(), isNull, reason: '页面 $key 不应溢出');
    }
    await tester.tap(find.byKey(const ValueKey<String>('quick-mode-toggle')));
    await pumpFrames(tester, 3);
    expect(
      find.byKey(const ValueKey<String>('quick-paint-bar')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull, reason: '360 宽屏的快速排班栏不应溢出');
  });
}

extension on AppData {
  String? baseShiftIdForTest(String date) {
    final RotationTemplate? template = activeTemplate;
    final DateTime? anchor = this.anchor;
    if (template == null || anchor == null) return null;
    final int offset = calendarDaysBetween(anchor, parseDateKey(date));
    return offset < 0
        ? null
        : template.sequence[offset % template.sequence.length];
  }
}
