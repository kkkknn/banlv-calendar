import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'apply_template_sheet.dart';
import 'shift_types_screen.dart';
import 'template_editor_screen.dart';

class RosterScreen extends StatelessWidget {
  const RosterScreen({super.key});

  Future<void> _editTemplate(
    BuildContext context,
    AppController controller,
    RotationTemplate? template,
  ) async {
    final bool wasNew = template == null;
    final RotationTemplate? saved = await Navigator.of(
      context,
    ).push<RotationTemplate>(
      MaterialPageRoute<RotationTemplate>(
        builder:
            (BuildContext context) => TemplateEditorScreen(existing: template),
      ),
    );
    if (saved == null || !context.mounted) return;
    if (wasNew) {
      final bool? applied = await showApplyTemplateSheet(
        context,
        controller,
        saved,
      );
      if (applied == true && context.mounted) {
        _showAppliedSnack(context, saved.name);
      }
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('已保存《${saved.name}》')));
    }
  }

  Future<void> _apply(
    BuildContext context,
    AppController controller,
    RotationTemplate template,
  ) async {
    final bool? applied = await showApplyTemplateSheet(
      context,
      controller,
      template,
    );
    if (applied == true && context.mounted) {
      _showAppliedSnack(context, template.name);
    }
  }

  void _showAppliedSnack(BuildContext context, String name) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('已按《$name》铺好班表，去日历看看。'),
          duration: const Duration(seconds: 3),
        ),
      );
  }

  Future<void> _deleteTemplate(
    BuildContext context,
    AppController controller,
    RotationTemplate template,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder:
          (BuildContext context) => AlertDialog(
            title: const Text('删除这套模板？'),
            content: Text('《${template.name}》会从模板列表中移除，已经排在日历上的班次不受影响。'),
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
    if (confirmed != true) return;
    final bool removed = await controller.deleteTemplate(template.id);
    if (!context.mounted) return;
    if (!removed) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('正在使用中的模板不能删除。')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppController controller = AppScope.of(context);
    final AppData data = controller.data;
    final ThemeData theme = Theme.of(context);
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const PageHeader(title: '轮班', subtitle: '选一套节奏，让日历自己排好。'),
          const SizedBox(height: 20),
          if (data.hasActiveSchedule)
            _ActiveRosterCard(
              data: data,
              onAdjust: () => _apply(context, controller, data.activeTemplate!),
            )
          else if (data.templates.isEmpty)
            _EmptyRosterCard(
              onCreate: () => _editTemplate(context, controller, null),
            )
          else
            _NoActiveRosterCard(
              onChoose: () {
                if (data.templates.isNotEmpty) {
                  _apply(context, controller, data.templates.first);
                }
              },
            ),
          const SizedBox(height: 25),
          SectionHeading(
            title: '轮班模板',
            caption:
                data.templates.isEmpty
                    ? '还没有模板，创建你的第一套轮班节奏。'
                    : '选一套直接铺班，或按自己的节奏新建。',
            trailing: TextButton.icon(
              key: const ValueKey<String>('new-template-button'),
              onPressed: () => _editTemplate(context, controller, null),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('新建'),
            ),
          ),
          const SizedBox(height: 10),
          ...data.templates.map((RotationTemplate template) {
            final bool active = data.activeTemplateId == template.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _TemplateCard(
                key: ValueKey<String>('template-${template.id}'),
                template: template,
                data: data,
                active: active,
                onApply: () => _apply(context, controller, template),
                onEdit: () => _editTemplate(context, controller, template),
                onDelete:
                    active
                        ? null
                        : () => _deleteTemplate(context, controller, template),
              ),
            );
          }),
          const SizedBox(height: 13),
          AppCard(
            key: const ValueKey<String>('open-shift-types'),
            onTap:
                () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (BuildContext context) => const ShiftTypesScreen(),
                  ),
                ),
            padding: const EdgeInsets.fromLTRB(15, 14, 13, 14),
            child: Row(
              children: <Widget>[
                const IconOrb(
                  icon: Icons.palette_outlined,
                  color: AppColors.terraSoft,
                  iconColor: AppColors.danger,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('班次类型', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        '${data.workingShifts.length} 种工作班 · ${data.offShifts.length} 种休息 · 调整名称、颜色、时间与提醒',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.inkFaint,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyRosterCard extends StatelessWidget {
  const _EmptyRosterCard({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.sage,
      border: false,
      padding: const EdgeInsets.all(19),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const IconOrb(
            icon: Icons.event_repeat_rounded,
            color: AppColors.surface,
            iconColor: AppColors.forest,
            size: 46,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('还没有轮班模板', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  '现在不预置模板了。按自己的上下班节奏，新建一套循环。',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.forest,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 11),
                FilledButton.icon(
                  key: const ValueKey<String>('create-first-template'),
                  onPressed: onCreate,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text(
                    '新建我的第一套模板',
                    style: TextStyle(fontSize: 13),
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

class _NoActiveRosterCard extends StatelessWidget {
  const _NoActiveRosterCard({required this.onChoose});

  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.sage,
      border: false,
      padding: const EdgeInsets.all(19),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const IconOrb(
            icon: Icons.event_repeat_rounded,
            color: AppColors.surface,
            iconColor: AppColors.forest,
            size: 46,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('还没有启用轮班', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  '选一套模板并设定开始日期，日历会自动铺满班次。',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.forest,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 11),
                FilledButton.icon(
                  onPressed: onChoose,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                  ),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                  label: const Text('从第一套模板开始', style: TextStyle(fontSize: 13)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveRosterCard extends StatelessWidget {
  const _ActiveRosterCard({required this.data, required this.onAdjust});

  final AppData data;
  final VoidCallback onAdjust;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final RotationTemplate template = data.activeTemplate!;
    final DateTime anchor = data.anchor!;
    final int overrideCount = data.overrides.length;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.forest,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x25204C41),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '正在使用',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.amber,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
              const Spacer(),
              Icon(
                Icons.event_repeat_rounded,
                size: 22,
                color: AppColors.white.withValues(alpha: 0.55),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            template.name,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: AppColors.white,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '自 ${anchor.year}年${anchor.month}月${anchor.day}日 起 · 每 ${template.sequence.length} 天循环',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.white.withValues(alpha: 0.68),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: template.sequence
                .map((String id) {
                  final ShiftType? shift = data.shiftById(id);
                  if (shift == null) return const SizedBox.shrink();
                  return Container(
                    width: 31,
                    height: 31,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Color(shift.colorValue),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      shift.shortLabel,
                      style: TextStyle(
                        color: shiftForeground(shift.colorValue),
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  );
                })
                .toList(growable: false),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  overrideCount == 0 ? '尚无单日调整' : '已保留 $overrideCount 处单日调整',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.white.withValues(alpha: 0.65),
                    fontSize: 11.5,
                  ),
                ),
              ),
              TextButton.icon(
                key: const ValueKey<String>('adjust-active-template'),
                onPressed: onAdjust,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.white,
                  backgroundColor: Colors.white.withValues(alpha: 0.11),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 9,
                  ),
                  minimumSize: const Size(0, 38),
                ),
                icon: const Icon(Icons.tune_rounded, size: 16),
                label: const Text(
                  '调整',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    super.key,
    required this.template,
    required this.data,
    required this.active,
    required this.onApply,
    required this.onEdit,
    required this.onDelete,
  });

  final RotationTemplate template;
  final AppData data;
  final bool active;
  final VoidCallback onApply;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int working =
        template.sequence
            .where((String id) => data.shiftById(id)?.isOff == false)
            .length;
    return AppCard(
      onTap: onApply,
      padding: const EdgeInsets.fromLTRB(17, 15, 13, 10),
      radius: 24,
      border: true,
      color: active ? const Color(0xFFF8FBF6) : AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        template.name,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color:
                            active
                                ? AppColors.sage
                                : AppColors.paperDeep.withValues(alpha: 0.66),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        active ? '使用中' : (template.builtIn ? '内置' : '我的'),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: active ? AppColors.forest : AppColors.inkSoft,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                size: 19,
                color: active ? AppColors.forest : AppColors.inkFaint,
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            child: Row(
              children: template.sequence
                  .asMap()
                  .entries
                  .map((MapEntry<int, String> entry) {
                    final ShiftType? shift = data.shiftById(entry.value);
                    if (shift == null) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(right: 5),
                      child: Tooltip(
                        message: '第 ${entry.key + 1} 天 · ${shift.name}',
                        child: Container(
                          width: 32,
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Color(shift.colorValue),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            shift.shortLabel,
                            style: TextStyle(
                              color: shiftForeground(shift.colorValue),
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ),
                    );
                  })
                  .toList(growable: false),
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${template.sequence.length} 天循环 · $working 个工作日',
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
                ),
              ),
              TextButton.icon(
                key: ValueKey<String>('edit-template-${template.id}'),
                onPressed: onEdit,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.inkSoft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 34),
                  textStyle: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                icon: const Icon(Icons.edit_outlined, size: 14),
                label: const Text('编辑节奏'),
              ),
              if (onDelete != null)
                IconButton(
                  tooltip: '删除模板',
                  onPressed: onDelete,
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(
                    width: 34,
                    height: 34,
                  ),
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AppColors.inkFaint,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
