import '../models/models.dart';

/// Pure calendar resolution. Nothing here reads the clock or writes storage.
class ScheduleEngine {
  const ScheduleEngine._();

  static String? baseShiftId(AppData data, DateTime date) {
    final template = data.activeTemplate;
    final anchor = data.anchor;
    if (template == null || anchor == null || template.sequence.isEmpty) {
      return null;
    }
    final offset = calendarDaysBetween(anchor, date);
    if (offset < 0) return null;
    return template.sequence[offset % template.sequence.length];
  }

  static ShiftType? baseShift(AppData data, DateTime date) =>
      data.shiftById(baseShiftId(data, date));

  static bool hasOverride(AppData data, DateTime date) =>
      data.overrides.containsKey(dateKey(date));

  static String? effectiveShiftId(AppData data, DateTime date) {
    final key = dateKey(date);
    if (data.overrides.containsKey(key)) return data.overrides[key];
    return baseShiftId(data, date);
  }

  static ShiftType? shiftFor(AppData data, DateTime date) =>
      data.shiftById(effectiveShiftId(data, date));

  static DateTime shiftStart(DateTime date, ShiftType shift) => DateTime(
    date.year,
    date.month,
    date.day,
    shift.startMinute ~/ 60,
    shift.startMinute % 60,
  );

  static DateTime shiftEnd(DateTime date, ShiftType shift) =>
      shiftStart(date, shift).add(Duration(minutes: shift.spanMinutes));

  static DutySnapshot nextShift(AppData data, DateTime now) {
    final today = dateOnly(now);
    final yesterday = addCalendarDays(today, -1);
    ShiftType? activeShift;
    DateTime? activeDay;
    DateTime? activeEnd;

    // Yesterday is checked first because an overnight shift began before midnight.
    for (final day in <DateTime>[yesterday, today]) {
      final shift = shiftFor(data, day);
      if (shift == null || shift.isOff) continue;
      final start = shiftStart(day, shift);
      final end = start.add(Duration(minutes: shift.spanMinutes));
      if (!now.isBefore(start) && now.isBefore(end)) {
        activeShift = shift;
        activeDay = day;
        activeEnd = end;
        break;
      }
    }

    ShiftType? nextShift;
    DateTime? nextDay;
    DateTime? nextStart;
    DateTime? nextEnd;
    for (var offset = 0; offset <= 730; offset++) {
      final day = addCalendarDays(today, offset);
      final shift = shiftFor(data, day);
      if (shift == null || shift.isOff) continue;
      final start = shiftStart(day, shift);
      if (start.isAfter(now)) {
        nextShift = shift;
        nextDay = day;
        nextStart = start;
        nextEnd = start.add(Duration(minutes: shift.spanMinutes));
        break;
      }
    }

    final todayShift = shiftFor(data, today);
    return DutySnapshot(
      now: now,
      today: today,
      todayShift: todayShift,
      activeShift: activeShift,
      activeDay: activeDay,
      activeEnd: activeEnd,
      nextShift: nextShift,
      nextDay: nextDay,
      nextStart: nextStart,
      nextEnd: nextEnd,
    );
  }
}

enum DutyPhase {
  working,
  upcomingToday,
  restingToday,
  betweenShifts,
  unscheduled,
}

class DutySnapshot {
  const DutySnapshot({
    required this.now,
    required this.today,
    required this.todayShift,
    required this.activeShift,
    required this.activeDay,
    required this.activeEnd,
    required this.nextShift,
    required this.nextDay,
    required this.nextStart,
    required this.nextEnd,
  });

  final DateTime now;
  final DateTime today;
  final ShiftType? todayShift;
  final ShiftType? activeShift;
  final DateTime? activeDay;
  final DateTime? activeEnd;
  final ShiftType? nextShift;
  final DateTime? nextDay;
  final DateTime? nextStart;
  final DateTime? nextEnd;

  bool get isWorking => activeShift != null && activeEnd != null;

  DutyPhase get phase {
    if (isWorking) return DutyPhase.working;
    if (nextShift != null && nextDay != null && isSameDate(nextDay!, today)) {
      return DutyPhase.upcomingToday;
    }
    if (todayShift != null && todayShift!.isOff) return DutyPhase.restingToday;
    if (todayShift != null) return DutyPhase.betweenShifts;
    return DutyPhase.unscheduled;
  }

  Duration get countdown {
    if (isWorking) {
      final remaining = activeEnd!.difference(now);
      return remaining.isNegative ? Duration.zero : remaining;
    }
    if (nextStart != null) {
      final remaining = nextStart!.difference(now);
      return remaining.isNegative ? Duration.zero : remaining;
    }
    return Duration.zero;
  }

  int get remainingPercent {
    if (isWorking && activeEnd != null && activeShift != null) {
      final total = activeShift!.spanMinutes * 60;
      if (total <= 0) return 0;
      final startedAt = activeEnd!.subtract(Duration(seconds: total));
      final worked = now.difference(startedAt).inSeconds.clamp(0, total);
      return ((worked / total) * 100).round().clamp(0, 100);
    }
    return 0;
  }
}
