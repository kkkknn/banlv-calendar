import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';

class ReminderStatus {
  const ReminderStatus({
    required this.supported,
    required this.notificationsEnabled,
    required this.exactAlarmAllowed,
    required this.plannedCount,
    required this.nextTriggerAt,
  });

  final bool supported;
  final bool notificationsEnabled;
  final bool exactAlarmAllowed;
  final int plannedCount;
  final DateTime? nextTriggerAt;

  static const ReminderStatus unsupported = ReminderStatus(
    supported: false,
    notificationsEnabled: false,
    exactAlarmAllowed: false,
    plannedCount: 0,
    nextTriggerAt: null,
  );

  factory ReminderStatus.fromMap(Map<Object?, Object?> map) {
    final nextMs = (map['nextTriggerAtMs'] as num?)?.toInt();
    return ReminderStatus(
      supported: map['supported'] as bool? ?? false,
      notificationsEnabled: map['notificationsEnabled'] as bool? ?? false,
      exactAlarmAllowed: map['exactAlarmAllowed'] as bool? ?? false,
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
  Future<bool> openExactAlarmSettings();
  Future<bool> openNotificationSettings();
}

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
  Future<bool> openExactAlarmSettings() async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('openExactAlarmSettings') ??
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
