import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

import '../domain/chinese_almanac.dart';
import '../domain/schedule_engine.dart';
import '../domain/statistics.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/calendar_day_tile.dart';
import 'day_shift_sheet.dart';
import 'shift_types_screen.dart';

const String _restoreBrush = '__restore_template__';
const int _firstMonthYear = 2000;
const int _monthPageCount = 2400;
const Duration _monthSlideDuration = Duration(milliseconds: 420);
const double _monthPageHeight = 562;

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.onOpenRoster});

  final VoidCallback onOpenRoster;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _visibleMonth;
  late DateTime _selectedDate;
  late DateTime _now;
  Timer? _ticker;
  AppController? _controller;
  bool _quickMode = false;
  String? _quickBrushId;
  PageController? _monthController;
  int _requestedPage = 0;
  bool _programmaticMonthScroll = false;

  DateTime _monthForPage(int page) =>
      DateTime(_firstMonthYear + page ~/ 12, page % 12 + 1);

  int _pageForMonth(DateTime month) =>
      ((month.year - _firstMonthYear) * 12 + month.month - 1).clamp(
        0,
        _monthPageCount - 1,
      );

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _visibleMonth = DateTime(_now.year, _now.month);
    _selectedDate = dateOnly(_now);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AppController controller = AppScope.of(context, listen: false);
    if (_controller != controller) {
      _controller = controller;
      _now = controller.now;
      _visibleMonth = DateTime(_now.year, _now.month);
      _selectedDate = dateOnly(_now);
      _requestedPage = _pageForMonth(_visibleMonth);
      _visibleMonth = _monthForPage(_requestedPage);
      _monthController?.dispose();
      _monthController = PageController(initialPage: _requestedPage);
    }
    _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _now = controller.now);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _monthController?.dispose();
    super.dispose();
  }

  void _moveMonth(int delta) {
    final int targetPage = (_requestedPage + delta).clamp(
      0,
      _monthPageCount - 1,
    );
    if (targetPage == _requestedPage) return;
    final DateTime target = _monthForPage(targetPage);
    final int day = math.min(
      _selectedDate.day,
      daysInMonth(target.year, target.month),
    );
    setState(() {
      _requestedPage = targetPage;
      _visibleMonth = target;
      _selectedDate = DateTime(target.year, target.month, day);
    });
    _animateMonthPage(targetPage);
  }

  void _animateMonthPage(int targetPage) {
    final PageController? controller = _monthController;
    if (controller == null || !controller.hasClients) return;
    _programmaticMonthScroll = true;
    controller
        .animateToPage(
          targetPage,
          duration: _monthSlideDuration,
          curve: Curves.easeOutCubic,
        )
        .whenComplete(() {
          if (!mounted || _monthController != controller) return;
          // A newer tap may have requested another page while this animation
          // was in flight. Only the newest destination owns the state.
          if (_requestedPage != targetPage) return;
          final int landed = (controller.page ?? targetPage.toDouble()).round();
          final DateTime landedMonth = _monthForPage(landed);
          _programmaticMonthScroll = false;
          if (landed != _requestedPage ||
              !isSameMonth(_visibleMonth, landedMonth)) {
            final int day = math.min(
              _selectedDate.day,
              daysInMonth(landedMonth.year, landedMonth.month),
            );
            setState(() {
              _requestedPage = landed;
              _visibleMonth = landedMonth;
              _selectedDate = DateTime(
                landedMonth.year,
                landedMonth.month,
                day,
              );
            });
          }
        });
  }

  void _onMonthPageChanged(int page) {
    if (!mounted) return;
    final DateTime month = _monthForPage(page);
    setState(() {
      _visibleMonth = month;
      if (_programmaticMonthScroll) return;
      // Manual swipes and mouse drags land here. Keep the chosen day number
      // when possible, clamping it for shorter months.
      _requestedPage = page;
      if (!isSameMonth(_selectedDate, month)) {
        final int day = math.min(
          _selectedDate.day,
          daysInMonth(month.year, month.month),
        );
        _selectedDate = DateTime(month.year, month.month, day);
      }
    });
  }

  void _goToday() {
    final DateTime today = dateOnly(_now);
    final int targetPage = _pageForMonth(today);
    if (targetPage == _requestedPage) {
      setState(() {
        _visibleMonth = DateTime(today.year, today.month);
        _selectedDate = today;
      });
      return;
    }
    setState(() {
      _requestedPage = targetPage;
      _visibleMonth = DateTime(today.year, today.month);
      _selectedDate = today;
    });
    _animateMonthPage(targetPage);
  }

  Future<void> _selectDate(
    AppController controller,
    DateTime date,
    DateTime pageMonth,
  ) async {
    final DateTime tapped = dateOnly(date);
    if (!isSameMonth(tapped, pageMonth)) {
      final DateTime targetMonth = DateTime(tapped.year, tapped.month);
      final int targetPage = _pageForMonth(targetMonth);
      setState(() {
        _requestedPage = targetPage;
        _visibleMonth = targetMonth;
        _selectedDate = tapped;
      });
      _animateMonthPage(targetPage);
      return;
    }
    setState(() {
      _selectedDate = tapped;
      _visibleMonth = pageMonth;
    });
    if (_quickMode) {
      await _paintDate(controller, tapped);
    } else {
      await _editDate(controller, tapped);
    }
  }

  void _showEditFeedback(
    AppController controller,
    DateTime date, {
    required bool hadOverride,
    required String? previousId,
    required String label,
  }) {
    if (!mounted) return;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          // Keep the quick brush palette uncovered while painting several days.
          margin: EdgeInsets.fromLTRB(16, 0, 16, _quickMode ? 124 : 16),
          content: Text('${date.month}月${date.day}日 · $label'),
          action: SnackBarAction(
            label: '撤销',
            onPressed: () async {
              if (hadOverride) {
                await controller.setOverride(date, previousId);
              } else {
                await controller.restoreToTemplate(date);
              }
            },
          ),
        ),
      );
  }

  void _toggleQuickMode(AppData data) {
    setState(() {
      _quickMode = !_quickMode;
      if (_quickMode) {
        final bool valid =
            _quickBrushId == _restoreBrush
                ? data.hasActiveSchedule
                : data.shiftById(_quickBrushId) != null;
        if (!valid) {
          _quickBrushId =
              data.workingShifts.isNotEmpty
                  ? data.workingShifts.first.id
                  : (data.shifts.isNotEmpty ? data.shifts.first.id : null);
        }
        final DateTime selectedMonth = DateTime(
          _selectedDate.year,
          _selectedDate.month,
        );
        final int selectedPage = _pageForMonth(selectedMonth);
        _requestedPage = selectedPage;
        _visibleMonth = _monthForPage(selectedPage);
        final PageController? monthController = _monthController;
        if (monthController != null && monthController.hasClients) {
          _programmaticMonthScroll = false;
          monthController.jumpToPage(selectedPage);
        }
      }
    });
  }

  Future<void> _paintDate(AppController controller, DateTime date) async {
    final String? brush = _quickBrushId;
    if (brush == null) return;
    final AppData before = controller.data;
    final String key = dateKey(date);
    final bool hadOverride = before.overrides.containsKey(key);
    final String? previousId = before.overrides[key];
    if (brush == _restoreBrush) {
      if (!hadOverride) return;
      await controller.restoreToTemplate(date);
      _showEditFeedback(
        controller,
        date,
        hadOverride: true,
        previousId: previousId,
        label: '已恢复模板排班',
      );
      return;
    }
    final ShiftType? shift = before.shiftById(brush);
    if (shift == null) return;
    if (ScheduleEngine.effectiveShiftId(before, date) == brush) return;
    await controller.setOverride(date, brush);
    _showEditFeedback(
      controller,
      date,
      hadOverride: hadOverride,
      previousId: previousId,
      label: '已铺 ${shift.name}',
    );
  }

  Future<void> _editDate(AppController controller, DateTime date) async {
    final AppData before = controller.data;
    final String key = dateKey(date);
    final bool hadOverride = before.overrides.containsKey(key);
    final String? previousId = before.overrides[key];
    final DayEditResult? result = await showDayShiftSheet(
      context,
      controller,
      date,
    );
    if (result == null || !mounted) return;
    if (result.restore) {
      await controller.restoreToTemplate(date);
    } else {
      await controller.setOverride(date, result.shiftId);
    }
    if (!mounted) return;
    final String label =
        result.restore
            ? '已恢复模板排班'
            : result.shiftId == null
            ? '已清空 ${date.month}月${date.day}日 的班次'
            : '已改为 ${before.shiftById(result.shiftId)?.name ?? '新班次'}';
    _showEditFeedback(
      controller,
      date,
      hadOverride: hadOverride,
      previousId: previousId,
      label: label,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppController controller = AppScope.of(context);
    final AppData data = controller.data;
    final DutySnapshot duty = ScheduleEngine.nextShift(data, _now);
    final String? brushId =
        _quickBrushId == _restoreBrush || data.shiftById(_quickBrushId) != null
            ? _quickBrushId
            : null;
    final PageController? monthController = _monthController;

    return Column(
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Expanded(child: AppLogo(size: 35)),
                    _TodayChip(now: _now),
                  ],
                ),
                const SizedBox(height: 18),
                if (!data.hasActiveSchedule && data.overrides.isEmpty)
                  _WelcomeHero(onOpenRoster: widget.onOpenRoster)
                else
                  _DutyHero(snapshot: duty, onOpenRoster: widget.onOpenRoster),
                const SizedBox(height: 24),
                SizedBox(
                  height: _monthPageHeight,
                  child:
                      monthController == null
                          ? const SizedBox.shrink()
                          : ScrollConfiguration(
                            // PageView normally ignores mouse drags on desktop
                            // and web. Enable them so the browser preview gets
                            // the same direct, follow-the-pointer feel as touch.
                            behavior: ScrollConfiguration.of(context).copyWith(
                              dragDevices: const <PointerDeviceKind>{
                                PointerDeviceKind.touch,
                                PointerDeviceKind.mouse,
                                PointerDeviceKind.stylus,
                                PointerDeviceKind.invertedStylus,
                                PointerDeviceKind.trackpad,
                              },
                            ),
                            child: PageView.builder(
                              key: const ValueKey<String>('month-pager'),
                              controller: monthController,
                              itemCount: _monthPageCount,
                              physics: const PageScrollPhysics(
                                parent: ClampingScrollPhysics(),
                              ),
                              onPageChanged: _onMonthPageChanged,
                              itemBuilder: (
                                BuildContext context,
                                int pageIndex,
                              ) {
                                final DateTime pageMonth = _monthForPage(
                                  pageIndex,
                                );
                                return _MonthPage(
                                  data: data,
                                  month: pageMonth,
                                  selectedDate: _selectedDate,
                                  today: dateOnly(_now),
                                  quickMode: _quickMode,
                                  onToggleQuick: () => _toggleQuickMode(data),
                                  onPrevious: () => _moveMonth(-1),
                                  onNext: () => _moveMonth(1),
                                  onToday: _goToday,
                                  onSelect: (DateTime date) {
                                    _selectDate(controller, date, pageMonth);
                                  },
                                );
                              },
                            ),
                          ),
                ),
                const SizedBox(height: 8),
                _SelectedDayCard(
                  data: data,
                  date: _selectedDate,
                  today: dateOnly(_now),
                  onEdit: () => _editDate(controller, _selectedDate),
                ),
                const SizedBox(height: 12),
                _AlmanacCard(date: _selectedDate),
              ],
            ),
          ),
        ),
        if (_quickMode)
          _QuickPaintBar(
            data: data,
            brushId: brushId,
            onBrushSelected: (String id) {
              setState(() => _quickBrushId = id);
            },
            onDone: () => setState(() => _quickMode = false),
            onOpenRoster: () {
              setState(() => _quickMode = false);
              widget.onOpenRoster();
            },
            onManageShifts: () {
              Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (BuildContext context) => const ShiftTypesScreen(),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _MonthPage extends StatelessWidget {
  const _MonthPage({
    required this.data,
    required this.month,
    required this.selectedDate,
    required this.today,
    required this.quickMode,
    required this.onToggleQuick,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
    required this.onSelect,
  });

  final AppData data;
  final DateTime month;
  final DateTime selectedDate;
  final DateTime today;
  final bool quickMode;
  final VoidCallback onToggleQuick;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final PeriodStats stats = StatisticsEngine.forMonth(
      data,
      month.year,
      month.month,
    );
    return Column(
      key: ValueKey<String>(
        'month-view-${month.year}-${twoDigits(month.month)}',
      ),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _MonthHeading(
          month: month,
          workDays: stats.workDayCount,
          workMinutes: stats.workMinutes,
          isCurrentMonth: isSameMonth(month, today),
          quickMode: quickMode,
          onToggleQuick: onToggleQuick,
          onPrevious: onPrevious,
          onNext: onNext,
          onToday: onToday,
        ),
        const SizedBox(height: 15),
        const _WeekdayHeader(),
        const SizedBox(height: 7),
        _MonthGrid(
          data: data,
          visibleMonth: month,
          selectedDate: selectedDate,
          today: today,
          onSelect: onSelect,
        ),
        const SizedBox(height: 12),
        _ShiftLegend(shifts: data.shifts),
      ],
    );
  }
}

