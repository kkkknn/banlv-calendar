import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/statistics.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class ShiftTypesScreen extends StatelessWidget {
  const ShiftTypesScreen({super.key});

  Future<void> _openEditor(BuildContext context, ShiftType? shift) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder:
            (BuildContext context) => ShiftTypeEditorScreen(existing: shift),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppController controller = AppScope.of(context);
    final AppData data = controller.data;
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 68,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: AppBackButton(
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
        title: Text('班次类型', style: theme.textTheme.titleLarge),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey<String>('new-shift-type-button'),
        onPressed: () => _openEditor(context, null),
        backgroundColor: AppColors.forest,
        foregroundColor: AppColors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          '新建班次',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
          children: <Widget>[
            Text(
              '给每一种节奏一个名字、颜色和时间。修改后会同步到所有使用它的日期。',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.inkSoft,
              ),
            ),
            const SizedBox(height: 20),
            SectionHeading(title: '工作班', caption: '计入工时，可按与夜间时段的重叠计算夜班。'),
            const SizedBox(height: 10),
            ...data.workingShifts.map(
              (ShiftType shift) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ShiftTypeCard(
                  key: ValueKey<String>('shift-type-${shift.id}'),
                  shift: shift,
                  settings: data.settings,
                  onTap: () => _openEditor(context, shift),
                ),
              ),
            ),
            if (data.workingShifts.isEmpty)
              AppCard(
                child: Text(
                  '还没有工作班，点击右下角新建一个。',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 15),
            const SectionHeading(title: '休息类型', caption: '不提醒、不计工时，让日历留一点呼吸感。'),
            const SizedBox(height: 10),
            ...data.offShifts.map(
              (ShiftType shift) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ShiftTypeCard(
                  key: ValueKey<String>('shift-type-${shift.id}'),
                  shift: shift,
                  settings: data.settings,
                  onTap: () => _openEditor(context, shift),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShiftTypeCard extends StatelessWidget {
  const _ShiftTypeCard({
    super.key,
    required this.shift,
    required this.settings,
    required this.onTap,
  });

  final ShiftType shift;
  final AppSettings settings;
  final VoidCallback onTap;

  String _reminderLabel() {
    if (shift.isOff || shift.reminderMinutes <= 0) return '不提醒';
    return '提前 ${shift.reminderMinutes} 分钟';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int night = StatisticsEngine.nightMinutes(shift, settings);
    final int overtime =
        shift.isOff
            ? 0
            : (shift.workMinutes - settings.standardDailyMinutes).clamp(
              0,
              1 << 20,
            );
    return AppCard(
      onTap: onTap,
      radius: 22,
      padding: const EdgeInsets.fromLTRB(14, 13, 11, 13),
      child: Row(
        children: <Widget>[
          ShiftGlyph(shift: shift, size: 49),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        shift.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 16.5,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (shift.builtIn) ...<Widget>[
                      const SizedBox(width: 6),
                      Text(
                        '内置',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontSize: 9.5,
                          color: AppColors.inkFaint,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  shift.isOff
                      ? '休息日 · 不计工时'
                      : '${shift.timeRange} · 计 ${formatMinutesAsClock(shift.workMinutes)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.inkSoft,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 5,
                  runSpacing: 4,
                  children: <Widget>[
                    _MiniTag(
                      icon:
                          shift.reminderMinutes > 0 && !shift.isOff
                              ? Icons.notifications_active_outlined
                              : Icons.notifications_off_outlined,
                      label: _reminderLabel(),
                    ),
                    if (night > 0)
                      _MiniTag(
                        icon: Icons.nightlight_outlined,
                        label: '夜间 ${formatHours(night)}',
                      ),
                    if (overtime > 0)
                      _MiniTag(
                        icon: Icons.more_time_rounded,
                        label: '加班 ${formatHours(overtime)}',
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint),
        ],
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.paperDeep.withValues(alpha: 0.52),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 11.5, color: AppColors.inkSoft),
          const SizedBox(width: 3),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class ShiftTypeEditorScreen extends StatefulWidget {
  const ShiftTypeEditorScreen({super.key, this.existing});

  final ShiftType? existing;

  @override
  State<ShiftTypeEditorScreen> createState() => _ShiftTypeEditorScreenState();
}

class _ShiftTypeEditorScreenState extends State<ShiftTypeEditorScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _shortController;
  late String _id;
  late bool _builtIn;
  late bool _isOff;
  late int _colorValue;
  late int _startMinute;
  late int _endMinute;
  late int _breakMinutes;
  late int _reminderMinutes;
  bool _shortManuallyEdited = false;
  String? _error;
  bool _saving = false;
  bool _deleteBusy = false;

  bool get _isNew => widget.existing == null;

  @override
  void initState() {
    super.initState();
    final ShiftType? existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _shortController = TextEditingController(text: existing?.shortLabel ?? '');
    _id = existing?.id ?? 'shift_${DateTime.now().microsecondsSinceEpoch}';
    _builtIn = existing?.builtIn ?? false;
    _isOff = existing?.isOff ?? false;
    _colorValue = existing?.colorValue ?? shiftPalette[1];
    _startMinute = existing?.startMinute ?? 480;
    _endMinute = existing?.endMinute ?? 960;
    _breakMinutes = existing?.breakMinutes ?? 0;
    _reminderMinutes =
        existing?.isOff == true ? 30 : (existing?.reminderMinutes ?? 30);
    _shortManuallyEdited = existing != null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _shortController.dispose();
    super.dispose();
  }

  void _onNameChanged(String value) {
    if (!_shortManuallyEdited) {
      final String trimmed = value.trim();
      final String next =
          trimmed.isEmpty ? '' : String.fromCharCode(trimmed.runes.first);
      _shortController.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
    }
    if (_error != null) setState(() => _error = null);
  }

  ShiftType _draft() {
    final String name = _nameController.text.trim();
    final String short = _shortController.text.trim();
    return ShiftType(
      id: _id,
      name: name,
      shortLabel: short,
      colorValue: _colorValue,
      startMinute: _startMinute,
      endMinute: _endMinute,
      breakMinutes: _breakMinutes,
      reminderMinutes: _isOff ? 0 : _reminderMinutes,
      isOff: _isOff,
      builtIn: _builtIn,
    );
  }

  Future<void> _pickTime({required bool isStart}) async {
    final int current = isStart ? _startMinute : _endMinute;
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
      helpText: isStart ? '选择开始时间' : '选择结束时间',
      cancelText: '取消',
      confirmText: '选好了',
      builder: (BuildContext context, Widget? child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startMinute = clockMinute(picked.hour, picked.minute);
      } else {
        _endMinute = clockMinute(picked.hour, picked.minute);
      }
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final String name = _nameController.text.trim();
    final String short = _shortController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '请填写班次名称。');
      return;
    }
    if (name.length > 12) {
      setState(() => _error = '班次名称请控制在 12 个字以内。');
      return;
    }
    if (short.isEmpty) {
      setState(() => _error = '请填写日历色块上的简称。');
      return;
    }
    if (short.runes.length > 2) {
      setState(() => _error = '简称请用 1–2 个字，才能在色块里清楚显示。');
      return;
    }
    if (!_isOff && _startMinute == _endMinute) {
      setState(() => _error = '开始和结束时间不能相同；跨日班次请把结束时间设在次日。');
      return;
    }
    final ShiftType draft = _draft();
    if (!_isOff && _breakMinutes >= draft.spanMinutes) {
      setState(() => _error = '休息时长必须短于班次跨度，才能得到有效工时。');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    await AppScope.of(context, listen: false).saveShiftType(draft);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    if (_deleteBusy) return;
    final AppController controller = AppScope.of(context, listen: false);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder:
          (BuildContext context) => AlertDialog(
            title: Text('删除「${widget.existing!.name}」？'),
            content: const Text('它会从班次类型列表中移除。已排好的历史日期不受影响。'),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('留下'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                child: const Text('删除'),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleteBusy = true);
    final bool removed = await controller.deleteShiftType(_id);
    if (!mounted) return;
    if (removed) {
      Navigator.of(context).pop();
    } else {
      setState(() => _deleteBusy = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('这个班次正在被模板或单日安排使用，暂时不能删除。')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppController controller = AppScope.of(context);
    final ShiftType draft = _draft();
    final bool used = !_isNew && controller.shiftTypeInUse(_id);
    final bool canDelete = !_isNew && !_builtIn && !used;
    final bool crosses = !_isOff && _endMinute <= _startMinute;

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 68,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: AppBackButton(
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
        title: Text(
          _isNew ? '新建班次' : '编辑班次',
          style: theme.textTheme.titleLarge,
        ),
        actions: <Widget>[
          if (canDelete)
            IconButton(
              key: const ValueKey<String>('delete-shift-type'),
              tooltip: '删除班次',
              onPressed: _deleteBusy ? null : _delete,
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.danger,
              ),
            ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 5, 20, 28),
          children: <Widget>[
            _DraftPreview(shift: draft),
            const SizedBox(height: 18),
            TextField(
              key: const ValueKey<String>('shift-name-field'),
              controller: _nameController,
              maxLength: 12,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: '名称',
                hintText: '例如：白班、夜班、年假',
                counterText: '',
                prefixIcon: Icon(Icons.badge_outlined, size: 20),
              ),
              onChanged: _onNameChanged,
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey<String>('shift-short-field'),
              controller: _shortController,
              maxLength: 2,
              inputFormatters: <TextInputFormatter>[
                LengthLimitingTextInputFormatter(2),
              ],
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: '日历简称',
                hintText: '1–2 个字，例如：白、夜、休',
                counterText: '',
                prefixIcon: Icon(Icons.grid_view_rounded, size: 20),
                helperText: '显示在月历色块里，建议 1 个字。',
              ),
              onChanged: (_) {
                _shortManuallyEdited = true;
                if (_error != null) setState(() => _error = null);
              },
            ),
            const SizedBox(height: 20),
            Text('班次性质', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              key: const ValueKey<String>('shift-kind-toggle'),
              segments: const <ButtonSegment<bool>>[
                ButtonSegment<bool>(
                  value: false,
                  icon: Icon(Icons.work_outline_rounded, size: 18),
                  label: Text('工作班'),
                ),
                ButtonSegment<bool>(
                  value: true,
                  icon: Icon(Icons.spa_outlined, size: 18),
                  label: Text('休息'),
                ),
              ],
              selected: <bool>{_isOff},
              showSelectedIcon: false,
              style: ButtonStyle(
                minimumSize: const WidgetStatePropertyAll<Size>(Size(0, 46)),
                shape: WidgetStatePropertyAll<RoundedRectangleBorder>(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                side: const WidgetStatePropertyAll<BorderSide>(
                  BorderSide(color: AppColors.divider),
                ),
                backgroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return _isOff ? AppColors.terraSoft : AppColors.sage;
                  }
                  return AppColors.surface;
                }),
                foregroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return _isOff ? AppColors.danger : AppColors.forest;
                  }
                  return AppColors.inkSoft;
                }),
                textStyle: const WidgetStatePropertyAll<TextStyle>(
                  TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ),
              onSelectionChanged: (Set<bool> value) {
                setState(() {
                  _isOff = value.first;
                  _error = null;
                });
              },
            ),
            if (!_isOff) ...<Widget>[
              const SizedBox(height: 21),
              Row(
                children: <Widget>[
                  Text('起止时间', style: theme.textTheme.titleSmall),
                  const Spacer(),
                  Text(
                    '24 小时制',
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _TimeButton(
                      key: const ValueKey<String>('shift-start-time'),
                      label: '开始',
                      value: formatClockMinute(_startMinute),
                      onTap: () => _pickTime(isStart: true),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 19,
                      color: AppColors.inkFaint,
                    ),
                  ),
                  Expanded(
                    child: _TimeButton(
                      key: const ValueKey<String>('shift-end-time'),
                      label: crosses ? '结束 · 次日' : '结束',
                      value: formatClockMinute(_endMinute),
                      onTap: () => _pickTime(isStart: false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Row(
                children: <Widget>[
                  Icon(
                    crosses
                        ? Icons.nights_stay_outlined
                        : Icons.schedule_rounded,
                    size: 15,
                    color: crosses ? AppColors.forest : AppColors.inkSoft,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      crosses
                          ? '跨日班次：从当天开始，到次日 ${formatClockMinute(_endMinute)} 结束。'
                          : '当天 ${formatClockMinute(_startMinute)} 开始，${formatClockMinute(_endMinute)} 结束。',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                        color: crosses ? AppColors.forest : AppColors.inkSoft,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 19),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('休息扣除', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 7),
                        DropdownButtonFormField<int>(
                          value: _breakMinutes,
                          isExpanded: true,
                          icon: const Icon(Icons.expand_more_rounded, size: 20),
                          decoration: const InputDecoration(
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 11,
                            ),
                          ),
                          items: const <int>[0, 15, 30, 45, 60, 90, 120]
                              .map(
                                (int m) => DropdownMenuItem<int>(
                                  value: m,
                                  child: Text(
                                    m == 0 ? '不扣除' : '$m 分钟',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              )
                              .toList(growable: false),
                          onChanged:
                              (int? value) => setState(() {
                                _breakMinutes = value ?? 0;
                                _error = null;
                              }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('到岗提醒', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 7),
                        DropdownButtonFormField<int>(
                          value: _reminderMinutes,
                          isExpanded: true,
                          icon: const Icon(Icons.expand_more_rounded, size: 20),
                          decoration: const InputDecoration(
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 11,
                            ),
                          ),
                          items: const <int>[0, 5, 10, 15, 30, 60, 120]
                              .map(
                                (int m) => DropdownMenuItem<int>(
                                  value: m,
                                  child: Text(
                                    m == 0 ? '不提醒' : '提前 $m 分钟',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              )
                              .toList(growable: false),
                          onChanged:
                              (int? value) =>
                                  setState(() => _reminderMinutes = value ?? 0),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _reminderMinutes == 0
                    ? '这个班次不会发送到岗提醒。'
                    : '将在 ${formatClockMinute((_startMinute - _reminderMinutes + minutesPerDay) % minutesPerDay)} 发送本机通知。',
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
              ),
            ] else ...<Widget>[
              const SizedBox(height: 13),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: AppColors.terraSoft.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(
                      Icons.spa_outlined,
                      size: 18,
                      color: AppColors.danger,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '休息类型不计工时、不参与夜班统计，也不会发送到岗提醒。适合休息日、年假或调休。',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF784033),
                          height: 1.55,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 21),
            Text('色块颜色', style: theme.textTheme.titleSmall),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: shiftPalette
                  .map((int value) {
                    final bool selected = _colorValue == value;
                    return Semantics(
                      button: true,
                      selected: selected,
                      label: '选择颜色 ${shiftPalette.indexOf(value) + 1}',
                      child: GestureDetector(
                        key: ValueKey<String>('shift-color-$value'),
                        onTap: () => setState(() => _colorValue = value),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 38,
                          height: 38,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color:
                                  selected ? AppColors.ink : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Color(value),
                              shape: BoxShape.circle,
                            ),
                            child:
                                selected
                                    ? Icon(
                                      Icons.check_rounded,
                                      size: 18,
                                      color: shiftForeground(value),
                                    )
                                    : null,
                          ),
                        ),
                      ),
                    );
                  })
                  .toList(growable: false),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 15),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.terraSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 17,
                      color: AppColors.danger,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w600,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (!_isNew && !canDelete && !_builtIn && used) ...<Widget>[
              const SizedBox(height: 15),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.lock_outline_rounded,
                      size: 15,
                      color: AppColors.inkFaint,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      '这个班次正在被模板或单日安排使用，暂时不能删除；可以修改它的名称、颜色和时间。',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          decoration: const BoxDecoration(
            color: AppColors.paper,
            border: Border(top: BorderSide(color: AppColors.divider)),
          ),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const ValueKey<String>('save-shift-type'),
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check_rounded, size: 20),
              label: Text(_saving ? '正在保存…' : '保存班次'),
            ),
          ),
        ),
      ),
    );
  }
}

class _DraftPreview extends StatelessWidget {
  const _DraftPreview({required this.shift});

  final ShiftType shift;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String name = shift.name.isEmpty ? '新班次' : shift.name;
    final String short = shift.shortLabel.isEmpty ? '班' : shift.shortLabel;
    final bool validWorking =
        !shift.isOff &&
        shift.startMinute != shift.endMinute &&
        shift.breakMinutes < shift.spanMinutes;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Color(shift.colorValue),
              borderRadius: BorderRadius.circular(20),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x1520302A),
                  blurRadius: 10,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Text(
              short,
              style: TextStyle(
                color: shiftForeground(shift.colorValue),
                fontSize: short.length > 1 ? 23 : 28,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '日历预览',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.inkFaint,
                    fontSize: 10.5,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  name,
                  style: theme.textTheme.titleLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  shift.isOff
                      ? '休息类型 · 让日历留一点空白'
                      : validWorking
                      ? '${shift.timeRange} · 计入 ${formatMinutesAsClock(shift.workMinutes)}'
                      : '请检查起止时间和休息扣除',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.inkSoft,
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

class _TimeButton extends StatelessWidget {
  const _TimeButton({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontSize: 10.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: tabularStyle(
                        theme.textTheme.headlineMedium,
                      ).copyWith(fontSize: 23),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.schedule_rounded,
                size: 19,
                color: AppColors.inkFaint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
