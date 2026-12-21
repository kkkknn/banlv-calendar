import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/editor_kit.dart';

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
    setState(() {
      _error = null;
    });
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
    final bool validWorking =
        !_isOff &&
        _startMinute != _endMinute &&
        _breakMinutes < draft.spanMinutes;
    final String name = _nameController.text.trim();
    final String short = _shortController.text.trim();
    final String previewName = name.isEmpty ? '新班次' : name;
    final String previewShort = short.isEmpty ? '班' : short;
    final String previewSubtitle =
        _isOff
            ? '休息日 · 不计工时，也不发送到岗通知'
            : validWorking
            ? '${draft.timeRange} · 计入 ${formatMinutesAsClock(draft.workMinutes)}${crosses ? ' · 跨日班' : ''}'
            : '请检查起止时间和休息扣除';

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
      body: EditorBackdrop(
        child: SafeArea(
          top: false,
          child: ListView(
            key: const ValueKey<String>('shift-editor-scroll'),
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 26),
            children: <Widget>[
              EditorHeroCard(
                eyebrow: '班次预览',
                tag: _isOff ? '休息日' : '工作班',
                title: previewName,
                titleKey: const ValueKey<String>('shift-preview-name'),
                subtitle: previewSubtitle,
                leading: Container(
                  width: 68,
                  height: 68,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Color(_colorValue),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.26),
                      width: 1.2,
                    ),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x3320302A),
                        blurRadius: 14,
                        offset: Offset(0, 7),
                      ),
                    ],
                  ),
                  child: Text(
                    previewShort,
                    style: TextStyle(
                      color: shiftForeground(_colorValue),
                      fontSize: previewShort.runes.length > 1 ? 22 : 29,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              EditorPanel(
                icon: Icons.edit_note_rounded,
                title: '先给它一个名字',
                caption: '名称用于列表，简称会出现在月历色块里。',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const _EditorLabel('班次名称'),
                    TextField(
                      key: const ValueKey<String>('shift-name-field'),
                      controller: _nameController,
                      maxLength: 12,
                      textInputAction: TextInputAction.next,
                      decoration: editorInputDecoration(
                        hintText: '例如：白班、夜班、巡检班',
                        prefixIcon: Icons.badge_outlined,
                      ),
                      onChanged: _onNameChanged,
                    ),
                    const SizedBox(height: 15),
                    const _EditorLabel('日历简称'),
                    TextField(
                      key: const ValueKey<String>('shift-short-field'),
                      controller: _shortController,
                      maxLength: 2,
                      inputFormatters: <TextInputFormatter>[
                        LengthLimitingTextInputFormatter(2),
                      ],
                      textInputAction: TextInputAction.done,
                      decoration: editorInputDecoration(
                        hintText: '1–2 个字，例如：白、夜、休',
                        prefixIcon: Icons.grid_view_rounded,
                        helperText: '建议 1 个字，在月历小色块里最清晰。',
                      ),
                      onChanged: (_) {
                        _shortManuallyEdited = true;
                        setState(() {
                          _error = null;
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              EditorPanel(
                icon: _isOff ? Icons.spa_outlined : Icons.tune_rounded,
                title: _isOff ? '留一天给自己' : '它是怎样的班？',
                caption: _isOff ? '不计工时，也不发送到岗通知。' : '把时间、休息扣除和到岗通知设成你的节奏。',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const _EditorLabel('班次性质'),
                    SegmentedButton<bool>(
                      key: const ValueKey<String>('shift-kind-toggle'),
                      expandedInsets: EdgeInsets.zero,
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
                        minimumSize: const WidgetStatePropertyAll<Size>(
                          Size(0, 46),
                        ),
                        shape: WidgetStatePropertyAll<RoundedRectangleBorder>(
                          RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        side: const WidgetStatePropertyAll<BorderSide>(
                          BorderSide(color: Color(0xFFE3D7C5)),
                        ),
                        backgroundColor: WidgetStateProperty.resolveWith((
                          Set<WidgetState> states,
                        ) {
                          if (states.contains(WidgetState.selected)) {
                            return _isOff
                                ? AppColors.terraSoft
                                : AppColors.sage;
                          }
                          return const Color(0xFFF8F2E8);
                        }),
                        foregroundColor: WidgetStateProperty.resolveWith((
                          Set<WidgetState> states,
                        ) {
                          if (states.contains(WidgetState.selected)) {
                            return _isOff ? AppColors.danger : AppColors.forest;
                          }
                          return AppColors.inkSoft;
                        }),
                        textStyle: const WidgetStatePropertyAll<TextStyle>(
                          TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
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
                      const SizedBox(height: 19),
                      Row(
                        children: <Widget>[
                          const _EditorLabel('起止时间', noPadding: true),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.paperDeep.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              '24 小时制',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontSize: 10,
                                color: AppColors.inkSoft,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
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
                            padding: const EdgeInsets.symmetric(horizontal: 7),
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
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
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color:
                              crosses
                                  ? AppColors.sage.withValues(alpha: 0.62)
                                  : AppColors.paperDeep.withValues(alpha: 0.36),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              crosses
                                  ? Icons.nights_stay_outlined
                                  : Icons.schedule_rounded,
                              size: 15,
                              color:
                                  crosses
                                      ? AppColors.forest
                                      : AppColors.inkSoft,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                crosses
                                    ? '跨日班次：从当天开始，到次日 ${formatClockMinute(_endMinute)} 结束。'
                                    : '当天 ${formatClockMinute(_startMinute)} 开始，${formatClockMinute(_endMinute)} 结束。',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 11.5,
                                  color:
                                      crosses
                                          ? AppColors.forest
                                          : AppColors.inkSoft,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                const _EditorLabel('休息扣除', noPadding: true),
                                const SizedBox(height: 7),
                                DropdownButtonFormField<int>(
                                  value: _breakMinutes,
                                  isExpanded: true,
                                  icon: const Icon(
                                    Icons.expand_more_rounded,
                                    size: 20,
                                  ),
                                  decoration: editorDropdownDecoration(),
                                  items: const <int>[0, 15, 30, 45, 60, 90, 120]
                                      .map((int m) {
                                        return DropdownMenuItem<int>(
                                          value: m,
                                          child: Text(
                                            m == 0 ? '不扣除' : '$m 分钟',
                                            style: const TextStyle(
                                              fontSize: 13,
                                            ),
                                          ),
                                        );
                                      })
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
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                const _EditorLabel('到岗通知', noPadding: true),
                                const SizedBox(height: 7),
                                DropdownButtonFormField<int>(
                                  value: _reminderMinutes,
                                  isExpanded: true,
                                  icon: const Icon(
                                    Icons.expand_more_rounded,
                                    size: 20,
                                  ),
                                  decoration: editorDropdownDecoration(),
                                  items: const <int>[0, 5, 10, 15, 30, 60, 120]
                                      .map((int m) {
                                        return DropdownMenuItem<int>(
                                          value: m,
                                          child: Text(
                                            m == 0 ? '不提醒' : '提前 $m 分钟',
                                            style: const TextStyle(
                                              fontSize: 13,
                                            ),
                                          ),
                                        );
                                      })
                                      .toList(growable: false),
                                  onChanged:
                                      (int? value) => setState(
                                        () => _reminderMinutes = value ?? 0,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color:
                              _reminderMinutes > 0
                                  ? AppColors.sage.withValues(alpha: 0.55)
                                  : AppColors.paperDeep.withValues(alpha: 0.36),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              _reminderMinutes > 0
                                  ? Icons.notifications_active_outlined
                                  : Icons.notifications_off_outlined,
                              size: 16,
                              color:
                                  _reminderMinutes > 0
                                      ? AppColors.forest
                                      : AppColors.inkSoft,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                _reminderMinutes == 0
                                    ? '这个班次不会发送到岗通知。'
                                    : '将在 ${formatClockMinute((_startMinute - _reminderMinutes + minutesPerDay) % minutesPerDay)} 发送到岗通知。',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 11.5,
                                  color:
                                      _reminderMinutes > 0
                                          ? AppColors.forest
                                          : AppColors.inkSoft,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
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
                                '休息类型不计工时、不参与夜班统计，也不会发送到岗通知。适合休息日、年假或调休。',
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
                  ],
                ),
              ),
              const SizedBox(height: 14),
              EditorPanel(
                icon: Icons.palette_outlined,
                title: '挑一个代表色',
                caption: '月历色块、班次图标和统计圆点都会跟着它变。',
                iconBackground: AppColors.terraSoft,
                iconColor: AppColors.danger,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F2E8),
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(color: const Color(0xFFE8DDCD)),
                  ),
                  child: Wrap(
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
                                duration: const Duration(milliseconds: 170),
                                width: 38,
                                height: 38,
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color:
                                      selected
                                          ? AppColors.surface
                                          : Colors.transparent,
                                  border: Border.all(
                                    color:
                                        selected
                                            ? AppColors.forest
                                            : Colors.transparent,
                                    width: 2,
                                  ),
                                  boxShadow:
                                      selected
                                          ? const <BoxShadow>[
                                            BoxShadow(
                                              color: Color(0x26233B32),
                                              blurRadius: 8,
                                              offset: Offset(0, 3),
                                            ),
                                          ]
                                          : null,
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
                                            size: 17,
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
                ),
              ),
              if (_error != null) ...<Widget>[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.terraSoft,
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(
                      color: AppColors.danger.withValues(alpha: 0.18),
                    ),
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
      ),
      bottomNavigationBar: EditorSaveBar(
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
    );
  }
}

class _EditorLabel extends StatelessWidget {
  const _EditorLabel(this.text, {this.noPadding = false});

  final String text;
  final bool noPadding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 2, bottom: noPadding ? 0 : 7),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: AppColors.ink,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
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
      color: const Color(0xFFF8F2E8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: const BorderSide(color: Color(0xFFE3D7C5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 9, 8, 9),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontSize: 10.5,
                        color: AppColors.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: tabularStyle(
                        theme.textTheme.headlineMedium,
                      ).copyWith(fontSize: 23, color: AppColors.ink),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.schedule_rounded,
                size: 18,
                color: AppColors.forest,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
