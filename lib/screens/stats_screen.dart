import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../domain/statistics.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({
    super.key,
    required this.onOpenRoster,
    required this.onOpenSettings,
  });

  final VoidCallback onOpenRoster;
  final VoidCallback onOpenSettings;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late DateTime _month;
  AppController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AppController controller = AppScope.of(context, listen: false);
    if (_controller != controller) {
      _controller = controller;
      final DateTime now = controller.now;
      _month = DateTime(now.year, now.month);
    }
  }

  void _moveMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  @override
  Widget build(BuildContext context) {
    final AppController controller = AppScope.of(context);
    final AppData data = controller.data;
    final PeriodStats stats = StatisticsEngine.forMonth(
      data,
      _month.year,
      _month.month,
    );
    final DateTime now = controller.now;
    final bool currentMonth = isSameMonth(_month, now);
    final ThemeData theme = Theme.of(context);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const PageHeader(title: '统计', subtitle: '每一份投入，都有迹可循。'),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              _MonthStepButton(
                icon: Icons.chevron_left_rounded,
                tooltip: '上个月',
                onTap: () => _moveMonth(-1),
              ),
              Expanded(
                child: Column(
                  children: <Widget>[
                    Text(
                      '${_month.year}年 ${_month.month}月',
                      style: theme.textTheme.titleLarge,
                    ),
                    if (!currentMonth)
                      GestureDetector(
                        onTap:
                            () => setState(
                              () => _month = DateTime(now.year, now.month),
                            ),
                        child: Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            '回到本月',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppColors.danger,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              _MonthStepButton(
                icon: Icons.chevron_right_rounded,
                tooltip: '下个月',
                onTap: () => _moveMonth(1),
              ),
            ],
          ),
          const SizedBox(height: 15),
          _WorkHero(stats: stats),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: _MetricCard(
                    icon: Icons.nightlight_round,
                    accent: const Color(0xFF4053A0),
                    tint: const Color(0xFFE8EAF7),
                    label: '夜班',
                    value: '${stats.nightShiftCount}',
                    unit: '次',
                    caption:
                        stats.nightShiftCount == 0
                            ? '夜间时段累计 0 小时'
                            : '夜间时段累计 ${formatHours(stats.nightMinutes)}',
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: _MetricCard(
                    icon: Icons.more_time_rounded,
                    accent: AppColors.danger,
                    tint: AppColors.terraSoft,
                    label: '加班',
                    value: formatHours(stats.overtimeMinutes, withUnit: false),
                    unit: '小时',
                    caption:
                        '超出 ${formatHours(data.settings.standardDailyMinutes)}/日 的部分',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (stats.isEmpty)
            AppCard(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              child: EmptyState(
                icon: Icons.insights_rounded,
                title: currentMonth ? '这个月还没有可统计的班次' : '这个月没有工作班次',
                message:
                    currentMonth
                        ? '先排好轮班，工时、夜班和加班会自动汇总在这里。'
                        : '换个月份看看，或回日历调整单日安排。',
                action: OutlinedButton.icon(
                  onPressed: widget.onOpenRoster,
                  icon: const Icon(Icons.event_repeat_rounded, size: 18),
                  label: const Text('查看轮班模板'),
                ),
              ),
            )
          else ...<Widget>[
            AppCard(
              padding: const EdgeInsets.fromLTRB(17, 16, 17, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text('每日工时', style: theme.textTheme.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              '柱形颜色对应班次类型',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 14,
                            height: 2,
                            color: AppColors.terra,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '标准 ${formatHours(data.settings.standardDailyMinutes, withUnit: false)}h',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  SizedBox(
                    height: 186,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _WorkChartPainter(
                        days: stats.days,
                        year: _month.year,
                        month: _month.month,
                        standardMinutes: data.settings.standardDailyMinutes,
                        today: now,
                        textColor: AppColors.inkSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SectionHeading(title: '班次分布', caption: '按实际生效的班次汇总（含单日调整）'),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.fromLTRB(16, 7, 16, 9),
              child: Column(
                children: stats.byShift
                    .asMap()
                    .entries
                    .map((MapEntry<int, ShiftStat> entry) {
                      final ShiftStat item = entry.value;
                      final double ratio =
                          stats.workMinutes == 0
                              ? 0
                              : item.workMinutes / stats.workMinutes;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Column(
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                ShiftGlyph(
                                  shift: item.shift,
                                  size: 36,
                                  radius: 11,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        item.shift.name,
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${item.count} 个班 · 夜间 ${formatHours(item.nightMinutes)}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(fontSize: 10.5),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: <Widget>[
                                    Text(
                                      formatHours(item.workMinutes),
                                      style: tabularStyle(
                                        theme.textTheme.titleSmall,
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      '${(ratio * 100).round()}% 工时',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(fontSize: 10),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 5,
                                backgroundColor: AppColors.paperDeep.withValues(
                                  alpha: 0.55,
                                ),
                                color: Color(item.shift.colorValue),
                              ),
                            ),
                          ],
                        ),
                      );
                    })
                    .toList(growable: false),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 13, 10, 8),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: AppColors.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: AppColors.inkSoft,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '统计口径：按班次开始日期归入月份；实际工时 = 班次跨度 − 休息扣除；加班 = 单日工时超过 ${formatHours(data.settings.standardDailyMinutes)} 的部分；夜班次数按与夜间时段（${formatClockMinute(data.settings.nightStartMinute)}–${formatClockMinute(data.settings.nightEndMinute)}）重叠满 2 小时计。',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          height: 1.55,
                        ),
                      ),
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    key: const ValueKey<String>('stats-open-settings'),
                    onPressed: widget.onOpenSettings,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      minimumSize: const Size(0, 32),
                      textStyle: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    icon: const Icon(Icons.tune_rounded, size: 14),
                    label: const Text('调整统计口径'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthStepButton extends StatelessWidget {
  const _MonthStepButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(side: BorderSide(color: Color(0x11000000))),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        constraints: const BoxConstraints.tightFor(width: 40, height: 40),
        padding: EdgeInsets.zero,
        icon: Icon(icon, size: 24),
      ),
    );
  }
}

class _WorkHero extends StatelessWidget {
  const _WorkHero({required this.stats});

  final PeriodStats stats;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(21, 18, 21, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF24584C), AppColors.forestDark],
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x30204C41),
            blurRadius: 26,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            right: -24,
            top: -30,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.07),
                  width: 18,
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(
                    '本月实际工时',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.white.withValues(alpha: 0.7),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${stats.workDayCount} 个工作日',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatHours(stats.workMinutes, withUnit: false),
                        key: const ValueKey<String>('stats-work-hours'),
                        style: tabularStyle(
                          theme.textTheme.displayLarge,
                        ).copyWith(
                          color: AppColors.white,
                          fontSize: 48,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1.4,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '小时',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppColors.white.withValues(alpha: 0.76),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                stats.workDayCount == 0
                    ? '排好班后，这里会自动累计'
                    : '日均 ${formatHours(stats.averageWorkMinutes)} · 夜间累计 ${formatHours(stats.nightMinutes)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.white.withValues(alpha: 0.68),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.accent,
    required this.tint,
    required this.label,
    required this.value,
    required this.unit,
    required this.caption,
  });

  final IconData icon;
  final Color accent;
  final Color tint;
  final String label;
  final String value;
  final String unit;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 13),
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              IconOrb(icon: icon, color: tint, iconColor: accent, size: 34),
              const SizedBox(width: 8),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.inkSoft,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: <Widget>[
                Text(
                  value,
                  style: tabularStyle(
                    theme.textTheme.headlineLarge,
                  ).copyWith(fontSize: 28, fontWeight: FontWeight.w800),
                ),
                const SizedBox(width: 4),
                Text(
                  unit,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.inkSoft,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            caption,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 10.5,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkChartPainter extends CustomPainter {
  const _WorkChartPainter({
    required this.days,
    required this.year,
    required this.month,
    required this.standardMinutes,
    required this.today,
    required this.textColor,
  });

  final List<DayWork> days;
  final int year;
  final int month;
  final int standardMinutes;
  final DateTime today;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    const double leftPad = 30;
    const double rightPad = 3;
    const double topPad = 7;
    const double bottomPad = 23;
    final double chartW = size.width - leftPad - rightPad;
    final double chartH = size.height - topPad - bottomPad;
    final int totalDays = daysInMonth(year, month);
    final Map<int, DayWork> byDay = <int, DayWork>{
      for (final DayWork d in days) d.date.day: d,
    };
    final int maxWork = days.fold<int>(
      0,
      (int value, DayWork d) => math.max(value, d.workMinutes),
    );
    // Round the axis up to a friendly multiple of four hours. This also
    // makes twelve-hour shifts end exactly on the top gridline.
    final int requiredHours = (math.max(maxWork, standardMinutes) / 60).ceil();
    final int maxHours = ((requiredHours + 3) ~/ 4) * 4;

    final Paint gridPaint =
        Paint()
          ..color = AppColors.divider.withValues(alpha: 0.82)
          ..strokeWidth = 1;
    for (final int hours in <int>[0, maxHours ~/ 2, maxHours]) {
      final double y = topPad + chartH - (hours / maxHours) * chartH;
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(size.width - rightPad, y),
        gridPaint,
      );
      _drawText(
        canvas,
        '${hours}h',
        Offset(0, y - 6),
        const TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
          color: AppColors.inkFaint,
        ),
        maxWidth: leftPad - 4,
        align: TextAlign.right,
      );
    }

    // Standard-hours guideline.
    final Paint standardPaint =
        Paint()
          ..color = AppColors.terra.withValues(alpha: 0.8)
          ..strokeWidth = 1.2;
    final double standardY =
        topPad + chartH - (standardMinutes / (maxHours * 60)) * chartH;
    for (double x = leftPad; x < size.width - rightPad; x += 6) {
      canvas.drawLine(
        Offset(x, standardY),
        Offset(math.min(x + 3, size.width - rightPad), standardY),
        standardPaint,
      );
    }

    final double slot = chartW / totalDays;
    final double barWidth = math.max(3.5, math.min(10, slot * 0.62));
    for (var day = 1; day <= totalDays; day++) {
      final DayWork? work = byDay[day];
      final double centerX = leftPad + slot * (day - 0.5);
      if (work != null && work.workMinutes > 0) {
        final double barH = math.max(
          2.5,
          (work.workMinutes / (maxHours * 60)) * chartH,
        );
        final RRect bar = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            centerX - barWidth / 2,
            topPad + chartH - barH,
            barWidth,
            barH,
          ),
          const Radius.circular(3),
        );
        canvas.drawRRect(bar, Paint()..color = Color(work.shift.colorValue));
      }
      if (today.year == year && today.month == month && today.day == day) {
        canvas.drawCircle(
          Offset(centerX, topPad + chartH + 12),
          2.1,
          Paint()..color = AppColors.terra,
        );
      }
    }

    // Sparse x-axis labels so they never collide.
    final Set<int> labelDays = <int>{1, 8, 15, 22, totalDays};
    for (final int day in labelDays) {
      final double centerX = leftPad + slot * (day - 0.5);
      final bool isLast = day == totalDays;
      _drawText(
        canvas,
        '$day',
        Offset(isLast ? centerX - 7 : centerX - 12, size.height - 11),
        const TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
          color: AppColors.inkFaint,
        ),
        maxWidth: isLast ? 32 : 24,
        align: isLast ? TextAlign.right : TextAlign.center,
      );
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset,
    TextStyle style, {
    double? maxWidth,
    TextAlign align = TextAlign.left,
  }) {
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(color: style.color ?? textColor),
      ),
      textDirection: ui.TextDirection.ltr,
      textAlign: align,
      maxLines: 1,
    )..layout(maxWidth: maxWidth ?? double.infinity);
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _WorkChartPainter oldDelegate) {
    return oldDelegate.days != days ||
        oldDelegate.month != month ||
        oldDelegate.year != year ||
        oldDelegate.standardMinutes != standardMinutes ||
        !isSameDate(oldDelegate.today, today);
  }
}
