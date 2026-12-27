const int minutesPerDay = 1440;

/// Deep, readable ink colours used for scheduled shift blocks.
/// Rest-day types can use a lighter neutral because their text is dark.
const List<int> shiftPalette = <int>[
  0xFFB64D36, // 朱砂
  0xFF1E6B60, // 松石
  0xFF4053A0, // 靛蓝
  0xFF8A5C16, // 琥珀
  0xFF76477F, // 莓紫
  0xFF27658C, // 湖蓝
  0xFF566D35, // 苔绿
  0xFF98455F, // 玫瑰
  0xFF984F29, // 陶土
  0xFF475B63, // 石墨
  0xFFE4DCCB, // 亚麻（休息日）
];

int clockMinute(int hour, int minute) => hour * 60 + minute;

String twoDigits(int value) => value.toString().padLeft(2, '0');

String formatClockMinute(int rawMinute) {
  final minute = ((rawMinute % minutesPerDay) + minutesPerDay) % minutesPerDay;
  return '${twoDigits(minute ~/ 60)}:${twoDigits(minute % 60)}';
}

String formatMinutesAsClock(int rawMinutes) {
  final minutes = rawMinutes < 0 ? 0 : rawMinutes;
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$rest 分钟';
  if (rest == 0) return '$hours 小时';
  return '$hours 小时 $rest 分钟';
}

String formatHours(int rawMinutes, {bool withUnit = true}) {
  final hours = rawMinutes / 60;
  final isWhole = rawMinutes % 60 == 0;
  final number = isWhole ? hours.toInt().toString() : hours.toStringAsFixed(1);
  return withUnit ? '$number 小时' : number;
}

