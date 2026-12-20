import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../domain/schedule_engine.dart';

class DayEditResult {
  const DayEditResult.override(this.shiftId) : restore = false;
  const DayEditResult.restore() : shiftId = null, restore = true;

  final String? shiftId;
  final bool restore;
}

Future<DayEditResult?> showDayShiftSheet(
  BuildContext context,
  AppController controller,
  DateTime date,
) {
  return showModalBottomSheet<DayEditResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder:
        (BuildContext context) =>
            _DayShiftSheet(controller: controller, date: date),
  );
}

class _DayShiftSheet extends StatelessWidget {
  const _DayShiftSheet({required this.controller, required this.date});

  final AppController controller;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final data = controller.data;
    final String? baseId = ScheduleEngine.baseShiftId(data, date);
    final ShiftType? base = data.shiftById(baseId);
    final String? currentId = ScheduleEngine.effectiveShiftId(data, date);
    final bool changed = ScheduleEngine.hasOverride(data, date);
    final ThemeData theme = Theme.of(context);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          22,
          12,
          22,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const SheetHandle(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${date.month}月${date.day}日 · ${shiftDayLabel(date.weekday)}',
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '只改这一天，不会移动整个轮班周期。',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: '关闭',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (base != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      changed
                          ? Icons.edit_calendar_rounded
                          : Icons.event_repeat_rounded,
                      size: 19,
                      color: changed ? AppColors.terra : AppColors.forest,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        changed
                            ? '当前是单日调整（模板原为 ${base.name}）'
                            : '当前由《${data.activeTemplate?.name ?? '轮班'}》排为 ${base.name}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else if (data.hasActiveSchedule)
              Text('这一天不在当前模板的铺班范围内，可单独安排。', style: theme.textTheme.bodySmall)
            else
              Text('还没有启用轮班模板，可先给这一天单独安排班次。', style: theme.textTheme.bodySmall),
            const SizedBox(height: 18),
            Text('改这一天为', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double width = (constraints.maxWidth - 10) / 2;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: data.shifts
                      .map((ShiftType shift) {
                        final bool selected = currentId == shift.id && changed;
                        return SizedBox(
                          width: width,
                          child: _ShiftChoiceTile(
                            shift: shift,
                            selected: selected,
                            onTap: () {
                              if (currentId == shift.id) {
                                Navigator.of(context).pop();
                              } else {
                                Navigator.of(
                                  context,
                                ).pop(DayEditResult.override(shift.id));
                              }
                            },
                          ),
                        );
                      })
                      .toList(growable: false),
                );
              },
            ),
            const SizedBox(height: 18),
            if (changed)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed:
                      () => Navigator.of(
                        context,
                      ).pop(const DayEditResult.restore()),
                  icon: const Icon(Icons.restore_rounded, size: 19),
                  label: Text(
                    base == null ? '恢复为不排班' : '恢复模板排班 · ${base.name}',
                  ),
                ),
              ),
            if (changed) const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed:
                    () => Navigator.of(
                      context,
                    ).pop(const DayEditResult.override(null)),
                icon: const Icon(Icons.event_busy_rounded, size: 19),
                label: const Text('不排班，清空这一天'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShiftChoiceTile extends StatelessWidget {
  const _ShiftChoiceTile({
    required this.shift,
    required this.selected,
    required this.onTap,
  });

  final ShiftType shift;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Material(
      color:
          selected ? shiftSoftBackground(shift.colorValue) : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(19),
        side: BorderSide(
          color: selected ? Color(shift.colorValue) : AppColors.divider,
          width: selected ? 1.8 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey<String>('pick-shift-${shift.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
          child: Row(
            children: <Widget>[
              ShiftGlyph(shift: shift, size: 38),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      shift.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      shift.isOff ? '不计工时' : shift.timeRange,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: Color(shift.colorValue),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
