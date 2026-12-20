import 'dart:math' as math;

import '../models/models.dart';
import 'schedule_engine.dart';

class DayWork {
  const DayWork({
    required this.date,
    required this.shift,
    required this.workMinutes,
    required this.nightMinutes,
    required this.overtimeMinutes,
  });

  final DateTime date;
  final ShiftType shift;
  final int workMinutes;
  final int nightMinutes;
  final int overtimeMinutes;
}

class ShiftStat {
  const ShiftStat({
    required this.shift,
    required this.count,
    required this.workMinutes,
    required this.nightMinutes,
    required this.overtimeMinutes,
    required this.nightCount,
  });

  final ShiftType shift;
  final int count;
  final int workMinutes;
  final int nightMinutes;
  final int overtimeMinutes;
  final int nightCount;
}

class PeriodStats {
  const PeriodStats({
    required this.year,
    required this.month,
    required this.workMinutes,
    required this.nightMinutes,
    required this.overtimeMinutes,
    required this.nightShiftCount,
    required this.workDayCount,
    required this.days,
    required this.byShift,
  });

  final int year;
  final int month;
  final int workMinutes;
  final int nightMinutes;
  final int overtimeMinutes;
  final int nightShiftCount;
  final int workDayCount;
  final List<DayWork> days;
  final List<ShiftStat> byShift;

  int get averageWorkMinutes =>
      workDayCount == 0 ? 0 : (workMinutes / workDayCount).round();

  bool get isEmpty => workDayCount == 0;
}

/// Work-hours rules. All results are derived from the resolved calendar.
class StatisticsEngine {
  const StatisticsEngine._();

  /// A shift counts as a night shift when it overlaps the night window
  /// by at least two hours. Night *hours* always count exact overlap.
  static const int nightShiftThresholdMinutes = 120;

  static int circularOverlap(
    int startA,
    int durationA,
    int startB,
    int durationB, {
    int period = minutesPerDay,
  }) {
    if (durationA <= 0 || durationB <= 0) return 0;
    var total = 0;
    for (var k = -2; k <= 2; k++) {
      final otherStart = startB + k * period;
      final left = math.max(startA, otherStart);
      final right = math.min(startA + durationA, otherStart + durationB);
      if (right > left) total += right - left;
    }
    return math.min(total, durationA);
  }

  static int nightMinutes(ShiftType shift, AppSettings settings) {
    if (shift.isOff) return 0;
    final nightLength =
        (settings.nightEndMinute - settings.nightStartMinute + minutesPerDay) %
        minutesPerDay;
    if (nightLength == 0) return 0;
    return circularOverlap(
      shift.startMinute,
      shift.spanMinutes,
      settings.nightStartMinute,
      nightLength,
    );
  }

  static DayWork? dayWork(AppData data, DateTime date) {
    final shift = ScheduleEngine.shiftFor(data, date);
    if (shift == null || shift.isOff) return null;
    final night = nightMinutes(shift, data.settings);
    final overtime = math.max(
      0,
      shift.workMinutes - data.settings.standardDailyMinutes,
    );
    return DayWork(
      date: dateOnly(date),
      shift: shift,
      workMinutes: shift.workMinutes,
      nightMinutes: night,
      overtimeMinutes: overtime,
    );
  }

  static PeriodStats forMonth(AppData data, int year, int month) {
    final days = <DayWork>[];
    final counters = <String, _StatAccumulator>{};
    var workTotal = 0;
    var nightTotal = 0;
    var overtimeTotal = 0;
    var nightCount = 0;

    for (var day = 1; day <= daysInMonth(year, month); day++) {
      final work = dayWork(data, DateTime(year, month, day));
      if (work == null) continue;
      days.add(work);
      workTotal += work.workMinutes;
      nightTotal += work.nightMinutes;
      overtimeTotal += work.overtimeMinutes;
      final isNightShift = work.nightMinutes >= nightShiftThresholdMinutes;
      if (isNightShift) nightCount++;
      final acc = counters.putIfAbsent(
        work.shift.id,
        () => _StatAccumulator(work.shift),
      );
      acc.count += 1;
      acc.workMinutes += work.workMinutes;
      acc.nightMinutes += work.nightMinutes;
      acc.overtimeMinutes += work.overtimeMinutes;
      if (isNightShift) acc.nightCount += 1;
    }

    final byShift =
        counters.values.map((c) => c.build()).toList()..sort((a, b) {
          final byWork = b.workMinutes.compareTo(a.workMinutes);
          return byWork != 0 ? byWork : a.shift.name.compareTo(b.shift.name);
        });

    return PeriodStats(
      year: year,
      month: month,
      workMinutes: workTotal,
      nightMinutes: nightTotal,
      overtimeMinutes: overtimeTotal,
      nightShiftCount: nightCount,
      workDayCount: days.length,
      days: days,
      byShift: byShift,
    );
  }
}

class _StatAccumulator {
  _StatAccumulator(this.shift);

  final ShiftType shift;
  int count = 0;
  int workMinutes = 0;
  int nightMinutes = 0;
  int overtimeMinutes = 0;
  int nightCount = 0;

  ShiftStat build() => ShiftStat(
    shift: shift,
    count: count,
    workMinutes: workMinutes,
    nightMinutes: nightMinutes,
    overtimeMinutes: overtimeMinutes,
    nightCount: nightCount,
  );
}
