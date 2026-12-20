import 'package:flutter/material.dart';

import '../domain/statistics.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

Future<bool?> showApplyTemplateSheet(
  BuildContext context,
  AppController controller,
  RotationTemplate template,
) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder:
        (BuildContext context) =>
            _ApplyTemplateSheet(controller: controller, template: template),
  );
}

class _ApplyTemplateSheet extends StatefulWidget {
  const _ApplyTemplateSheet({required this.controller, required this.template});

  final AppController controller;
  final RotationTemplate template;

  @override
  State<_ApplyTemplateSheet> createState() => _ApplyTemplateSheetState();
}

class _ApplyTemplateSheetState extends State<_ApplyTemplateSheet> {
  late DateTime _anchor;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final AppData data = widget.controller.data;
    if (data.activeTemplateId == widget.template.id && data.anchor != null) {
      _anchor = data.anchor!;
    } else {
      _anchor = dateOnly(widget.controller.now);
    }
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _anchor,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100, 12, 31),
      helpText: '选择铺班开始日期',
      cancelText: '取消',
      confirmText: '选好了',
    );
    if (picked != null && mounted) setState(() => _anchor = dateOnly(picked));
  }

  Future<void> _apply() async {
    if (_saving) return;
    setState(() => _saving = true);
    await widget.controller.applyTemplate(widget.template.id, _anchor);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppData current = widget.controller.data;
    final AppData preview = current.copyWith(
      activeTemplateId: widget.template.id,
      anchorDate: dateKey(_anchor),
      overrides: const <String, String?>{},
    );
    final List<DayWork?> previewDays = List<DayWork?>.generate(
      14,
      (int offset) =>
          StatisticsEngine.dayWork(preview, addCalendarDays(_anchor, offset)),
    );
    var previewWorkMinutes = 0;
    for (final DayWork? day in previewDays) {
      previewWorkMinutes += day?.workMinutes ?? 0;
    }
    final bool replacing =
        current.hasActiveSchedule &&
        (current.activeTemplateId != widget.template.id ||
            !isSameDate(current.anchor!, _anchor));
    final bool hasOverrides = current.overrides.isNotEmpty;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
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
                        '用《${widget.template.name}》铺班',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontSize: 23,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '选一个开始日期，班次会从那天起自动循环。',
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
            const SizedBox(height: 17),
            _CyclePreview(sequence: widget.template.sequence, data: current),
            const SizedBox(height: 16),
            Text('从哪一天开始', style: theme.textTheme.titleMedium),
            const SizedBox(height: 9),
            Material(
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(21),
                side: const BorderSide(color: AppColors.divider),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const ValueKey<String>('apply-anchor-date'),
                onTap: _pickDate,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
                  child: Row(
                    children: <Widget>[
                      IconButton(
                        tooltip: '前一天',
                        onPressed:
                            () => setState(
                              () => _anchor = addCalendarDays(_anchor, -1),
                            ),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Expanded(
                        child: Column(
                          children: <Widget>[
                            Text(
                              '${_anchor.year}年${_anchor.month}月${_anchor.day}日',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Text(
                                  '${shiftDayLabel(_anchor.weekday)} · 点击换日期',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 11.5,
                                  ),
                                ),
                                if (isSameDate(
                                  _anchor,
                                  widget.controller.now,
                                )) ...<Widget>[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.sage,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      '今天',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: AppColors.forest,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: '后一天',
                        onPressed:
                            () => setState(
                              () => _anchor = addCalendarDays(_anchor, 1),
                            ),
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 19),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: <Widget>[
                Text('铺班预览 · 前 14 天', style: theme.textTheme.titleMedium),
                Text(
                  '${previewDays.where((d) => d != null).length} 个班 · ${formatHours(previewWorkMinutes)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.forest,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
              radius: 22,
              child: Column(
                children: <Widget>[
                  Row(
                    children: previewDays
                        .sublist(0, 7)
                        .asMap()
                        .entries
                        .map((entry) {
                          return Expanded(
                            child: _PreviewDay(
                              date: addCalendarDays(_anchor, entry.key),
                              work: entry.value,
                            ),
                          );
                        })
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: previewDays
                        .sublist(7)
                        .asMap()
                        .entries
                        .map((entry) {
                          return Expanded(
                            child: _PreviewDay(
                              date: addCalendarDays(_anchor, entry.key + 7),
                              work: entry.value,
                            ),
                          );
                        })
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 10),
                  const Divider(),
                  const SizedBox(height: 9),
                  Row(
                    children: <Widget>[
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 15,
                        color: AppColors.inkSoft,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '之后的日期按 ${widget.template.sequence.length} 天一个周期自动循环',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (replacing) ...<Widget>[
              const SizedBox(height: 13),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.terraSoft.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.swap_horiz_rounded,
                        size: 16,
                        color: AppColors.danger,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hasOverrides
                            ? '这会替换已有的基础轮班；你已经单独调整过的日期会保留。'
                            : '这会替换已有的基础轮班，并从所选日期起按新节奏重排。',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF7E3B2E),
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const ValueKey<String>('confirm-apply-template'),
                onPressed: _saving ? null : _apply,
                icon:
                    _saving
                        ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                        : const Icon(Icons.auto_awesome_rounded, size: 19),
                label: Text(replacing ? '更新轮班安排' : '就从这天开始'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CyclePreview extends StatelessWidget {
  const _CyclePreview({required this.sequence, required this.data});

  final List<String> sequence;
  final AppData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: sequence
                  .asMap()
                  .entries
                  .map((entry) {
                    final ShiftType? shift = data.shiftById(entry.value);
                    if (shift == null) return const SizedBox.shrink();
                    return Tooltip(
                      message: '第 ${entry.key + 1} 天 · ${shift.name}',
                      child: ShiftGlyph(
                        shift: shift,
                        size: 32,
                        radius: 10,
                        fontSize: 13,
                      ),
                    );
                  })
                  .toList(growable: false),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${sequence.length} 天循环',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: AppColors.forest,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewDay extends StatelessWidget {
  const _PreviewDay({required this.date, required this.work});

  final DateTime date;
  final DayWork? work;

  @override
  Widget build(BuildContext context) {
    final bool has = work != null;
    final Color foreground =
        has ? shiftForeground(work!.shift.colorValue) : AppColors.inkFaint;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        children: <Widget>[
          Text(
            shiftDayLabel(date.weekday).replaceFirst('周', ''),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 10,
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            height: 44,
            width: double.infinity,
            decoration: BoxDecoration(
              color:
                  has
                      ? Color(work!.shift.colorValue)
                      : AppColors.paperDeep.withValues(alpha: 0.42),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  '${date.day}',
                  style: tabularStyle(
                    TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                      color: has ? foreground : AppColors.inkSoft,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  has ? work!.shift.shortLabel : '·',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    height: 1.05,
                    color:
                        has
                            ? foreground.withValues(alpha: 0.8)
                            : AppColors.inkFaint,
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