String shiftDayLabel(int weekday) {
  const labels = <String>['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
  return labels[(weekday - 1).clamp(0, 6)];
}

DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

DateTime addCalendarDays(DateTime value, int days) =>
    DateTime(value.year, value.month, value.day + days);

bool isSameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool isSameMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;

String dateKey(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${twoDigits(value.month)}-${twoDigits(value.day)}';

DateTime parseDateKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) throw const FormatException('Invalid date key');
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

int calendarDayNumber(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day).millisecondsSinceEpoch ~/
    86400000;

int calendarDaysBetween(DateTime from, DateTime to) =>
    calendarDayNumber(to) - calendarDayNumber(from);

int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

class ShiftType {
  const ShiftType({
    required this.id,
    required this.name,
    required this.shortLabel,
    required this.colorValue,
    required this.startMinute,
    required this.endMinute,
    this.breakMinutes = 0,
    this.reminderMinutes = 30,
    this.isOff = false,
    this.builtIn = false,
  });

  final String id;
  final String name;
  final String shortLabel;
  final int colorValue;
  final int startMinute;
  final int endMinute;
  final int breakMinutes;
  final int reminderMinutes;
  final bool isOff;
  final bool builtIn;

  int get spanMinutes {
    if (isOff) return 0;
    final value = (endMinute - startMinute + minutesPerDay) % minutesPerDay;
    return value == 0 ? minutesPerDay : value;
  }

  int get workMinutes {
    if (isOff) return 0;
    final value = spanMinutes - breakMinutes;
    return value < 0 ? 0 : value;
  }

  bool get crossesMidnight => !isOff && endMinute <= startMinute;

  String get timeRange =>
      isOff
          ? '休息日'
          : '${formatClockMinute(startMinute)}–${formatClockMinute(endMinute)}';

  ShiftType copyWith({
    String? id,
    String? name,
    String? shortLabel,
    int? colorValue,
    int? startMinute,
    int? endMinute,
    int? breakMinutes,
    int? reminderMinutes,
    bool? isOff,
    bool? builtIn,
  }) {
    return ShiftType(
      id: id ?? this.id,
      name: name ?? this.name,
      shortLabel: shortLabel ?? this.shortLabel,
      colorValue: colorValue ?? this.colorValue,
      startMinute: startMinute ?? this.startMinute,
      endMinute: endMinute ?? this.endMinute,
      breakMinutes: breakMinutes ?? this.breakMinutes,
      reminderMinutes: reminderMinutes ?? this.reminderMinutes,
      isOff: isOff ?? this.isOff,
      builtIn: builtIn ?? this.builtIn,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'shortLabel': shortLabel,
    'colorValue': colorValue,
    'startMinute': startMinute,
    'endMinute': endMinute,
    'breakMinutes': breakMinutes,
    'reminderMinutes': reminderMinutes,
    'isOff': isOff,
    'builtIn': builtIn,
  };

  factory ShiftType.fromJson(Map<String, dynamic> json) {
    return ShiftType(
      id: json['id'] as String,
      name: json['name'] as String,
      shortLabel: json['shortLabel'] as String,
      colorValue: (json['colorValue'] as num).toInt(),
      startMinute: (json['startMinute'] as num).toInt(),
      endMinute: (json['endMinute'] as num).toInt(),
      breakMinutes: (json['breakMinutes'] as num?)?.toInt() ?? 0,
      reminderMinutes: (json['reminderMinutes'] as num?)?.toInt() ?? 30,
      isOff: json['isOff'] as bool? ?? false,
      builtIn: json['builtIn'] as bool? ?? false,
    );
  }
}

class RotationTemplate {
  const RotationTemplate({
    required this.id,
    required this.name,
    required this.sequence,
    this.builtIn = false,
  });

  final String id;
  final String name;
  final List<String> sequence;
  final bool builtIn;

  RotationTemplate copyWith({
    String? id,
    String? name,
    List<String>? sequence,
    bool? builtIn,
  }) {
    return RotationTemplate(
      id: id ?? this.id,
      name: name ?? this.name,
      sequence: sequence ?? this.sequence,
      builtIn: builtIn ?? this.builtIn,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'sequence': sequence,
    'builtIn': builtIn,
  };

  factory RotationTemplate.fromJson(Map<String, dynamic> json) {
    return RotationTemplate(
      id: json['id'] as String,
      name: json['name'] as String,
      sequence:
          (json['sequence'] as List<dynamic>).map((e) => e as String).toList(),
      builtIn: json['builtIn'] as bool? ?? false,
    );
  }
}

class AppSettings {
  const AppSettings({
    this.standardDailyMinutes = 480,
    this.nightStartMinute = 1320,
    this.nightEndMinute = 360,
  });

  /// Hours beyond this daily threshold are shown as overtime.
  final int standardDailyMinutes;
  final int nightStartMinute;
  final int nightEndMinute;

  AppSettings copyWith({
    int? standardDailyMinutes,
    int? nightStartMinute,
    int? nightEndMinute,
  }) {
    return AppSettings(
      standardDailyMinutes: standardDailyMinutes ?? this.standardDailyMinutes,
      nightStartMinute: nightStartMinute ?? this.nightStartMinute,
      nightEndMinute: nightEndMinute ?? this.nightEndMinute,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'standardDailyMinutes': standardDailyMinutes,
    'nightStartMinute': nightStartMinute,
    'nightEndMinute': nightEndMinute,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      standardDailyMinutes:
          (json['standardDailyMinutes'] as num?)?.toInt() ?? 480,
      nightStartMinute: (json['nightStartMinute'] as num?)?.toInt() ?? 1320,
      nightEndMinute: (json['nightEndMinute'] as num?)?.toInt() ?? 360,
    );
  }
}

/// A lightweight checkbox note attached to one calendar date.
class DayMemo {
  const DayMemo({
    required this.id,
    required this.text,
    required this.createdAtMs,
    this.done = false,
  });

  final String id;
  final String text;
  final int createdAtMs;
  final bool done;

  DayMemo copyWith({String? text, bool? done}) => DayMemo(
    id: id,
    text: text ?? this.text,
    createdAtMs: createdAtMs,
    done: done ?? this.done,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'text': text,
    'createdAtMs': createdAtMs,
    'done': done,
  };

  factory DayMemo.fromJson(Map<String, dynamic> json) => DayMemo(
    id: json['id'] as String,
    text: json['text'] as String,
    createdAtMs: (json['createdAtMs'] as num?)?.toInt() ?? 0,
    done: json['done'] as bool? ?? false,
  );
}

class AppData {
  const AppData({
    required this.shifts,
    required this.templates,
    required this.overrides,
    this.memos = const <String, List<DayMemo>>{},
    this.activeTemplateId,
    this.anchorDate,
    this.settings = const AppSettings(),
  });

  static const int schemaVersion = 1;

  final List<ShiftType> shifts;
  final List<RotationTemplate> templates;

  /// A key present with a null value means “explicitly no shift”.
  final Map<String, String?> overrides;

  /// Per-date notes keyed by `YYYY-MM-DD`. Missing keys mean no notes.
  final Map<String, List<DayMemo>> memos;
  final String? activeTemplateId;
  final String? anchorDate;
  final AppSettings settings;

  ShiftType? shiftById(String? id) {
    if (id == null) return null;
    for (final shift in shifts) {
      if (shift.id == id) return shift;
    }
    return null;
  }

  RotationTemplate? templateById(String? id) {
    if (id == null) return null;
    for (final template in templates) {
      if (template.id == id) return template;
    }
    return null;
  }

  RotationTemplate? get activeTemplate => templateById(activeTemplateId);

  DateTime? get anchor => anchorDate == null ? null : parseDateKey(anchorDate!);

  bool get hasActiveSchedule =>
      activeTemplateId != null && anchorDate != null && activeTemplate != null;

  List<ShiftType> get workingShifts =>
      shifts.where((s) => !s.isOff).toList(growable: false);

  List<ShiftType> get offShifts =>
      shifts.where((s) => s.isOff).toList(growable: false);

  List<DayMemo> memosFor(DateTime date) =>
      memos[dateKey(date)] ?? const <DayMemo>[];

  AppData copyWith({
    List<ShiftType>? shifts,
    List<RotationTemplate>? templates,
    Map<String, String?>? overrides,
    Map<String, List<DayMemo>>? memos,
    Object? activeTemplateId = _unset,
    Object? anchorDate = _unset,
    AppSettings? settings,
  }) {
    return AppData(
      shifts: shifts ?? this.shifts,
      templates: templates ?? this.templates,
      overrides: overrides ?? this.overrides,
      memos: memos ?? this.memos,
      activeTemplateId:
          identical(activeTemplateId, _unset)
              ? this.activeTemplateId
              : activeTemplateId as String?,
      anchorDate:
          identical(anchorDate, _unset)
              ? this.anchorDate
              : anchorDate as String?,
      settings: settings ?? this.settings,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'schemaVersion': schemaVersion,
    'shifts': shifts.map((s) => s.toJson()).toList(),
    'templates': templates.map((t) => t.toJson()).toList(),
    'overrides': overrides,
    'memos': memos.map(
      (String key, List<DayMemo> items) => MapEntry<String, dynamic>(
        key,
        items.map((DayMemo memo) => memo.toJson()).toList(),
      ),
    ),
    'activeTemplateId': activeTemplateId,
    'anchorDate': anchorDate,
    'settings': settings.toJson(),
  };

  factory AppData.fromJson(Map<String, dynamic> json) {
    final rawOverrides =
        json['overrides'] as Map<String, dynamic>? ?? <String, dynamic>{};
    final rawMemos = json['memos'] as Map<String, dynamic>? ?? const {};
    return AppData(
      shifts:
          (json['shifts'] as List<dynamic>)
              .map((e) => ShiftType.fromJson(e as Map<String, dynamic>))
              .toList(),
      templates:
          (json['templates'] as List<dynamic>)
              .map((e) => RotationTemplate.fromJson(e as Map<String, dynamic>))
              .toList(),
      overrides: rawOverrides.map(
        (key, value) => MapEntry(key, value as String?),
      ),
      memos: rawMemos.map(
        (String key, dynamic value) => MapEntry<String, List<DayMemo>>(
          key,
          (value as List<dynamic>)
              .map(
                (dynamic item) =>
                    DayMemo.fromJson(item as Map<String, dynamic>),
              )
              .toList(),
        ),
      ),
      activeTemplateId: json['activeTemplateId'] as String?,
      anchorDate: json['anchorDate'] as String?,
      settings: AppSettings.fromJson(
        json['settings'] as Map<String, dynamic>? ?? const {},
      ),
    );
  }

  static AppData defaults() {
    const day = ShiftType(
      id: 'day',
      name: '白班',
      shortLabel: '白',
      colorValue: 0xFF1E6B60,
      startMinute: 480,
      endMinute: 1200,
      reminderMinutes: 30,
      builtIn: true,
    );
    const night = ShiftType(
      id: 'night',
      name: '夜班',
      shortLabel: '夜',
      colorValue: 0xFF4053A0,
      startMinute: 1200,
      endMinute: 480,
      reminderMinutes: 30,
      builtIn: true,
    );
    const early = ShiftType(
      id: 'early',
      name: '早班',
      shortLabel: '早',
      colorValue: 0xFF8A5C16,
      startMinute: 480,
      endMinute: 960,
      reminderMinutes: 30,
      builtIn: true,
    );
    const off = ShiftType(
      id: 'off',
      name: '休息',
      shortLabel: '休',
      colorValue: 0xFFE4DCCB,
      startMinute: 0,
      endMinute: 0,
      reminderMinutes: 0,
      isOff: true,
      builtIn: true,
    );
    return const AppData(
      shifts: <ShiftType>[day, night, early, off],
      // Rotation templates start empty. Users create their own rhythm;
      // defaults only include the basic shift types.
      templates: <RotationTemplate>[],
      overrides: <String, String?>{},
    );
  }
}

const Object _unset = Object();
