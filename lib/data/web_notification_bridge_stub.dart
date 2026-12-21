import 'web_notification_bridge_base.dart';

class _StubWebNotificationBridge implements WebNotificationBridge {
  @override
  bool get supported => false;

  @override
  String get permission => 'unsupported';

  @override
  Future<String> requestPermission() async => 'unsupported';

  @override
  bool show({
    required String title,
    required String body,
    required String tag,
  }) => false;
}

WebNotificationBridge createWebNotificationBridge() =>
    _StubWebNotificationBridge();
