import 'package:flutter/material.dart';

import '../domain/chinese_almanac.dart';
import '../theme/app_theme.dart';

/// The calendar's main card: today's almanac in a warm, editorial layout.
///
/// Keeping it separate from the selected-day [AlmanacCard] lets the top card
/// stay focused on today while the detail below follows the chosen date.
class AlmanacHero extends StatelessWidget {
  const AlmanacHero({
    super.key,
    required this.date,
    required this.hasActiveSchedule,
    required this.onOpenRoster,
  });

  final DateTime date;
  final bool hasActiveSchedule;
  final VoidCallback onOpenRoster;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ChineseDayInfo info = ChineseAlmanac.forDate(date);
    final String? badge =
        info.officialHolidayName ??
        info.solarTerm ??
        info.festival ??
        info.otherFestival;
    final String auspicious =
        info.yi.isEmpty ? '诸事顺遂' : info.yi.take(4).join('  ');
    final String avoid = info.ji.isEmpty ? '心平气和' : info.ji.take(4).join('  ');

    return Container(
      key: const ValueKey<String>('today-almanac-hero'),
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF285F52), Color(0xFF173E36)],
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
              child: CustomPaint(painter: _AlmanacHeroPainter()),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.11),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.auto_awesome_rounded,
                              size: 13,
                              color: AppColors.amber,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '今日黄历',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: AppColors.white,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '值神 ${info.tianShen} · ${info.tianShenLuck}',
                        key: const ValueKey<String>('today-almanac-tianshen'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.white.withValues(alpha: 0.7),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      info.lunarMonthDay,
                                      key: const ValueKey<String>(
                                        'today-lunar-date',
                                      ),
                                      maxLines: 1,
                                      style: theme.textTheme.headlineMedium
                                          ?.copyWith(
                                            color: AppColors.white,
                                            fontSize: 31,
                                            height: 1.1,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.5,
                                          ),
                                    ),
                                  ),
                                ),
                                if (badge != null) ...<Widget>[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.amber.withValues(
                                        alpha: 0.18,
                                      ),
                                      borderRadius: BorderRadius.circular(99),
                                      border: Border.all(
                                        color: AppColors.amber.withValues(
                                          alpha: 0.32,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      badge,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: const Color(0xFFFFD889),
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
                              key: const ValueKey<String>('today-ganzhi'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.white.withValues(alpha: 0.72),
                                fontSize: 11.3,
                                letterSpacing: 0.15,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        key: const ValueKey<String>('today-day-seal'),
                        width: 54,
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        decoration: BoxDecoration(
                          color: AppColors.amber.withValues(alpha: 0.11),
                          borderRadius: BorderRadius.circular(17),
                          border: Border.all(
                            color: AppColors.amber.withValues(alpha: 0.34),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              info.dayGanZhi.split('').join('\n'),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: const Color(0xFFFFD889),
                                fontSize: 19,
                                height: 1.08,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '日柱',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.white.withValues(alpha: 0.54),
                                fontSize: 8.5,
                                height: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  _AlmanacHeroLine(
                    label: '宜',
                    text: auspicious,
                    labelColor: const Color(0xFFD7EFE1),
                    labelBackground: const Color(0xFF3B816F),
                    textKey: const ValueKey<String>('today-almanac-yi'),
                  ),
                  const SizedBox(height: 6),
                  _AlmanacHeroLine(
                    label: '忌',
                    text: avoid,
                    labelColor: const Color(0xFFFFE0D6),
                    labelBackground: const Color(0xFF9C5443),
                    textKey: const ValueKey<String>('today-almanac-ji'),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.only(top: 9),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: Colors.white.withValues(alpha: 0.09),
                        ),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            '建除 ${info.zhiXing}日',
                            key: const ValueKey<String>(
                              'today-almanac-zhixing',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.white.withValues(alpha: 0.64),
                              fontSize: 10.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '冲${info.chong} · 煞${info.sha}',
                            key: const ValueKey<String>(
                              'today-almanac-chongsha',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.white.withValues(alpha: 0.64),
                              fontSize: 10.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!hasActiveSchedule) ...<Widget>[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const ValueKey<String>('empty-start-button'),
                        onPressed: onOpenRoster,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.amber,
                          foregroundColor: AppColors.ink,
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          textStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                        label: const Text('还没有排班 · 去排一套轮班'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlmanacHeroLine extends StatelessWidget {
  const _AlmanacHeroLine({
    required this.label,
    required this.text,
    required this.labelColor,
    required this.labelBackground,
    required this.textKey,
  });

  final String label;
  final String text;
  final Color labelColor;
  final Color labelBackground;
  final Key textKey;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 27,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: labelBackground,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: labelColor,
              fontSize: 12.5,
              height: 1.05,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            key: textKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.white.withValues(alpha: 0.9),
              fontSize: 12,
              height: 1.35,
              letterSpacing: 0.1,
            ),
          ),
        ),
      ],
    );
  }
}

class _AlmanacHeroPainter extends CustomPainter {
  const _AlmanacHeroPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint line =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.15
          ..color = Colors.white.withValues(alpha: 0.065);
    canvas.drawCircle(
      Offset(size.width * 1.01, size.height * 0.04),
      size.width * 0.42,
      line,
    );
    canvas.drawCircle(
      Offset(size.width * 1.01, size.height * 0.04),
      size.width * 0.58,
      line,
    );
    canvas.drawCircle(
      Offset(size.width * 0.02, size.height * 0.98),
      size.width * 0.25,
      line,
    );
    final Paint gold = Paint()..color = AppColors.amber.withValues(alpha: 0.65);
    canvas.drawCircle(Offset(size.width * 0.88, size.height * 0.19), 4.2, gold);
    final Paint dots = Paint()..color = Colors.white.withValues(alpha: 0.1);
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 4; col++) {
        canvas.drawCircle(
          Offset(size.width - 28 - col * 10, 43 + row * 10),
          1.2,
          dots,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AlmanacHeroPainter oldDelegate) => false;
}
