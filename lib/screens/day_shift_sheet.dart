import 'package:flutter/material.dart';

import '../domain/schedule_engine.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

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

class _DayShiftSheet extends StatefulWidget {
  const _DayShiftSheet({required this.controller, required this.date});

  final AppController controller;
  final DateTime date;

  @override
  State<_DayShiftSheet> createState() => _DayShiftSheetState();
}

class _DayShiftSheetState extends State<_DayShiftSheet> {
  final TextEditingController _memoController = TextEditingController();
  final FocusNode _memoFocus = FocusNode();

  @override
  void dispose() {
    _memoController.dispose();
    _memoFocus.dispose();
    super.dispose();
  }

  Future<void> _addMemo() async {
    final String text = _memoController.text.trim();
    if (text.isEmpty) return;
    _memoFocus.unfocus();
    await widget.controller.addMemo(widget.date, text);
    if (!mounted) return;
    _memoController.clear();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final double keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: keyboard),
      child: ConstrainedBox(
        key: const ValueKey<String>('day-sheet-surface'),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.76,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            18,
            8,
            18,
            12 + MediaQuery.paddingOf(context).bottom,
          ),
          child: AnimatedBuilder(
            animation: widget.controller,
            builder:
                (BuildContext context, Widget? child) => _buildContent(context),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    final AppData data = widget.controller.data;
    final DateTime date = widget.date;
    final String? baseId = ScheduleEngine.baseShiftId(data, date);
    final ShiftType? base = data.shiftById(baseId);
    final String? currentId = ScheduleEngine.effectiveShiftId(data, date);
    final ShiftType? current = data.shiftById(currentId);
    final bool changed = ScheduleEngine.hasOverride(data, date);
    final List<DayMemo> memos = data.memosFor(date);
    final ThemeData theme = Theme.of(context);

    final String contextLabel;
    if (base != null) {
      contextLabel =
          changed
              ? '只改这一天 · 单日调整（模板原为 ${base.name}）'
              : '只改这一天 · 当前由《${data.activeTemplate?.name ?? '轮班'}》排为 ${base.name}';
    } else if (data.hasActiveSchedule) {
      contextLabel = '只改这一天 · 不在当前模板铺班范围内';
    } else {
      contextLabel = '只改这一天 · 还没有启用轮班模板';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Center(
          child: Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(bottom: 9),
            decoration: BoxDecoration(
              color: const Color(0xFFD0C7B7),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
        Row(
          children: <Widget>[
            if (current != null)
              ShiftGlyph(shift: current, size: 40)
            else
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.paperDeep.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.calendar_today_rounded,
                  size: 19,
                  color: AppColors.inkSoft,
                ),
              ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '${date.month}月${date.day}日 · ${shiftDayLabel(date.weekday)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 20,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    contextLabel,
                    key: const ValueKey<String>('day-sheet-context'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.inkSoft,
                      fontSize: 10.8,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: '关闭',
              onPressed: () => Navigator.of(context).pop(),
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints.tightFor(width: 34, height: 34),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.close_rounded, size: 21),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '改这一天为',
          style: theme.textTheme.titleSmall?.copyWith(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 7),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double width = ((constraints.maxWidth - 8 * 3) / 4).clamp(
              58.0,
              88.0,
            );
            return Wrap(
              spacing: 8,
              runSpacing: 7,
              children: data.shifts
                  .map((ShiftType shift) {
                    final bool selected = currentId == shift.id && changed;
                    return SizedBox(
                      width: width,
                      child: _ShiftChoiceChip(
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
        const SizedBox(height: 7),
        if (changed)
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey<String>('restore-day-action'),
                  onPressed:
                      () => Navigator.of(
                        context,
                      ).pop(const DayEditResult.restore()),
                  style: _compactActionStyle(),
                  icon: const Icon(Icons.restore_rounded, size: 16),
                  label: Text(
                    base == null ? '恢复为不排班' : '恢复模板 · ${base.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: TextButton.icon(
                  key: const ValueKey<String>('clear-day-action'),
                  onPressed:
                      () => Navigator.of(
                        context,
                      ).pop(const DayEditResult.override(null)),
                  style: _compactActionStyle(),
                  icon: const Icon(Icons.event_busy_rounded, size: 16),
                  label: const Text(
                    '清空这一天',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          )
        else
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              key: const ValueKey<String>('clear-day-action'),
              onPressed:
                  () => Navigator.of(
                    context,
                  ).pop(const DayEditResult.override(null)),
              style: _compactActionStyle(),
              icon: const Icon(Icons.event_busy_rounded, size: 16),
              label: const Text('不排班，清空这一天'),
            ),
          ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Divider(height: 1, color: AppColors.divider),
        ),
        Row(
          children: <Widget>[
            Container(
              width: 27,
              height: 27,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF5E7C6),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.sticky_note_2_outlined,
                size: 16,
                color: Color(0xFF805A17),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '当天备忘',
              style: theme.textTheme.titleSmall?.copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (memos.isNotEmpty) ...<Widget>[
              const SizedBox(width: 6),
              Container(
                key: const ValueKey<String>('memo-count'),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.paperDeep.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${memos.length}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.inkSoft,
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
            const Spacer(),
            Text(
              '仅存本机',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.inkFaint,
                fontSize: 10,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: TextField(
                key: const ValueKey<String>('memo-input'),
                controller: _memoController,
                focusNode: _memoFocus,
                maxLength: 80,
                maxLines: 1,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addMemo(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 12.5,
                  height: 1.3,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  counterText: '',
                  hintText: '添加备忘，如带工牌、交班事项…',
                  hintStyle: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.divider),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppColors.forest,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 7),
            SizedBox(
              width: 42,
              height: 42,
              child: FilledButton(
                key: const ValueKey<String>('add-memo'),
                onPressed: _addMemo,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.forest,
                  foregroundColor: AppColors.white,
                  minimumSize: const Size(42, 42),
                  maximumSize: const Size(42, 42),
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Icon(
                  Icons.add_rounded,
                  size: 22,
                  semanticLabel: '添加备忘',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        if (memos.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 2),
            child: Text(
              '还没有备忘，记下一件别忘的小事。',
              key: const ValueKey<String>('memo-empty'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.inkFaint,
                fontSize: 11,
              ),
            ),
          )
        else
          ...memos.map(
            (DayMemo memo) => _MemoRow(
              memo: memo,
              onToggle:
                  () =>
                      widget.controller.setMemoDone(date, memo.id, !memo.done),
              onDelete: () => widget.controller.removeMemo(date, memo.id),
            ),
          ),
      ],
    );
  }

  ButtonStyle _compactActionStyle() => TextButton.styleFrom(
    foregroundColor: AppColors.forest,
    minimumSize: const Size(0, 34),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    visualDensity: VisualDensity.compact,
    textStyle: const TextStyle(fontSize: 11.8, fontWeight: FontWeight.w700),
  );
}

class _ShiftChoiceChip extends StatelessWidget {
  const _ShiftChoiceChip({
    required this.shift,
    required this.selected,
    required this.onTap,
  });

  final ShiftType shift;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color:
          selected ? shiftSoftBackground(shift.colorValue) : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? Color(shift.colorValue) : AppColors.divider,
          width: selected ? 1.6 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey<String>('pick-shift-${shift.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              ShiftGlyph(shift: shift, size: 25, radius: 8),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  shift.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemoRow extends StatelessWidget {
  const _MemoRow({
    required this.memo,
    required this.onToggle,
    required this.onDelete,
  });

  final DayMemo memo;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      key: ValueKey<String>('memo-row-${memo.id}'),
      margin: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: memo.done ? 0.52 : 0.86),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x0F233B32)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Semantics(
            button: true,
            checked: memo.done,
            label: memo.done ? '标记为未完成' : '标记为已完成',
            child: InkResponse(
              key: ValueKey<String>('toggle-memo-${memo.id}'),
              onTap: onToggle,
              radius: 18,
              child: SizedBox(
                width: 34,
                height: 34,
                child: Icon(
                  memo.done
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: memo.done ? AppColors.forest : AppColors.inkSoft,
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Text(
                memo.text,
                key: ValueKey<String>('memo-text-${memo.id}'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: memo.done ? AppColors.inkFaint : AppColors.ink,
                  fontSize: 12.5,
                  height: 1.35,
                  decoration: memo.done ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ),
          IconButton(
            key: ValueKey<String>('delete-memo-${memo.id}'),
            tooltip: '删除备忘',
            onPressed: onDelete,
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 34, height: 34),
            icon: const Icon(
              Icons.close_rounded,
              size: 17,
              color: AppColors.inkFaint,
              semanticLabel: '删除备忘',
            ),
          ),
        ],
      ),
    );
  }
}
