/// Platform-neutral contract for the browser Notification API.
abstract class WebNotificationBridge {
  bool get supported;
  String get permission;
  Future<String> requestPermission();
  bool show({required String title, required String body, required String tag});
}
