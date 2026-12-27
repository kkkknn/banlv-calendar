import 'dart:collection';

import 'package:lunar/lunar.dart';

/// Offline Chinese lunar date, statutory holiday arrangement and almanac data.
///
/// The [HolidayUtil] table shipped with `lunar` is an official-arrangement
/// snapshot. This app currently bundles data through 2027; years outside that
/// range still get full lunar dates, solar terms and almanac entries, but no
/// inferred holiday badges.
class ChineseDayInfo {
  const ChineseDayInfo({
    required this.date,
    required this.lunarYearName,
    required this.lunarMonthName,
    required this.lunarDayName,
    required this.lunarMonthDay,
    required this.lunarFullDate,
    required this.gridLabel,
    required this.labelIsFestival,
    required this.labelIsSolarTerm,
    required this.festival,
    required this.otherFestival,
    required this.solarTerm,
    required this.officialHolidayName,
    required this.isOfficialHoliday,
    required this.isMakeupWorkday,
    required this.officialDataAvailable,
    required this.yearGanZhi,
    required this.monthGanZhi,
    required this.dayGanZhi,
    required this.yearZodiac,
    required this.dayZodiac,
    required this.dayNaYin,
    required this.tianShen,
    required this.tianShenType,
    required this.tianShenLuck,
    required this.zhiXing,
    required this.chong,
    required this.sha,
    required this.yi,
    required this.ji,
  });

  final DateTime date;

  /// Lunar parts such as 二〇二六 / 冬 / 十三.
  final String lunarYearName;
  final String lunarMonthName;
  final String lunarDayName;
  final String lunarMonthDay;
  final String lunarFullDate;

  /// Short label shown under the solar day number in the month grid.
  final String gridLabel;
  final bool labelIsFestival;
  final bool labelIsSolarTerm;

  /// Traditional lunar festival and solar term (if any).
  final String? festival;
  final String? otherFestival;
  final String? solarTerm;

  /// State Council holiday arrangement from the bundled library table.
  final String? officialHolidayName;
  final bool isOfficialHoliday;
  final bool isMakeupWorkday;
  final bool officialDataAvailable;

  /// The common "休 / 班" badge used by Chinese calendars.
  String? get statusBadge {
    if (isMakeupWorkday) return '班';
    if (isOfficialHoliday) return '休';
    return null;
  }

  final String yearGanZhi;
  final String monthGanZhi;
  final String dayGanZhi;
  final String yearZodiac;
  final String dayZodiac;
  final String dayNaYin;
  final String tianShen;
  final String tianShenType;
  final String tianShenLuck;
  final String zhiXing;
  final String chong;
  final String sha;
  final List<String> yi;
  final List<String> ji;
}

class ChineseAlmanac {
  const ChineseAlmanac._();

  /// Coverage of the bundled official holiday arrangement table.
  static const int firstOfficialHolidayYear = 2001;
  static const int latestOfficialHolidayYear = 2027;

  /// Recent days only: swiping through centuries must not retain every parsed
  /// almanac entry forever. 512 days comfortably covers the visible pages and
  /// their neighbours while keeping memory bounded.
  static const int cacheCapacity = 512;
  static final LinkedHashMap<String, ChineseDayInfo> _cache =
      LinkedHashMap<String, ChineseDayInfo>();

  /// Visible for diagnostics and regression tests.
  static int get cachedDayCount => _cache.length;

