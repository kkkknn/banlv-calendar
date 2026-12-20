import 'package:banlv_calendar/data/reminder_gateway.dart';

/// In-memory Android reminder boundary used by widget and controller tests.
class FakeReminderGateway implements ReminderGateway {
  FakeReminderGateway({
    this.supported = true,
    this.notificationsEnabled = false,
    this.exactAlarmAllowed = false,
  });

  bool supported;
  bool notificationsEnabled;
  bool exactAlarmAllowed;
  int syncCalls = 0;
  int requestCalls = 0;
  int exactSettingsCalls = 0;
  int notificationSettingsCalls = 0;
  List<Map<String, dynamic>> lastPlan = <Map<String, dynamic>>[];

  DateTime? _nextTriggerFor(List<Map<String, dynamic>> plan) {
    DateTime? earliest;
    for (final Map<String, dynamic> item in plan) {
      final DateTime date = DateTime.parse(item['date'] as String);
      final DateTime trigger = date.add(
        Duration(
          minutes: (item['startMinute'] as int) - (item['leadMinutes'] as int),
        ),
      );
      if (earliest == null || trigger.isBefore(earliest)) earliest = trigger;
    }
    return earliest;
  }

  ReminderStatus _currentStatus() {
    return ReminderStatus(
      supported: supported,
      notificationsEnabled: notificationsEnabled,
      exactAlarmAllowed: exactAlarmAllowed,
      plannedCount: lastPlan.length,
      nextTriggerAt: _nextTriggerFor(lastPlan),
    );
  }

  @override
  Future<ReminderStatus> sync(List<Map<String, dynamic>> plan) async {
    syncCalls++;
    lastPlan = List<Map<String, dynamic>>.from(plan);
    return _currentStatus();
  }

  @override
  Future<ReminderStatus> status() async => _currentStatus();

  @override
  Future<bool> requestNotificationPermission() async {
    requestCalls++;
    if (supported) notificationsEnabled = true;
    return notificationsEnabled;
  }

  @override
  Future<bool> openExactAlarmSettings() async {
    exactSettingsCalls++;
    if (supported) exactAlarmAllowed = true;
    return supported;
  }

  @override
  Future<bool> openNotificationSettings() async {
    notificationSettingsCalls++;
    return supported;
  }
}
