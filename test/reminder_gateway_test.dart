import 'package:banlv_calendar/data/reminder_gateway.dart';
import 'package:banlv_calendar/data/web_notification_bridge_base.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeWebNotificationBridge extends WebNotificationBridge {
  @override
  bool get supported => true;

  String currentPermission = 'default';
  String? shownTitle;

  @override
  String get permission => currentPermission;

  @override
  Future<String> requestPermission() async {
    currentPermission = 'granted';
    return currentPermission;
  }

  @override
  bool show({
    required String title,
    required String body,
    required String tag,
  }) {
    shownTitle = title;
    return true;
  }
}

void main() {
  test('提醒状态不再包含精确闹钟字段，只保留通知权限与计划', () {
    final ReminderStatus status = ReminderStatus.fromMap(const <String, Object>{
      'supported': true,
      'notificationsEnabled': true,
      'plannedCount': 12,
      'nextTriggerAtMs': 1797862200000,
    });
    expect(status.supported, isTrue);
    expect(status.notificationsEnabled, isTrue);
    expect(status.plannedCount, 12);
    expect(status.nextTriggerAt, isNotNull);
  });

  test('浏览器提醒：同一份计划只等通知授权，授权后进入可送达状态', () async {
    final _FakeWebNotificationBridge bridge = _FakeWebNotificationBridge();
    final WebReminderGateway gateway = WebReminderGateway(bridge: bridge);
    addTearDown(gateway.dispose);
    final DateTime tomorrow = DateTime.now().add(const Duration(days: 1));
    final String date =
        '${tomorrow.year.toString().padLeft(4, '0')}-'
        '${tomorrow.month.toString().padLeft(2, '0')}-'
        '${tomorrow.day.toString().padLeft(2, '0')}';
    final ReminderStatus before = await gateway.sync(<Map<String, dynamic>>[
      <String, dynamic>{
        'id': 1,
        'date': date,
        'startMinute': 480,
        'leadMinutes': 30,
        'title': '白班提醒',
        'body': '白班将在 08:00 开始。',
      },
    ]);
    expect(before.supported, isTrue);
    expect(before.notificationsEnabled, isFalse);
    expect(before.plannedCount, 1);
    expect(
      before.nextTriggerAt,
      DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 7, 30),
    );
    expect(bridge.shownTitle, isNull);

    final bool granted = await gateway.requestNotificationPermission();
    expect(granted, isTrue);
    final ReminderStatus after = await gateway.status();
    expect(after.notificationsEnabled, isTrue);
    expect(after.plannedCount, 1);
  });
}