class _QuickPaintBar extends StatelessWidget {
  const _QuickPaintBar({
    required this.data,
    required this.brushId,
    required this.onBrushSelected,
    required this.onDone,
    required this.onOpenRoster,
    required this.onManageShifts,
  });

  final AppData data;
  final String? brushId;
  final ValueChanged<String> onBrushSelected;
  final VoidCallback onDone;
  final VoidCallback onOpenRoster;
  final VoidCallback onManageShifts;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      key: const ValueKey<String>('quick-paint-bar'),
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 11),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Color(0x16233B32),
            blurRadius: 18,
            offset: Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              const IconOrb(
                icon: Icons.brush_rounded,
                color: AppColors.terraSoft,
                iconColor: AppColors.danger,
                size: 32,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '快速排班中',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '点日期，直接铺上选中的班次；只改当天。',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                key: const ValueKey<String>('quick-mode-done'),
                onPressed: onDone,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 34),
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('完成'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              children: <Widget>[
                ...data.shifts.map((ShiftType shift) {
                  final bool selected = brushId == shift.id;
                  void select() => onBrushSelected(shift.id);
                  return Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: Semantics(
                      button: true,
                      selected: selected,
                      label: shift.name,
                      onTap: select,
                      child: ExcludeSemantics(
                        child: Material(
                          color:
                              selected
                                  ? shiftSoftBackground(shift.colorValue)
                                  : AppColors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color:
                                  selected
                                      ? Color(shift.colorValue)
                                      : AppColors.divider,
                              width: selected ? 1.8 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            key: ValueKey<String>('quick-brush-${shift.id}'),
                            onTap: select,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 6,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  ShiftGlyph(
                                    shift: shift,
                                    size: 28,
                                    radius: 9,
                                    fontSize: 12,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    shift.name,
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  if (selected) ...<Widget>[
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.check_rounded,
                                      size: 14,
                                      color: Color(shift.colorValue),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                if (data.hasActiveSchedule) ...<Widget>[
                  _QuickToolChip(
                    key: const ValueKey<String>('quick-brush-restore'),
                    icon: Icons.restore_rounded,
                    label: '模板原班',
                    selected: brushId == _restoreBrush,
                    onTap: () => onBrushSelected(_restoreBrush),
                  ),
                ],
                Container(
                  width: 1,
                  height: 24,
                  margin: const EdgeInsets.only(left: 3, right: 10),
                  color: AppColors.divider,
                ),
                _QuickToolChip(
                  key: const ValueKey<String>('quick-action-roster'),
                  icon: Icons.event_repeat_rounded,
                  label: '轮换模板',
                  onTap: onOpenRoster,
                ),
                _QuickToolChip(
                  key: const ValueKey<String>('quick-action-shifts'),
                  icon: Icons.add_rounded,
                  label: '新班次',
                  onTap: onManageShifts,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickToolChip extends StatelessWidget {
  const _QuickToolChip({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        onTap: onTap,
        child: ExcludeSemantics(
          child: Material(
            color:
                selected
                    ? AppColors.sage
                    : AppColors.paperDeep.withValues(alpha: 0.42),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: selected ? AppColors.forest : Colors.transparent,
                width: 1.5,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      icon,
                      size: 17,
                      color: selected ? AppColors.forest : AppColors.inkSoft,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      label,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontSize: 12.5,
                        color: selected ? AppColors.forest : AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TodayChip extends StatelessWidget {
  const _TodayChip({required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.terra,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${now.month}月${now.day}日 · ${shiftDayLabel(now.weekday)}',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeHero extends StatelessWidget {
  const _WelcomeHero({required this.onOpenRoster});

  final VoidCallback onOpenRoster;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF24584C), AppColors.forestDark],
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x30204C41),
            blurRadius: 28,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          children: <Widget>[
            const Positioned.fill(
              child: CustomPaint(painter: _HeroDecorPainter()),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.11),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '你的第一张轮班表',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: AppColors.white,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      const Spacer(),
                      const BrandMark(size: 48, light: true),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Text(
                    '把日子，排成\n自己喜欢的节奏。',
                    style: theme.textTheme.headlineLarge?.copyWith(
                      color: AppColors.white,
                      fontSize: 29,
                      height: 1.22,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    '选一套模板和开始日期，日历会自动铺好班次；临时改班也只需点一下。',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.white.withValues(alpha: 0.74),
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    key: const ValueKey<String>('empty-start-button'),
                    onPressed: onOpenRoster,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.amber,
                      foregroundColor: AppColors.ink,
                      minimumSize: const Size(0, 48),
                    ),
                    icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                    label: const Text('去排一套轮班'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DutyHero extends StatelessWidget {
  const _DutyHero({required this.snapshot, required this.onOpenRoster});

  final DutySnapshot snapshot;
  final VoidCallback onOpenRoster;

  String _formatCountdown(Duration duration) {
    final int days = duration.inDays;
    final int hours = duration.inHours % 24;
    final int minutes = duration.inMinutes % 60;
    final int seconds = duration.inSeconds % 60;
    final String clock =
        '${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}';
    return days > 0 ? '$days天 $clock' : clock;
  }

  String _targetDateLabel(DateTime date) {
    final int offset = calendarDaysBetween(snapshot.today, date);
    if (offset == 0) return '今天';
    if (offset == 1) return '明天';
    if (offset == 2) return '后天';
    return '${date.month}月${date.day}日 · ${shiftDayLabel(date.weekday)}';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final DutyPhase phase = snapshot.phase;
    final bool working = snapshot.isWorking;
    final ShiftType? target =
        working ? snapshot.activeShift : snapshot.nextShift;
    final DateTime? targetDay = working ? snapshot.activeDay : snapshot.nextDay;
    final bool resting = phase == DutyPhase.restingToday;
    final String status;
    final String countdownCaption;
    switch (phase) {
      case DutyPhase.working:
        status = '正在当班';
        countdownCaption = '距下班';
      case DutyPhase.upcomingToday:
        status = resting ? '今天休息' : '今天有班';
        countdownCaption = '距上班';
      case DutyPhase.restingToday:
        status = '今天休息';
        countdownCaption = target == null ? '暂无后续班次' : '距下一班';
      case DutyPhase.betweenShifts:
        status = '今日已下班';
        countdownCaption = '距下一班';
      case DutyPhase.unscheduled:
        status = snapshot.nextShift != null ? '排班尚未开始' : '还没有班表';
        countdownCaption = snapshot.nextShift != null ? '距首班' : '距上班';
    }

    final String countdown =
        target == null ? '休息中' : _formatCountdown(snapshot.countdown);
    final bool longCountdown = snapshot.countdown.inDays > 0;
    final String shiftContext =
        target == null
            ? '当前没有更晚的班次'
            : '${_targetDateLabel(targetDay!)} · ${target.name} ${target.timeRange}';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF24584C), AppColors.forestDark],
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x32204C41),
            blurRadius: 28,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          children: <Widget>[
            const Positioned.fill(
              child: CustomPaint(painter: _HeroDecorPainter()),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.11),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color:
                                    working ? AppColors.terra : AppColors.amber,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              status,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: AppColors.white,
                                letterSpacing: 0.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      if (resting)
                        const _RestDoodle()
                      else
                        TextButton.icon(
                          onPressed: onOpenRoster,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.white.withValues(
                              alpha: 0.8,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            minimumSize: const Size(0, 32),
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.tune_rounded, size: 15),
                          label: const Text(
                            '看轮班',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    countdownCaption,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.white.withValues(alpha: 0.68),
                      letterSpacing: 0.7,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 1),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      countdown,
                      key: const ValueKey<String>('duty-countdown'),
                      style: tabularStyle(
                        theme.textTheme.displayMedium,
                      ).copyWith(
                        color: AppColors.white,
                        fontSize: longCountdown || target == null ? 32 : 42,
                        letterSpacing: longCountdown ? -0.6 : 0.4,
                        fontWeight: FontWeight.w700,
                        height: 1.22,
                      ),
                    ),
                  ),
                  if (working) ...<Widget>[
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: snapshot.remainingPercent / 100,
                        minHeight: 5,
                        backgroundColor: Colors.white.withValues(alpha: 0.12),
                        color: AppColors.amber,
                      ),
                    ),
                  ],
                  const SizedBox(height: 13),
                  Container(
                    padding: const EdgeInsets.fromLTRB(10, 9, 12, 9),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.075),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: <Widget>[
                        if (target != null) ...<Widget>[
                          ShiftGlyph(shift: target, size: 36),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                target == null ? '给自己留一点空白' : target.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: AppColors.white,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                shiftContext,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.white.withValues(
                                    alpha: 0.67,
                                  ),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (working && target != null)
                          Text(
                            '至 ${formatClockMinute(target.endMinute)}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppColors.amber,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RestDoodle extends StatelessWidget {
  const _RestDoodle();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const Icon(Icons.wb_sunny_outlined, size: 18, color: AppColors.amber),
        const SizedBox(width: 5),
        Text(
          '慢下来，也很好',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.white.withValues(alpha: 0.7),
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }
}

class _HeroDecorPainter extends CustomPainter {
  const _HeroDecorPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint line =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withValues(alpha: 0.075);
    canvas.drawCircle(
      Offset(size.width * 0.91, size.height * 0.04),
      size.width * 0.35,
      line,
    );
    canvas.drawCircle(
      Offset(size.width * 0.91, size.height * 0.04),
      size.width * 0.49,
      line,
    );
    canvas.drawCircle(
      Offset(size.width * 0.04, size.height * 0.98),
      size.width * 0.26,
      line,
    );
    final Paint sun = Paint()..color = AppColors.amber.withValues(alpha: 0.62);
    canvas.drawCircle(Offset(size.width * 0.82, size.height * 0.28), 4.5, sun);
    final Paint dots = Paint()..color = Colors.white.withValues(alpha: 0.12);
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 4; col++) {
        canvas.drawCircle(
          Offset(size.width - 28 - col * 11, 64 + row * 11),
          1.35,
          dots,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HeroDecorPainter oldDelegate) => false;
}

class _MonthHeading extends StatelessWidget {
  const _MonthHeading({
    required this.month,
    required this.workDays,
    required this.workMinutes,
    required this.isCurrentMonth,
    required this.quickMode,
    required this.onToggleQuick,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final DateTime month;
  final int workDays;
  final int workMinutes;
  final bool isCurrentMonth;
  final bool quickMode;
  final VoidCallback onToggleQuick;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String summary =
        workDays == 0
            ? '这个月还是一张白纸'
            : '$workDays 个工作日 · ${formatHours(workMinutes)}';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '${month.year}年 ${month.month}月',
                  style: theme.textTheme.headlineMedium?.copyWith(fontSize: 25),
                ),
              ),
              const SizedBox(height: 3),
              Row(
                children: <Widget>[
                  Flexible(
                    child: Text(
                      summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ),
                  if (!isCurrentMonth) ...<Widget>[
                    const SizedBox(width: 6),
                    Semantics(
                      key: ValueKey<String>(
                        'go-today-${month.year}-${month.month}',
                      ),
                      button: true,
                      label: '回到今天',
                      child: GestureDetector(
                        onTap: onToday,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.terraSoft,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '回到今天',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppColors.danger,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        _QuickModeButton(active: quickMode, onTap: onToggleQuick),
        const SizedBox(width: 7),
        _RoundArrowButton(
          icon: Icons.chevron_left_rounded,
          tooltip: '上个月',
          onTap: onPrevious,
        ),
        const SizedBox(width: 7),
        _RoundArrowButton(
          icon: Icons.chevron_right_rounded,
          tooltip: '下个月',
          onTap: onNext,
        ),
      ],
    );
  }
}

class _QuickModeButton extends StatelessWidget {
  const _QuickModeButton({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String label = active ? '完成快速排班' : '快速排班';
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Tooltip(
          message: label,
          child: Material(
            key: const ValueKey<String>('quick-mode-toggle'),
            color: active ? AppColors.terra : AppColors.surface,
            shape: const CircleBorder(
              side: BorderSide(color: Color(0x11000000)),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                width: 38,
                height: 38,
                child: Icon(
                  active ? Icons.check_rounded : Icons.brush_rounded,
                  size: 20,
                  color: active ? AppColors.white : AppColors.forest,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundArrowButton extends StatelessWidget {
  const _RoundArrowButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          color: AppColors.surface,
          shape: const CircleBorder(side: BorderSide(color: Color(0x11000000))),
          clipBehavior: Clip.antiAlias,
          child: IconButton(
            tooltip: tooltip,
            onPressed: onTap,
            constraints: const BoxConstraints.tightFor(width: 38, height: 38),
            padding: EdgeInsets.zero,
            icon: Icon(icon, size: 23),
          ),
        ),
      ),
    );
  }
}

class _WeekdayHeader extends StatelessWidget {
  const _WeekdayHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List<Widget>.generate(7, (int index) {
        final bool weekend = index >= 5;
        return Expanded(
          child: Center(
            child: Text(
              const <String>['一', '二', '三', '四', '五', '六', '日'][index],
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: weekend ? AppColors.terra : AppColors.inkSoft,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.data,
    required this.visibleMonth,
    required this.selectedDate,
    required this.today,
    required this.onSelect,
  });

  final AppData data;
  final DateTime visibleMonth;
  final DateTime selectedDate;
  final DateTime today;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final int leading =
        DateTime(visibleMonth.year, visibleMonth.month, 1).weekday - 1;
    // Always render six weeks so every page has identical geometry while
    // swiping; this avoids height jumps between five- and six-week months.
    const int cellCount = 42;
    final List<Widget> cells = <Widget>[];
    for (var index = 0; index < cellCount; index++) {
      final DateTime date = DateTime(
        visibleMonth.year,
        visibleMonth.month,
        1 + index - leading,
      );
      final bool inMonth = date.month == visibleMonth.month;
      cells.add(
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(2.6),
            child: CalendarDayTile(
              date: date,
              shift: inMonth ? ScheduleEngine.shiftFor(data, date) : null,
              inMonth: inMonth,
              isToday: isSameDate(date, today),
              isSelected: isSameDate(date, selectedDate),
              onTap: () => onSelect(date),
            ),
          ),
        ),
      );
    }
    return Column(
      children: List<Widget>.generate(cellCount ~/ 7, (int row) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: cells.sublist(row * 7, row * 7 + 7),
        );
      }),
    );
  }
}

class _ShiftLegend extends StatelessWidget {
  const _ShiftLegend({required this.shifts});

  final List<ShiftType> shifts;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: shifts
            .asMap()
            .entries
            .map((MapEntry<int, ShiftType> entry) {
              return Padding(
                padding: EdgeInsets.only(
                  right: entry.key == shifts.length - 1 ? 0 : 15,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 12,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Color(entry.value.colorValue),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      entry.value.name,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.inkSoft,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            })
            .toList(growable: false),
      ),
    );
  }
}

class _SelectedDayCard extends StatelessWidget {
  const _SelectedDayCard({
    required this.data,
    required this.date,
    required this.today,
    required this.onEdit,
  });

  final AppData data;
  final DateTime date;
  final DateTime today;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ShiftType? shift = ScheduleEngine.shiftFor(data, date);
    final bool overridden = ScheduleEngine.hasOverride(data, date);
    final bool isToday = isSameDate(date, today);
    final String dateLabel =
        '${isToday ? '今天 · ' : ''}${date.month}月${date.day}日 ${shiftDayLabel(date.weekday)}';
    final String subtitle;
    if (shift == null) {
      subtitle = '这一天还没有安排';
    } else if (shift.isOff) {
      subtitle = isToday ? '休息日，今天慢下来' : '休息日，不计入工时';
    } else {
      subtitle =
          '${shift.timeRange} · 计入 ${formatMinutesAsClock(shift.workMinutes)}';
    }

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
      child: Row(
        children: <Widget>[
          if (shift != null)
            ShiftGlyph(shift: shift, size: 46)
          else
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.paperDeep.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.calendar_today_rounded,
                size: 20,
                color: AppColors.inkFaint,
              ),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        dateLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.inkSoft,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    if (overridden) ...<Widget>[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.terraSoft,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '单日调整',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: AppColors.danger,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  shift?.name ?? '未排班',
                  key: const ValueKey<String>('selected-shift-name'),
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonalIcon(
            key: const ValueKey<String>('edit-selected-day'),
            onPressed: onEdit,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.sage,
              foregroundColor: AppColors.forest,
              minimumSize: const Size(0, 42),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            icon: const Icon(Icons.edit_rounded, size: 15),
            label: const Text(
              '改班',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlmanacCard extends StatelessWidget {
  const _AlmanacCard({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ChineseDayInfo info = ChineseAlmanac.forDate(date);
    final bool lucky = info.tianShenLuck == '吉';
    final bool hasArrangement = info.isOfficialHoliday || info.isMakeupWorkday;
    final Color arrangementBg =
        info.isMakeupWorkday ? const Color(0xFFF1DFB8) : AppColors.terraSoft;
    final Color arrangementFg =
        info.isMakeupWorkday ? const Color(0xFF755414) : AppColors.danger;

    return AppCard(
      key: const ValueKey<String>('day-almanac-card'),
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const IconOrb(
                icon: Icons.menu_book_rounded,
                color: AppColors.terraSoft,
                iconColor: AppColors.danger,
                size: 36,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '当日黄历',
                      key: const ValueKey<String>('almanac-title'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${date.month}月${date.day}日 ${shiftDayLabel(date.weekday)} · 农历${info.lunarMonthDay}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10.8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                key: const ValueKey<String>('almanac-luck'),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color:
                      lucky
                          ? AppColors.sage
                          : AppColors.paperDeep.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${info.tianShenType} · ${info.tianShenLuck}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: lucky ? AppColors.forest : AppColors.inkSoft,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
            decoration: BoxDecoration(
              color: AppColors.paper.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0x0D233B32)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        info.lunarMonthDay,
                        key: const ValueKey<String>('almanac-lunar-date'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontSize: 24,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    if (hasArrangement) ...<Widget>[
                      const SizedBox(width: 8),
                      Container(
                        key: const ValueKey<String>('almanac-holiday'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: arrangementBg,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${info.officialHolidayName ?? '法定节假日'} · ${info.isMakeupWorkday ? '调休上班' : '法定节假日'}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: arrangementFg,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${info.yearGanZhi}年 · ${info.monthGanZhi}月 · ${info.dayGanZhi}日',
                  key: const ValueKey<String>('almanac-ganzhi'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '生肖属${info.yearZodiac} · 日冲${info.dayZodiac} · 纳音${info.dayNaYin}',
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.8),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _AlmanacList(
            label: '宜',
            items: info.yi,
            foreground: AppColors.forest,
            background: AppColors.sage,
            textKey: const ValueKey<String>('almanac-yi'),
          ),
          const SizedBox(height: 8),
          _AlmanacList(
            label: '忌',
            items: info.ji,
            foreground: AppColors.danger,
            background: AppColors.terraSoft,
            textKey: const ValueKey<String>('almanac-ji'),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: <Widget>[
              _AlmanacTag(
                label: '值神',
                value: '${info.tianShen} · ${info.tianShenType}',
              ),
              _AlmanacTag(label: '建除', value: '${info.zhiXing}日'),
              _AlmanacTag(label: '冲煞', value: '冲${info.chong} · 煞${info.sha}'),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Padding(
                padding: EdgeInsets.only(top: 1.5),
                child: Icon(
                  Icons.info_outline_rounded,
                  size: 13,
                  color: AppColors.inkFaint,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  info.officialDataAvailable
                      ? '历法来源：开源 lunar 1.8.0；法定节假日与调休内置至 2027 年，黄历仅供民俗文化参考。'
                      : '历法来源：开源 lunar 1.8.0；${date.year} 年节假日安排尚未随库更新，黄历仅供民俗文化参考。',
                  key: const ValueKey<String>('almanac-note'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.inkFaint,
                    fontSize: 10,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AlmanacList extends StatelessWidget {
  const _AlmanacList({
    required this.label,
    required this.items,
    required this.foreground,
    required this.background,
    required this.textKey,
  });

  final String label;
  final List<String> items;
  final Color foreground;
  final Color background;
  final Key textKey;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 30,
          height: 25,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 12,
              height: 1,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 1.5),
            child: Text(
              items.isEmpty ? '—' : items.join(' · '),
              key: textKey,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.ink,
                fontSize: 12,
                height: 1.55,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AlmanacTag extends StatelessWidget {
  const _AlmanacTag({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final TextStyle? base = Theme.of(context).textTheme.bodySmall;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.paperDeep.withValues(alpha: 0.38),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0x0D233B32)),
      ),
      child: RichText(
        text: TextSpan(
          style: base?.copyWith(
            fontSize: 10.3,
            height: 1.25,
            color: AppColors.ink,
            fontWeight: FontWeight.w600,
          ),
          children: <InlineSpan>[
            TextSpan(
              text: '$label ',
              style: const TextStyle(color: AppColors.inkFaint),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}
