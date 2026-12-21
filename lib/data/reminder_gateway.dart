import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';

import 'web_notification_bridge.dart' show createWebNotificationBridge;
import 'web_notification_bridge_base.dart';

class ReminderStatus {
  const ReminderStatus({
    required this.supported,
    required this.notificationsEnabled,
    required this.plannedCount,
    required this.nextTriggerAt,
  });

  final bool supported;
  final bool notificationsEnabled;
  final int plannedCount;
  final DateTime? nextTriggerAt;

  static const ReminderStatus unsupported = ReminderStatus(
    supported: false,
    notificationsEnabled: false,
    plannedCount: 0,
    nextTriggerAt: null,
  );

  factory ReminderStatus.fromMap(Map<Object?, Object?> map) {
    final nextMs = (map['nextTriggerAtMs'] as num?)?.toInt();
    return ReminderStatus(
      supported: map['supported'] as bool? ?? false,
      notificationsEnabled: map['notificationsEnabled'] as bool? ?? false,
      plannedCount: (map['plannedCount'] as num?)?.toInt() ?? 0,
      nextTriggerAt:
          nextMs == null ? null : DateTime.fromMillisecondsSinceEpoch(nextMs),
    );
  }
}

abstract class ReminderGateway {
  Future<ReminderStatus> sync(List<Map<String, dynamic>> plan);
  Future<ReminderStatus> status();
  Future<bool> requestNotificationPermission();
  Future<bool> openNotificationSettings();
}

/// Android uses the local notification channel; browsers use the Notification
/// API while the page is open. Other desktop targets safely report unsupported.
ReminderGateway createPlatformReminderGateway() =>
    kIsWeb ? WebReminderGateway() : MethodChannelReminderGateway();

class MethodChannelReminderGateway implements ReminderGateway {
  static const MethodChannel _channel = MethodChannel(
    'com.banlv.kcalendar/native',
  );

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<ReminderStatus> sync(List<Map<String, dynamic>> plan) async {
    if (!_isAndroid) return ReminderStatus.unsupported;
    try {
      final result = await _channel.invokeMethod<Map<Object?, Object?>>(
        'syncReminders',
        <String, dynamic>{'plan': plan},
      );
      return ReminderStatus.fromMap(result ?? const <Object?, Object?>{});
    } on PlatformException {
      return ReminderStatus.unsupported;
    } on MissingPluginException {
      return ReminderStatus.unsupported;
    }
  }

  @override
  Future<ReminderStatus> status() async {
    if (!_isAndroid) return ReminderStatus.unsupported;
    try {
      final result = await _channel.invokeMethod<Map<Object?, Object?>>(
        'reminderStatus',
      );
      return ReminderStatus.fromMap(result ?? const <Object?, Object?>{});
    } on PlatformException {
      return ReminderStatus.unsupported;
    } on MissingPluginException {
      return ReminderStatus.unsupported;
    }
  }

  @override
  Future<bool> requestNotificationPermission() async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'requestNotificationPermission',
          ) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> openNotificationSettings() async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('openNotificationSettings') ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

/// A single notification reminder path for browser debugging. The plan is
/// already computed by the shared planner; this gateway only waits for the next
/// due item and hands it to the browser's Notification API. Timers run only
/// while this page is alive, so closed tabs do not receive reminders.
class WebReminderGateway implements ReminderGateway {
  WebReminderGateway({WebNotificationBridge? bridge})
    : _bridge = bridge ?? createWebNotificationBridge();

  final WebNotificationBridge _bridge;
  List<Map<String, dynamic>> _plan = const <Map<String, dynamic>>[];
  Timer? _timer;

  bool get _notificationsEnabled =>
      _bridge.supported && _bridge.permission == 'granted';

  DateTime _triggerAt(Map<String, dynamic> item) {
    final List<String> parts = (item['date'] as String).split('-');
    final DateTime day = DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
    final int startMinute = (item['startMinute'] as num).toInt();
    final int leadMinutes = (item['leadMinutes'] as num).toInt();
    return day.add(Duration(minutes: startMinute - leadMinutes));
  }

  Map<String, dynamic>? _nextAfter(DateTime moment) {
    Map<String, dynamic>? earliest;
    DateTime? earliestAt;
    for (final Map<String, dynamic> item in _plan) {
      final DateTime trigger = _triggerAt(item);
      if (!trigger.isAfter(moment)) continue;
      if (earliestAt == null || trigger.isBefore(earliestAt)) {
        earliestAt = trigger;
        earliest = item;
      }
    }
    return earliest;
  }

  int _futureCount(DateTime moment) =>
      _plan.where((Map<String, dynamic> item) {
        return _triggerAt(item).isAfter(moment);
      }).length;

  void _arm() {
    _timer?.cancel();
    _timer = null;
    if (!_notificationsEnabled) return;
    final DateTime now = DateTime.now();
    final Map<String, dynamic>? next = _nextAfter(
      now.add(const Duration(milliseconds: 500)),
    );
    if (next == null) return;
    Duration delay = _triggerAt(next).difference(now);
    if (delay.isNegative) delay = Duration.zero;
    _timer = Timer(delay, () {
      _timer = null;
      if (_notificationsEnabled) {
        _bridge.show(
          title: (next['title'] as String?) ?? '班刻提醒',
          body: (next['body'] as String?) ?? '新班次即将开始。',
          tag: 'banlv-${next['id']}',
        );
      }
      _arm();
    });
  }

  ReminderStatus _status() {
    final DateTime now = DateTime.now();
    final Map<String, dynamic>? next = _nextAfter(now);
    return ReminderStatus(
      supported: _bridge.supported,
      notificationsEnabled: _notificationsEnabled,
      plannedCount: _futureCount(now),
      nextTriggerAt: next == null ? null : _triggerAt(next),
    );
  }

  @override
  Future<ReminderStatus> sync(List<Map<String, dynamic>> plan) async {
    _plan = List<Map<String, dynamic>>.from(plan);
    _arm();
    return _status();
  }

  @override
  Future<ReminderStatus> status() async => _status();

  @override
  Future<bool> requestNotificationPermission() async {
    if (!_bridge.supported) return false;
    final String result = await _bridge.requestPermission();
    final bool granted = result == 'granted';
    if (granted) _arm();
    return granted;
  }

  @override
  Future<bool> openNotificationSettings() async => false;

  void dispose() {
    _timer?.cancel();
    _timer = null;
  }
}
