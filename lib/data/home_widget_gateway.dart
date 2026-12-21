import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Native Android AppWidget boundary. Web and desktop builds are harmless
/// no-ops; Android stores the snapshot privately and refreshes all widgets.
abstract class HomeWidgetGateway {
  Future<void> sync(String snapshotJson);
}

class NoopHomeWidgetGateway implements HomeWidgetGateway {
  const NoopHomeWidgetGateway();

  @override
  Future<void> sync(String snapshotJson) async {}
}

HomeWidgetGateway createPlatformHomeWidgetGateway() {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return const MethodChannelHomeWidgetGateway();
  }
  return const NoopHomeWidgetGateway();
}

class MethodChannelHomeWidgetGateway implements HomeWidgetGateway {
  const MethodChannelHomeWidgetGateway();

  static const MethodChannel _channel = MethodChannel(
    'com.banlv.kcalendar/native',
  );

  @override
  Future<void> sync(String snapshotJson) async {
    try {
      await _channel.invokeMethod<bool>('syncHomeWidget', <String, dynamic>{
        'snapshot': snapshotJson,
      });
    } on PlatformException {
      // The next app launch or schedule change retries the snapshot.
    } on MissingPluginException {
      // Hosts without the native Android channel simply have no AppWidget.
    }
  }
}
