import '../models/models.dart';
import 'schedule_engine.dart';

/// Number of days around today sent to the Android AppWidget.
///
/// Starting eight days back always covers Monday of the current week and
/// yesterday's overnight shift. The future horizon lets the native widget keep
/// rolling across midnight and between weeks before the app is opened again.
const int widgetPastDays = 8;
const int widgetFutureDays = 400;

/// Builds a compact, time-zone-local, precomputed calendar for the native
/// Android home/side-screen widget. The native side only selects dates; it
/// never reimplements the rotation/template rules.
Map<String, dynamic> buildWidgetSnapshot(AppData data, DateTime now) {
  final DateTime today = dateOnly(now);
  final List<Map<String, dynamic>> days = <Map<String, dynamic>>[];
  for (int offset = -widgetPastDays; offset <= widgetFutureDays; offset++) {
    final DateTime date = addCalendarDays(today, offset);
    final ShiftType? shift = ScheduleEngine.shiftFor(data, date);
    final List<DayMemo> memos = data.memosFor(date);
    days.add(<String, dynamic>{
      'date': dateKey(date),
      'name': shift?.name,
      'shortLabel': shift?.shortLabel,
      'colorValue': shift?.colorValue,
      'startMinute': shift?.startMinute,
      'endMinute': shift?.endMinute,
      'isOff': shift?.isOff ?? false,
      // Sent for every day in the rolling window so the native card can roll
      // over midnight and still show that day's notes without contacting Dart.
      'memos': memos
          .map(
            (DayMemo memo) => <String, dynamic>{
              'text': memo.text,
              'done': memo.done,
            },
          )
          .toList(growable: false),
    });
  }
  return <String, dynamic>{
    'version': 1,
    'generatedAtMs': now.millisecondsSinceEpoch,
    'days': days,
  };
}
