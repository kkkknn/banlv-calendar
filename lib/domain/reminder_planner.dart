import '../models/models.dart';
import 'schedule_engine.dart';

class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.date,
    required this.startMinute,
    required this.leadMinutes,
    required this.title,
    required this.body,
  });

  final int id;
  final String date;
  final int startMinute;
  final int leadMinutes;
  final String title;
  final String body;

  Map<String, dynamic> toNativePlan() => <String, dynamic>{
    'id': id,
    'date': date,
    'startMinute': startMinute,
    'leadMinutes': leadMinutes,
    'title': title,
    'body': body,
  };

  DateTime triggerAt() =>
      DateTime.parse(date).add(Duration(minutes: startMinute - leadMinutes));
}

/// Builds the durable, local-only reminder plan that Android re-arms later.
class ReminderPlanner {
  const ReminderPlanner._();

  static const int horizonDays = 400;

  static String formatTimeRange(ShiftType shift) {
    final endPrefix = shift.crossesMidnight ? '次日 ' : '';
    return '${formatClockMinute(shift.startMinute)}–$endPrefix${formatClockMinute(shift.endMinute)}';
  }

  static String reminderBody(DateTime day, ShiftType shift) {
    return '${day.month}月${day.day}日 ${formatTimeRange(shift)}，距离上班还有 ${shift.reminderMinutes} 分钟。';
  }

  static List<PlannedReminder> upcoming(AppData data, DateTime now) {
    final result = <PlannedReminder>[];
    final start = addCalendarDays(dateOnly(now), -1);
    for (var offset = 0; offset <= horizonDays + 1; offset++) {
      final day = addCalendarDays(start, offset);
      final shift = ScheduleEngine.shiftFor(data, day);
      if (shift == null || shift.isOff || shift.reminderMinutes <= 0) continue;
      final trigger = ScheduleEngine.shiftStart(
        day,
        shift,
      ).subtract(Duration(minutes: shift.reminderMinutes));
      if (!trigger.isAfter(now)) continue;
      final id = day.year * 10000 + day.month * 100 + day.day;
      result.add(
        PlannedReminder(
          id: id,
          date: dateKey(day),
          startMinute: shift.startMinute,
          leadMinutes: shift.reminderMinutes,
          title: '${shift.name}提醒',
          body: reminderBody(day, shift),
        ),
      );
    }
    return result;
  }
}
