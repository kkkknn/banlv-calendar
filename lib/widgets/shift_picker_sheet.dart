import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';
import 'common.dart';

Future<String?> showShiftPickerSheet(
  BuildContext context, {
  required List<ShiftType> shifts,
  required String title,
  String? subtitle,
  String? selectedId,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext context) {
      return ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.82,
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
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              if (subtitle != null) ...<Widget>[
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
                ),
              ],
              const SizedBox(height: 18),
              ...shifts.map((ShiftType shift) {
                final bool selected = shift.id == selectedId;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Material(
                    color:
                        selected
                            ? shiftSoftBackground(shift.colorValue)
                            : AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(19),
                      side: BorderSide(
                        color:
                            selected
                                ? Color(shift.colorValue)
                                : AppColors.divider,
                        width: selected ? 1.7 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: ValueKey<String>('choose-cycle-${shift.id}'),
                      onTap: () => Navigator.of(context).pop(shift.id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: <Widget>[
                            ShiftGlyph(shift: shift, size: 42),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    shift.name,
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    shift.isOff
                                        ? '休息类型 · 不计工时'
                                        : '${shift.timeRange} · ${formatMinutesAsClock(shift.workMinutes)}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            if (selected)
                              Icon(
                                Icons.check_circle_rounded,
                                size: 21,
                                color: Color(shift.colorValue),
                              )
                            else
                              const Icon(
                                Icons.add_circle_outline_rounded,
                                size: 21,
                                color: AppColors.inkFaint,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      );
    },
  );
}
