import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/editor_kit.dart';
import '../widgets/shift_picker_sheet.dart';

class TemplateEditorScreen extends StatefulWidget {
  const TemplateEditorScreen({super.key, this.existing});

  final RotationTemplate? existing;

  @override
  State<TemplateEditorScreen> createState() => _TemplateEditorScreenState();
}

class _TemplateEditorScreenState extends State<TemplateEditorScreen> {
  late final TextEditingController _nameController;
  late List<String> _sequence;
  String? _error;
  bool _saving = false;

  bool get _isNew => widget.existing == null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _sequence = List<String>.from(
      widget.existing?.sequence ?? const <String>[],
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_sequence.isEmpty) {
      final AppData data = AppScope.of(context, listen: false).data;
      if (data.shifts.isNotEmpty) {
        final String workingId =
            data.workingShifts.isNotEmpty
                ? data.workingShifts.first.id
                : data.shifts.first.id;
        final String offId =
            data.offShifts.isNotEmpty ? data.offShifts.first.id : workingId;
        _sequence = <String>[workingId, workingId, offId, offId];
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _chooseShift({int? replaceIndex}) async {
    final AppController controller = AppScope.of(context, listen: false);
    final String? chosen = await showShiftPickerSheet(
      context,
      shifts: controller.data.shifts,
      title: replaceIndex == null ? '添加一天' : '第 ${replaceIndex + 1} 天改成',
      subtitle: replaceIndex == null ? '选择这一天安排哪种班次。' : '选择替换后的班次类型。',
      selectedId: replaceIndex == null ? null : _sequence[replaceIndex],
    );
    if (chosen == null || !mounted) return;
    setState(() {
      if (replaceIndex == null) {
        _sequence.add(chosen);
      } else {
        _sequence[replaceIndex] = chosen;
      }
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final AppController controller = AppScope.of(context, listen: false);
    final String name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '先给这套轮班起个名字吧。');
      return;
    }
    if (name.length > 20) {
      setState(() => _error = '模板名称请控制在 20 个字以内。');
      return;
    }
    if (_sequence.isEmpty) {
      setState(() => _error = '至少添加一天，才能组成一个循环。');
      return;
    }
    if (_sequence.any((String id) => controller.data.shiftById(id) == null)) {
      setState(() => _error = '有班次类型已被移除，请重新选择这一天。');
      return;
    }
    if (_sequence.length > 60) {
      setState(() => _error = '一个周期最多 60 天；可以把重复节奏拆成多段。');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final RotationTemplate template = RotationTemplate(
      id:
          widget.existing?.id ??
          'tpl_custom_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      sequence: List<String>.unmodifiable(_sequence),
      builtIn: widget.existing?.builtIn ?? false,
    );
    await controller.saveTemplate(template);
    if (!mounted) return;
    Navigator.of(context).pop(template);
  }

  @override
  Widget build(BuildContext context) {
    final AppController controller = AppScope.of(context);
    final ThemeData theme = Theme.of(context);
    final List<ShiftType> shifts = controller.data.shifts;
    final Map<String, ShiftType> lookup = <String, ShiftType>{
      for (final ShiftType shift in shifts) shift.id: shift,
    };
    final int workingDays =
        _sequence.where((String id) => lookup[id]?.isOff == false).length;
    final int cycleMinutes = _sequence.fold<int>(
      0,
      (int total, String id) => total + (lookup[id]?.workMinutes ?? 0),
    );
    final bool active = controller.data.activeTemplateId == widget.existing?.id;

    final String typedName = _nameController.text.trim();
    final String previewName = typedName.isEmpty ? '我的轮班节奏' : typedName;
    final String previewSubtitle =
        '${_sequence.length} 天循环 · $workingDays 个工作日 · ${formatHours(cycleMinutes)}';

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 68,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: AppBackButton(onTap: () => Navigator.of(context).maybePop()),
        ),
        title: Text(
          _isNew ? '新建模板' : '编辑模板',
          style: theme.textTheme.titleLarge,
        ),
        actions: const <Widget>[SizedBox(width: 16)],
      ),
      body: EditorBackdrop(
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                EditorHeroCard(
                  eyebrow: '轮班节奏预览',
                  tag: active ? '正在使用' : (_isNew ? '新模板' : '自定义'),
                  title: previewName,
                  titleKey: const ValueKey<String>('template-preview-name'),
                  subtitle: previewSubtitle,
                  leading: Container(
                    width: 68,
                    height: 68,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1D9A8),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.28),
                      ),
                      boxShadow: const <BoxShadow>[
                        BoxShadow(
                          color: Color(0x3320302A),
                          blurRadius: 14,
                          offset: Offset(0, 7),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.event_repeat_rounded,
                      size: 32,
                      color: Color(0xFF6A4B16),
                    ),
                  ),
                ),
                if (active) ...<Widget>[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.sage,
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(
                        color: AppColors.forest.withValues(alpha: 0.10),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.sync_rounded,
                            size: 17,
                            color: AppColors.forest,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '这是正在使用的模板，保存后会立即重排班表（单日调整保留）。',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.forest,
                              height: 1.45,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                EditorPanel(
                  icon: Icons.edit_note_rounded,
                  title: '给循环起个名字',
                  caption: '名字只属于你，之后随时可以修改。',
                  child: TextField(
                    key: const ValueKey<String>('template-name-field'),
                    controller: _nameController,
                    maxLength: 20,
                    textInputAction: TextInputAction.done,
                    decoration: editorInputDecoration(
                      hintText: '例如：做四休二、我的早班节奏',
                      prefixIcon: Icons.drive_file_rename_outline_rounded,
                    ),
                    onChanged: (_) {
                      setState(() {
                        _error = null;
                      });
                    },
                  ),
                ),
                const SizedBox(height: 14),
                EditorPanel(
                  icon: Icons.loop_rounded,
                  title: '排一个循环节奏',
                  caption: '一个周期结束后，从第 1 天重新开始。点某天可以替换班次。',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (_sequence.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                            child: Text(
                              '还没有班次，点击下方“添加一天”。',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 13,
                          children: _sequence
                              .asMap()
                              .entries
                              .map((MapEntry<int, String> entry) {
                                final ShiftType? shift = lookup[entry.value];
                                if (shift == null) {
                                  return const SizedBox.shrink();
                                }
                                return _CycleDayCell(
                                  index: entry.key,
                                  shift: shift,
                                  onTap:
                                      () =>
                                          _chooseShift(replaceIndex: entry.key),
                                  onRemove:
                                      _sequence.length <= 1
                                          ? null
                                          : () => setState(
                                            () => _sequence.removeAt(entry.key),
                                          ),
                                );
                              })
                              .toList(growable: false),
                        ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 13),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: OutlinedButton.icon(
                              key: const ValueKey<String>('add-cycle-day'),
                              onPressed: () => _chooseShift(),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 46),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                backgroundColor: const Color(0xFFF8F2E8),
                                side: const BorderSide(
                                  color: Color(0xFFE3D7C5),
                                ),
                              ),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('添加一天'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: <Widget>[
                              Text(
                                '${_sequence.length} 天循环',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: AppColors.forest,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$workingDays 个工作日 · ${formatHours(cycleMinutes)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 10.5,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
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
                const SizedBox(height: 15),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE8DDCD)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.amber.withValues(alpha: 0.24),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.lightbulb_outline_rounded,
                          size: 18,
                          color: Color(0xFF815B14),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '需要新的班次类型？到「设置 → 班次类型」里添加名称、颜色、起止时间和到岗通知，再回来编排这套模板。',
                          style: theme.textTheme.bodySmall?.copyWith(
                            height: 1.55,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: EditorSaveBar(
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const ValueKey<String>('save-template'),
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.check_rounded, size: 20),
            label: Text(_saving ? '正在保存…' : '保存模板'),
          ),
        ),
      ),
    );
  }
}

class _CycleDayCell extends StatelessWidget {
  const _CycleDayCell({
    required this.index,
    required this.shift,
    required this.onTap,
    required this.onRemove,
  });

  final int index;
  final ShiftType shift;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 67,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Column(
            children: <Widget>[
              Text(
                '第 ${index + 1} 天',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontSize: 10.5,
                  color: AppColors.inkSoft,
                ),
              ),
              const SizedBox(height: 5),
              Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: ValueKey<String>('cycle-day-$index'),
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: Column(
                      children: <Widget>[
                        ShiftGlyph(shift: shift, size: 44, radius: 14),
                        const SizedBox(height: 4),
                        Text(
                          shift.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(
                            color: AppColors.ink,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (onRemove != null)
            Positioned(
              top: -6,
              right: 0,
              child: Semantics(
                button: true,
                label: '移除第 ${index + 1} 天',
                child: InkResponse(
                  key: ValueKey<String>('remove-cycle-day-$index'),
                  onTap: onRemove,
                  radius: 18,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: AppColors.paper,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 12,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
