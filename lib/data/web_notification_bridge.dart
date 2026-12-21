// Browser notifications on web; a harmless stub on VM/mobile builds.
export 'web_notification_bridge_base.dart';
export 'web_notification_bridge_stub.dart'
    if (dart.library.html) 'web_notification_bridge_web.dart';
