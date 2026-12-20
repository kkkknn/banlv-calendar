import 'package:flutter/material.dart';

import '../data/reminder_gateway.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'shift_types_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.onOpenRoster});

  final VoidCallback onOpenRoster;

  Future<void> _pickStandardHours(
    BuildContext context,
    AppController controller,
  ) async {
    const List<int> options = <int>[360, 420, 450, 480, 540, 600, 720];
    final int? picked = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      builder: (BuildContext context) {
        final int current = controller.data.settings.standardDailyMinutes;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            22,
            12,
            22,
            22 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SheetHandle(),
              Text('每日标准工时', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 5),
              Text(
                '单日实际工时超过这个时长，超出的部分会统计为加班。',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
              ),
              const SizedBox(height: 15),
              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: options
                    .map((int minutes) {
                      final bool selected = minutes == current;
                      final String label =
                          minutes == 450 ? '7.5 小时' : '${minutes ~/ 60} 小时';
                      return ChoiceChip(
                        key: ValueKey<String>('standard-$minutes'),
                        label: Text(label),
                        selected: selected,
                        showCheckmark: false,
                        selectedColor: AppColors.forest,
                        backgroundColor: AppColors.surface,
                        labelStyle: TextStyle(
                          color: selected ? AppColors.white : AppColors.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                        side: BorderSide(
                          color:
                              selected ? AppColors.forest : AppColors.divider,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                        onSelected: (_) => Navigator.of(context).pop(minutes),
                      );
                    })
                    .toList(growable: false),
              ),
            ],
          ),
        );
      },
    );
    if (picked == null || !context.mounted) return;
    await controller.saveSettings(
      controller.data.settings.copyWith(standardDailyMinutes: picked),
    );
  }

  Future<void> _pickNightWindow(
    BuildContext context,
    AppController controller,
  ) async {
    final _NightRange? picked = await showModalBottomSheet<_NightRange>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder:
          (BuildContext context) => _NightWindowSheet(
            initialStart: controller.data.settings.nightStartMinute,
            initialEnd: controller.data.settings.nightEndMinute,
          ),
    );
    if (picked == null || !context.mounted) return;
    await controller.saveSettings(
      controller.data.settings.copyWith(
        nightStartMinute: picked.start,
        nightEndMinute: picked.end,
      ),
    );
  }

  Future<void> _reset(BuildContext context, AppController controller) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder:
          (BuildContext context) => AlertDialog(
            icon: const Icon(
              Icons.restart_alt_rounded,
              color: AppColors.danger,
              size: 30,
            ),
            title: const Text('清除本机数据？'),
            content: const Text(
              '你的轮班、自定义班次、单日调整和统计口径都会恢复初始状态，已安排的提醒也会取消。这个操作无法撤销。',
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('先不清理'),
              ),
              TextButton(
                key: const ValueKey<String>('confirm-reset'),
                onPressed: () => Navigator.of(context).pop(true),
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                child: const Text('清除并重新开始'),
              ),
            ],
          ),
    );
    if (confirmed != true) return;
    await controller.resetAll();
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('已恢复初始状态，可以重新安排你的节奏了。')));
    }
  }

  String _formatNextReminder(DateTime? value) {
    if (value == null) return '';
    return '${value.month}月${value.day}日 ${twoDigits(value.hour)}:${twoDigits(value.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final AppController controller = AppScope.of(context);
    final AppData data = controller.data;
    final ReminderStatus status = controller.reminderStatus;
    final ThemeData theme = Theme.of(context);
    final String nightRange =
        '${formatClockMinute(data.settings.nightStartMinute)} – ${data.settings.nightEndMinute <= data.settings.nightStartMinute ? '次日 ' : ''}${formatClockMinute(data.settings.nightEndMinute)}';

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const PageHeader(title: '设置', subtitle: '把班刻，调成顺手的节奏。'),
          const SizedBox(height: 20),
          const _GroupTitle('排班与班次'),
          const SizedBox(height: 8),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                _SettingRow(
                  icon: Icons.palette_outlined,
                  tint: AppColors.terraSoft,
                  accent: AppColors.danger,
                  title: '班次类型',
                  subtitle:
                      '${data.workingShifts.length} 种工作班 · ${data.offShifts.length} 种休息',
                  onTap:
                      () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder:
                              (BuildContext context) =>
                                  const ShiftTypesScreen(),
                        ),
                      ),
                ),
                const _RowDivider(),
                _SettingRow(
                  icon: Icons.event_repeat_rounded,
                  tint: AppColors.sage,
                  accent: AppColors.forest,
                  title: '轮班模板与当前班表',
                  subtitle:
                      data.hasActiveSchedule
                          ? '${data.activeTemplate!.name} · 每 ${data.activeTemplate!.sequence.length} 天循环'
                          : '还没有启用轮班',
                  onTap: onOpenRoster,
                ),
              ],
            ),
          ),
          const SizedBox(height: 21),
          const _GroupTitle('统计口径'),
          const SizedBox(height: 8),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                _SettingRow(
                  icon: Icons.timelapse_rounded,
                  tint: const Color(0xFFE7F0E5),
                  accent: AppColors.forest,
                  title: '每日标准工时',
                  subtitle: '超出部分计为加班',
                  trailing: Text(
                    formatMinutesAsClock(data.settings.standardDailyMinutes),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: AppColors.forest,
                    ),
                  ),
                  onTap: () => _pickStandardHours(context, controller),
                ),
                const _RowDivider(),
                _SettingRow(
                  icon: Icons.nightlight_round,
                  tint: const Color(0xFFE8EAF7),
                  accent: const Color(0xFF4053A0),
                  title: '夜间时段',
                  subtitle: '统计夜班次数与时长',
                  trailing: Text(
                    nightRange,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: AppColors.forest,
                      fontSize: 13,
                    ),
                  ),
                  onTap: () => _pickNightWindow(context, controller),
                ),
              ],
            ),
          ),
          const SizedBox(height: 21),
          Row(
            children: <Widget>[
              const Expanded(child: _GroupTitle('到岗提醒')),
              if (!status.supported)
                Text(
                  '仅 Android 支持',
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                ),
            ],
          ),
          const SizedBox(height: 8),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                _SettingRow(
                  key: const ValueKey<String>('notification-permission-row'),
                  icon: Icons.notifications_active_outlined,
                  tint:
                      status.notificationsEnabled
                          ? AppColors.sage
                          : AppColors.paperDeep,
                  accent:
                      status.notificationsEnabled
                          ? AppColors.forest
                          : AppColors.inkSoft,
                  title: '通知权限',
                  subtitle:
                      !status.supported
                          ? '当前平台不启用本机通知'
                          : status.notificationsEnabled
                          ? '已允许班刻发送到岗通知'
                          : '点击开启，不错过即将开始的班次',
                  trailing: _StatusPill(
                    enabled: status.notificationsEnabled,
                    enabledText: '已开启',
                    disabledText: status.supported ? '去开启' : '不可用',
                  ),
                  onTap:
                      !status.supported
                          ? null
                          : () async {
                            if (status.notificationsEnabled) {
                              await controller.openNotificationSettings();
                            } else {
                              await controller.requestNotificationPermission();
                            }
                          },
                ),
                const _RowDivider(),
                _SettingRow(
                  key: const ValueKey<String>('exact-alarm-row'),
                  icon: Icons.alarm_on_rounded,
                  tint:
                      status.exactAlarmAllowed
                          ? AppColors.sage
                          : AppColors.amber.withValues(alpha: 0.25),
                  accent:
                      status.exactAlarmAllowed
                          ? AppColors.forest
                          : const Color(0xFF815B14),
                  title: '准时送达',
                  subtitle:
                      !status.supported
                          ? '需要 Android 本机提醒支持'
                          : status.exactAlarmAllowed
                          ? '系统允许在设定时刻发送提醒'
                          : '允许精确闹钟，避免省电策略让提醒延后',
                  trailing: _StatusPill(
                    enabled: status.exactAlarmAllowed,
                    enabledText: '已允许',
                    disabledText: status.supported ? '去允许' : '不可用',
                    warning: true,
                  ),
                  onTap:
                      !status.supported
                          ? null
                          : () async {
                            await controller.openExactAlarmSettings();
                          },
                ),
                const _RowDivider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.paperDeep.withValues(alpha: 0.56),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.schedule_send_outlined,
                          size: 19,
                          color: AppColors.inkSoft,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              status.plannedCount > 0
                                  ? '已安排 ${status.plannedCount} 次未来提醒'
                                  : '暂无待发送的未来提醒',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              status.nextTriggerAt != null
                                  ? '下一次：${_formatNextReminder(status.nextTriggerAt)} · 提醒时间可在班次类型里单独设置'
                                  : status.supported
                                  ? '给班次设置提前提醒并启用轮班后，会自动在这里排好。'
                                  : '系统通知会在班次开始前，按你为每种班次设置的提前量送达。',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 11.3,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (status.supported && !status.notificationsEnabled)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(11, 0, 11, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        TextButton.icon(
                          key: const ValueKey<String>(
                            'open-notification-settings',
                          ),
                          onPressed:
                              () => controller.openNotificationSettings(),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: const Size(0, 32),
                            textStyle: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          icon: const Icon(Icons.settings_outlined, size: 14),
                          label: const Text('打开系统通知设置'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 21),
          const _GroupTitle('数据与隐私'),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const IconOrb(
                      icon: Icons.lock_outline_rounded,
                      color: AppColors.sage,
                      iconColor: AppColors.forest,
                      size: 42,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '所有数据只在这一台手机',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '没有账号，没有订阅，没有广告，也不需要 Google Play。排班记录保存在应用私有空间，提醒全部在本机计算与发送。',
                            style: theme.textTheme.bodySmall?.copyWith(
                              height: 1.58,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Divider(),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const ValueKey<String>('reset-all-data'),
                    onPressed: () => _reset(context, controller),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 7,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    icon: const Icon(Icons.restart_alt_rounded, size: 17),
                    label: const Text('清除本机数据并重新开始'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),
          Center(
            child: Column(
              children: <Widget>[
                const AppLogo(size: 27),
                const SizedBox(height: 8),
                Text(
                  '班刻 1.0.0 · 原创离线排班日历',
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                ),
                const SizedBox(height: 3),
                Text(
                  '把日子，排成自己喜欢的节奏。',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 10.5,
                    color: AppColors.inkFaint,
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

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          letterSpacing: 0.8,
          fontWeight: FontWeight.w700,
          color: AppColors.inkSoft,
        ),
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(padding: EdgeInsets.only(left: 65), child: Divider());
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    super.key,
    required this.icon,
    required this.tint,
    required this.accent,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final Color tint;
  final Color accent;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 13, 10, 13),
          child: Row(
            children: <Widget>[
              IconOrb(icon: icon, color: tint, iconColor: accent, size: 38),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: 8),
                trailing!,
              ],
              if (onTap != null)
                const Padding(
                  padding: EdgeInsets.only(left: 2),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.inkFaint,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.enabled,
    required this.enabledText,
    required this.disabledText,
    this.warning = false,
  });

  final bool enabled;
  final String enabledText;
  final String disabledText;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final Color bg =
        enabled
            ? AppColors.sage
            : (warning
                ? AppColors.amber.withValues(alpha: 0.24)
                : AppColors.terraSoft);
    final Color fg =
        enabled
            ? AppColors.forest
            : (warning ? const Color(0xFF7A5714) : AppColors.danger);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        enabled ? enabledText : disabledText,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: fg,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _NightRange {
  const _NightRange(this.start, this.end);

  final int start;
  final int end;
}

class _NightWindowSheet extends StatefulWidget {
  const _NightWindowSheet({
    required this.initialStart,
    required this.initialEnd,
  });

  final int initialStart;
  final int initialEnd;

  @override
  State<_NightWindowSheet> createState() => _NightWindowSheetState();
}

class _NightWindowSheetState extends State<_NightWindowSheet> {
  late int _start;
  late int _end;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start = widget.initialStart;
    _end = widget.initialEnd;
  }

  Future<void> _pick({required bool start}) async {
    final int value = start ? _start : _end;
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: value ~/ 60, minute: value % 60),
      helpText: start ? '夜间时段开始' : '夜间时段结束',
      cancelText: '取消',
      confirmText: '选好了',
      builder:
          (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (start) {
        _start = clockMinute(picked.hour, picked.minute);
      } else {
        _end = clockMinute(picked.hour, picked.minute);
      }
      _error = null;
    });
  }

  void _confirm() {
    if (_start == _end) {
      setState(() => _error = '开始和结束时间不能相同，否则夜间时段无法计算。');
      return;
    }
    Navigator.of(context).pop(_NightRange(_start, _end));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool crosses = _end <= _start;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        22,
        12,
        22,
        22 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SheetHandle(),
          Text('夜间时段', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 5),
          Text(
            '班次与这段时间的重叠部分计为夜班工时；重叠满 2 小时，才计为一次夜班。',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              Expanded(
                child: _NightTimeButton(
                  label: '开始',
                  minute: _start,
                  onTap: () => _pick(start: true),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 9),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 19,
                  color: AppColors.inkFaint,
                ),
              ),
              Expanded(
                child: _NightTimeButton(
                  label: crosses ? '结束 · 次日' : '结束',
                  minute: _end,
                  onTap: () => _pick(start: false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.sage.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.nightlight_round,
                  size: 15,
                  color: AppColors.forest,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    '每天 ${formatClockMinute(_start)} 至 ${crosses ? '次日 ' : ''}${formatClockMinute(_end)} 视为夜间',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.forest,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const ValueKey<String>('confirm-night-window'),
              onPressed: _confirm,
              child: const Text('保存夜间时段'),
            ),
          ),
        ],
      ),
    );
  }
}

class _NightTimeButton extends StatelessWidget {
  const _NightTimeButton({
    required this.label,
    required this.minute,
    required this.onTap,
  });

  final String label;
  final int minute;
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
          padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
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
                      formatClockMinute(minute),
                      style: tabularStyle(
                        theme.textTheme.headlineMedium,
                      ).copyWith(fontSize: 24),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.schedule_rounded,
                size: 18,
                color: AppColors.inkFaint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