  static String _key(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  /// A compact festival label: 端午节 → 端午, 春节 stays 春节.
  static String _shortFestival(String name) {
    if (name.length >= 3 && name.endsWith('节')) {
      return name.substring(0, name.length - 1);
    }
    return name;
  }

  static ChineseDayInfo forDate(DateTime input) {
    final DateTime date = DateTime(input.year, input.month, input.day);
    final String key = _key(date);
    final ChineseDayInfo? cached = _cache.remove(key);
    if (cached != null) {
      // Reinsert to mark it as most recently used.
      _cache[key] = cached;
      return cached;
    }
    final ChineseDayInfo built = _build(date);
    _cache[key] = built;
    if (_cache.length > cacheCapacity) {
      _cache.remove(_cache.keys.first);
    }
    return built;
  }

  static ChineseDayInfo _build(DateTime date) {
    final Solar solar = Solar.fromYmd(date.year, date.month, date.day);
    final Lunar lunar = solar.getLunar();
    final List<String> lunarFestivals = lunar.getFestivals();
    final List<String> otherLunarFestivals = lunar.getOtherFestivals();
    final String solarTerm = lunar.getJieQi();

    final Holiday? arrangement = HolidayUtil.getHolidayByYmd(
      date.year,
      date.month,
      date.day,
    );
    final bool makeup = arrangement?.isWork() ?? false;
    final bool holiday = arrangement != null && !makeup;
    final String? holidayName = arrangement?.getName();
    final bool knownYear =
        date.year >= firstOfficialHolidayYear &&
        date.year <= latestOfficialHolidayYear;

    final String monthName = lunar.getMonthInChinese();
    final String monthLabel =
        monthName.endsWith('月') ? monthName : '$monthName月';
    final String dayName = lunar.getDayInChinese();
    final String monthDay = '$monthLabel$dayName';
    final String fullDate = '农历${lunar.getYearInChinese()}年$monthLabel$dayName';

    // Calendar cells prefer festival names, then solar terms, then statutory
    // holiday names. Make-up workdays keep their lunar label and a "班" badge.
    String gridLabel;
    bool labelIsFestival = false;
    bool labelIsSolarTerm = false;
    if (lunarFestivals.isNotEmpty) {
      gridLabel = _shortFestival(lunarFestivals.first);
      labelIsFestival = true;
    } else if (solarTerm.isNotEmpty) {
      gridLabel = solarTerm;
      labelIsSolarTerm = true;
    } else if (holidayName != null && !makeup) {
      gridLabel = _shortFestival(holidayName);
      labelIsFestival = true;
    } else if (otherLunarFestivals.isNotEmpty) {
      gridLabel = _shortFestival(otherLunarFestivals.first);
      labelIsFestival = true;
    } else if (lunar.getDay() == 1) {
      // On the first lunar day the month name is more informative than 初一.
      gridLabel = monthLabel;
    } else {
      gridLabel = dayName;
    }

    return ChineseDayInfo(
      date: date,
      lunarYearName: lunar.getYearInChinese(),
      lunarMonthName: monthName,
      lunarDayName: dayName,
      lunarMonthDay: monthDay,
      lunarFullDate: fullDate,
      gridLabel: gridLabel,
      labelIsFestival: labelIsFestival,
      labelIsSolarTerm: labelIsSolarTerm,
      festival: lunarFestivals.isEmpty ? null : lunarFestivals.first,
      otherFestival:
          otherLunarFestivals.isEmpty ? null : otherLunarFestivals.first,
      solarTerm: solarTerm.isEmpty ? null : solarTerm,
      officialHolidayName: holidayName,
      isOfficialHoliday: holiday,
      isMakeupWorkday: makeup,
      officialDataAvailable: knownYear,
      yearGanZhi: lunar.getYearInGanZhiExact(),
      monthGanZhi: lunar.getMonthInGanZhiExact(),
      dayGanZhi: lunar.getDayInGanZhiExact(),
      yearZodiac: lunar.getYearShengXiaoExact(),
      dayZodiac: lunar.getDayShengXiao(),
      dayNaYin: lunar.getDayNaYin(),
      tianShen: lunar.getDayTianShen(),
      tianShenType: lunar.getDayTianShenType(),
      tianShenLuck: lunar.getDayTianShenLuck(),
      zhiXing: lunar.getZhiXing(),
      chong: lunar.getDayChongDesc(),
      sha: lunar.getDaySha(),
      yi: List<String>.unmodifiable(lunar.getDayYi()),
      ji: List<String>.unmodifiable(lunar.getDayJi()),
    );
  }
}
