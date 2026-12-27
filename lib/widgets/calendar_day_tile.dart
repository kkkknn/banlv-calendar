import 'package:flutter/material.dart';

import '../domain/chinese_almanac.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

/// One neutral-paper day cell. Shift colours live only inside [CalendarDayTile]'s
/// small bottom chip; they never paint the cell background.
class CalendarDayTile extends StatelessWidget {
  const CalendarDayTile({
    super.key,
    required this.date,
    required this.shift,
    required this.inMonth,
    required this.isToday,
    required this.isSelected,
    this.hasMemo = false,
    required this.onTap,
  });

  final DateTime date;
  final ShiftType? shift;
  final bool inMonth;
  final bool isToday;
  final bool isSelected;
  final bool hasMemo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ChineseDayInfo info = ChineseAlmanac.forDate(date);
    final ShiftType? activeShift = shift;
    final bool hasShift = activeShift != null;
    final String keyDate = dateKey(date);
    final Color? badgeColor =
        info.isMakeupWorkday
            ? const Color(0xFFF1DFB8)
            : info.isOfficialHoliday
            ? AppColors.terraSoft
            : null;
    final Color badgeText =
        info.isMakeupWorkday ? const Color(0xFF755414) : AppColors.danger;
    final Color lunarColor =
        info.labelIsFestival
            ? AppColors.danger
            : info.labelIsSolarTerm
            ? AppColors.forest
            : AppColors.inkSoft;
    final Color dateColor =
        isToday
            ? AppColors.white
            : date.weekday >= 6
            ? AppColors.danger
            : AppColors.ink;
    final Color chipForeground = shiftForeground(
      activeShift?.colorValue ?? AppColors.ink.toARGB32(),
    );

    Widget tile = AnimatedContainer(
      key: ValueKey<String>('day-bg-$keyDate'),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      height: 68,
      padding: const EdgeInsets.fromLTRB(2, 5, 2, 5),
      decoration: BoxDecoration(
        // Constant neutral paper for every in-month day, regardless of shift.
        color:
            inMonth
                ? AppColors.surface.withValues(alpha: 0.76)
                : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              isSelected
                  ? AppColors.terra
                  : (inMonth ? const Color(0x14233B32) : Colors.transparent),
          width: isSelected ? 2.2 : 1,
        ),
        boxShadow:
            isSelected
                ? const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x1F8A4B37),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ]
                : null,
      ),
      child: Opacity(
        opacity: inMonth ? 1 : 0.38,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            SizedBox(
              height: 20,
              child: Row(
                children: <Widget>[
                  Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      Container(
                        width: 20,
                        height: 20,
                        alignment: Alignment.center,
                        decoration:
                            isToday
                                ? const BoxDecoration(
                                  color: AppColors.forest,
                                  shape: BoxShape.circle,
                                )
                                : null,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${date.day}',
                            key: ValueKey<String>('day-number-$keyDate'),
                            maxLines: 1,
                            style: tabularStyle(
                              const TextStyle(
                                fontSize: 13.5,
                                height: 1.12,
                                fontWeight: FontWeight.w700,
                              ),
                            ).copyWith(
                              color: dateColor,
                              fontWeight:
                                  isToday ? FontWeight.w800 : FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      if (hasMemo)
                        Positioned(
                          right: -3,
                          top: -3,
                          child: Container(
                            key: ValueKey<String>('memo-dot-$keyDate'),
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF2A51F),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.surface,
                                width: 1.3,
                              ),
                              boxShadow: const <BoxShadow>[
                                BoxShadow(
                                  color: Color(0x55D48110),
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const Spacer(),
                  if (info.statusBadge != null)
                    Container(
                      key: ValueKey<String>('day-status-$keyDate'),
                      height: 15,
                      constraints: const BoxConstraints(minWidth: 14),
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        info.statusBadge!,
                        style: TextStyle(
                          color: badgeText,
                          fontSize: 8.4,
                          height: 1.05,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: 14,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    info.gridLabel,
                    key: ValueKey<String>('lunar-label-$keyDate'),
                    maxLines: 1,
                    style: TextStyle(
                      color: lunarColor,
                      fontSize: 10,
                      height: 1.15,
                      fontWeight:
                          info.labelIsFestival || info.labelIsSolarTerm
                              ? FontWeight.w700
                              : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 19,
              child:
                  hasShift
                      ? Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Container(
                            key: ValueKey<String>('shift-chip-$keyDate'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Color(activeShift.colorValue),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              activeShift.name,
                              maxLines: 1,
                              style: TextStyle(
                                color: chipForeground,
                                fontSize: 10.5,
                                height: 1.05,
                                letterSpacing: 0,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      )
                      : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
    final String holidayDescription =
        info.isOfficialHoliday
            ? ' ${info.officialHolidayName ?? '法定节假日'} 休'
            : info.isMakeupWorkday
            ? ' ${info.officialHolidayName ?? ''} 调休上班'
            : '';
    tile = Semantics(
      button: true,
      selected: isSelected,
      excludeSemantics: true,
      label:
          '${date.month}月${date.day}日 农历${info.lunarMonthDay}$holidayDescription '
          '${shift?.name ?? (inMonth ? '未排班' : '')}${isToday ? ' 今天' : ''}'
          '${hasMemo ? ' 有备忘' : ''}',
      child: tile,
    );
    return GestureDetector(
      key: ValueKey<String>('day-$keyDate'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: tile,
    );
  }
}
