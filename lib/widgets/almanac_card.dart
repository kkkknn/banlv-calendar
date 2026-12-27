import 'package:flutter/material.dart';

import '../domain/chinese_almanac.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import 'common.dart';

/// Selected-day almanac card shown beneath the calendar's shift summary.
class AlmanacCard extends StatelessWidget {
  const AlmanacCard({super.key, required this.date});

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
