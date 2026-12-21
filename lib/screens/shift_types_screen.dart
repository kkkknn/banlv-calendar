import 'package:flutter/material.dart';

import '../domain/statistics.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'shift_type_editor_screen.dart';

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
