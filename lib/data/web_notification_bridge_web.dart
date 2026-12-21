import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'web_notification_bridge_base.dart';

/// Thin wrapper over the browser Notification API.
class _BrowserWebNotificationBridge implements WebNotificationBridge {
  @override
  bool get supported => true;

  @override
  String get permission => web.Notification.permission;

  @override
  Future<String> requestPermission() async {
    try {
      final JSString result = await web.Notification.requestPermission().toDart;
      return result.toDart;
    } catch (_) {
      return 'denied';
    }
  }

  @override
  bool show({
    required String title,
    required String body,
    required String tag,
  }) {
    if (permission != 'granted') return false;
    try {
      web.Notification(
        title,
        web.NotificationOptions(
          body: body,
          tag: tag,
          icon: 'icons/Icon-192.png',
          badge: 'icons/Icon-192.png',
          lang: 'zh-CN',
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}

WebNotificationBridge createWebNotificationBridge() =>
    _BrowserWebNotificationBridge();
