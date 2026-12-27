import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/home_widget_gateway.dart';
import '../data/local_store.dart';
import '../data/reminder_gateway.dart';
import '../domain/reminder_planner.dart';
import '../domain/widget_snapshot.dart';
import '../models/models.dart';

class AppController extends ChangeNotifier {
  AppController({
    LocalStore? store,
    ReminderGateway? reminders,
    HomeWidgetGateway? homeWidgets,
    DateTime Function()? clock,
  }) : _store = store ?? LocalStore(),
       _reminders = reminders ?? createPlatformReminderGateway(),
       _homeWidgets = homeWidgets ?? createPlatformHomeWidgetGateway(),
       _clock = clock ?? DateTime.now;

  final LocalStore _store;
  final ReminderGateway _reminders;
  final HomeWidgetGateway _homeWidgets;
  final DateTime Function() _clock;

  AppData data = AppData.defaults();
  ReminderStatus reminderStatus = ReminderStatus.unsupported;
  bool loaded = false;
  bool reminderSyncFailed = false;
  int _memoSequence = 0;

  DateTime get now => _clock();

  Future<void> initialize() async {
    final saved = await _store.load();
    if (saved != null) data = saved;
    loaded = true;
    notifyListeners();
    await Future.wait<void>(<Future<void>>[syncHomeWidget(), syncReminders()]);
  }

  Future<void> _commit(
    AppData next, {
    bool syncSchedule = true,
    bool syncWidget = true,
  }) async {
    data = next;
    notifyListeners();
    try {
      await _store.save(next);
    } catch (error) {
      debugPrint('班刻：保存失败（$error）');
    }
    // Reminder plan and home-widget snapshot are independent native stores.
    // A memo edit only needs to refresh the widget (so its 当日备忘 stays
    // current); it does not rebuild or re-arm the notification plan.
    await Future.wait<void>(<Future<void>>[
      if (syncSchedule) syncReminders(),
      if (syncWidget) syncHomeWidget(),
    ]);
  }

  Future<void> addMemo(DateTime date, String text) async {
    final String trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final String key = dateKey(date);
    final DayMemo memo = DayMemo(
      id: 'memo_${_clock().microsecondsSinceEpoch}_${_memoSequence++}',
      text: trimmed,
      createdAtMs: _clock().millisecondsSinceEpoch,
    );
    final Map<String, List<DayMemo>> next = Map<String, List<DayMemo>>.from(
      data.memos,
    );
    next[key] = <DayMemo>[...?next[key], memo];
    await _commit(data.copyWith(memos: next), syncSchedule: false);
  }

  Future<void> setMemoDone(DateTime date, String id, bool done) async {
    final String key = dateKey(date);
    final List<DayMemo>? current = data.memos[key];
    if (current == null) return;
    final Map<String, List<DayMemo>> next = Map<String, List<DayMemo>>.from(
      data.memos,
    );
    next[key] = current
        .map((DayMemo memo) => memo.id == id ? memo.copyWith(done: done) : memo)
        .toList(growable: false);
    await _commit(data.copyWith(memos: next), syncSchedule: false);
  }

  Future<void> removeMemo(DateTime date, String id) async {
    final String key = dateKey(date);
    final List<DayMemo>? current = data.memos[key];
    if (current == null) return;
    final List<DayMemo> remaining = current
        .where((DayMemo memo) => memo.id != id)
        .toList(growable: false);
    final Map<String, List<DayMemo>> next = Map<String, List<DayMemo>>.from(
      data.memos,
    );
    if (remaining.isEmpty) {
      next.remove(key);
    } else {
      next[key] = remaining;
    }
    await _commit(data.copyWith(memos: next), syncSchedule: false);
  }

  /// Pushes a precomputed rolling calendar to Android's native AppWidget.
  /// Failures never block saving or reminders.
  Future<void> syncHomeWidget() async {
    try {
      await _homeWidgets.sync(jsonEncode(buildWidgetSnapshot(data, _clock())));
    } catch (error) {
      debugPrint('班刻：桌面卡片同步失败（$error）');
    }
  }

  Future<void> syncReminders() async {
    final now = _clock();
    final plan = ReminderPlanner.upcoming(
      data,
      now,
    ).map((item) => item.toNativePlan()).toList(growable: false);
    try {
      reminderStatus = await _reminders.sync(plan);
      reminderSyncFailed = false;
    } catch (error) {
      reminderSyncFailed = true;
      debugPrint('班刻：提醒同步失败（$error）');
    }
    notifyListeners();
  }

  Future<ReminderStatus> refreshReminderStatus() async {
    try {
      reminderStatus = await _reminders.status();
    } catch (_) {
      reminderStatus = ReminderStatus.unsupported;
    }
    notifyListeners();
    return reminderStatus;
  }

  Future<bool> requestNotificationPermission() async {
    final granted = await _reminders.requestNotificationPermission();
    await refreshReminderStatus();
    return granted;
  }

  Future<void> openNotificationSettings() async {
    await _reminders.openNotificationSettings();
    await refreshReminderStatus();
  }

  Future<void> applyTemplate(String templateId, DateTime anchor) async {
    await _commit(
      data.copyWith(activeTemplateId: templateId, anchorDate: dateKey(anchor)),
    );
  }

  Future<void> setOverride(DateTime date, String? shiftId) async {
    final next = Map<String, String?>.from(data.overrides);
    next[dateKey(date)] = shiftId;
    await _commit(data.copyWith(overrides: next));
  }

  Future<void> restoreToTemplate(DateTime date) async {
    final next = Map<String, String?>.from(data.overrides)
      ..remove(dateKey(date));
    await _commit(data.copyWith(overrides: next));
  }

  Future<void> saveShiftType(ShiftType type) async {
    final next = List<ShiftType>.from(data.shifts);
    final index = next.indexWhere((item) => item.id == type.id);
    if (index == -1) {
      next.add(type);
    } else {
      next[index] = type;
    }
    await _commit(data.copyWith(shifts: next));
  }

  bool shiftTypeInUse(String id) {
    return data.templates.any((template) => template.sequence.contains(id)) ||
        data.overrides.values.contains(id);
  }

  Future<bool> deleteShiftType(String id) async {
    final target = data.shiftById(id);
    if (target == null) return true;
    if (target.builtIn || shiftTypeInUse(id)) return false;
    await _commit(
      data.copyWith(shifts: data.shifts.where((s) => s.id != id).toList()),
    );
    return true;
  }

  Future<void> saveTemplate(RotationTemplate template) async {
    final next = List<RotationTemplate>.from(data.templates);
    final index = next.indexWhere((item) => item.id == template.id);
    if (index == -1) {
      next.add(template);
    } else {
      next[index] = template;
    }
    await _commit(data.copyWith(templates: next));
  }

  Future<bool> deleteTemplate(String id) async {
    final target = data.templateById(id);
    if (target == null) return true;
    if (data.activeTemplateId == id) return false;
    await _commit(
      data.copyWith(
        templates: data.templates.where((t) => t.id != id).toList(),
      ),
    );
    return true;
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _commit(data.copyWith(settings: settings));
  }

  Future<void> resetAll() async {
    await _store.clear();
    await _commit(AppData.defaults());
  }

  @override
  void dispose() {
    final ReminderGateway reminders = _reminders;
    if (reminders is WebReminderGateway) reminders.dispose();
    super.dispose();
  }
}
