import 'package:banlv_calendar/domain/chinese_almanac.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('离线农历与法定节假日', () {
    test('2026 春节：农历正月初一、干支生肖、宜忌与法定节假日', () {
      final ChineseDayInfo info = ChineseAlmanac.forDate(DateTime(2026, 2, 17));
      expect(info.lunarMonthDay, '正月初一');
      expect(info.lunarFullDate, '农历二〇二六年正月初一');
      expect(info.festival, '春节');
      expect(info.gridLabel, '春节');
      expect(info.labelIsFestival, isTrue);
      expect(info.officialHolidayName, '春节');
      expect(info.isOfficialHoliday, isTrue);
      expect(info.isMakeupWorkday, isFalse);
      expect(info.statusBadge, '休');
      expect(info.officialDataAvailable, isTrue);

      expect(info.yearGanZhi, '丙午');
      expect(info.monthGanZhi, '庚寅');
      expect(info.dayGanZhi, '壬戌');
      expect(info.yearZodiac, '马');
      expect(info.dayZodiac, '狗');
      expect(info.dayNaYin, '大海水');
      expect(info.tianShen, '司命');
      expect(info.tianShenType, '黄道');
      expect(info.tianShenLuck, '吉');
      expect(info.zhiXing, '成');
      expect(info.chong, '(丙辰)龙');
      expect(info.sha, '北');
      expect(info.yi, contains('祭祀'));
      expect(info.yi, contains('结网'));
      expect(info.ji, contains('嫁娶'));
      expect(info.ji, contains('入宅'));
    });

    test('普通日期：冬月十三、生肖与黄历字段，无节假日班休角标', () {
      final ChineseDayInfo info = ChineseAlmanac.forDate(
        DateTime(2026, 12, 21),
      );
      expect(info.lunarMonthDay, '冬月十三');
      expect(info.gridLabel, '十三');
      expect(info.festival, isNull);
      expect(info.solarTerm, isNull);
      expect(info.officialHolidayName, isNull);
      expect(info.statusBadge, isNull);
      expect(info.yearGanZhi, '丙午');
      expect(info.monthGanZhi, '庚子');
      expect(info.dayGanZhi, '己巳');
      expect(info.yearZodiac, '马');
      expect(info.dayZodiac, '蛇');
      expect(info.dayNaYin, '大林木');
      expect(info.tianShen, '玄武');
      expect(info.tianShenType, '黑道');
      expect(info.tianShenLuck, '凶');
      expect(info.zhiXing, '执');
      expect(info.chong, '(癸亥)猪');
      expect(info.sha, '东');
      expect(info.yi, contains('嫁娶'));
      expect(info.yi, contains('祈福'));
      expect(info.ji, contains('破土'));
      expect(info.ji, contains('安葬'));
      expect(info.officialDataAvailable, isTrue);
      expect(
        identical(info, ChineseAlmanac.forDate(DateTime(2026, 12, 21))),
        isTrue,
      );
    });

    test('法定节假日调休上班显示「班」，节气名称可替代农历日显示', () {
      final ChineseDayInfo makeup = ChineseAlmanac.forDate(
        DateTime(2026, 1, 4),
      );
      expect(makeup.officialHolidayName, '元旦节');
      expect(makeup.isOfficialHoliday, isFalse);
      expect(makeup.isMakeupWorkday, isTrue);
      expect(makeup.statusBadge, '班');
      expect(makeup.officialDataAvailable, isTrue);

      final ChineseDayInfo solstice = ChineseAlmanac.forDate(
        DateTime(2026, 12, 22),
      );
      expect(solstice.solarTerm, '冬至');
      expect(solstice.gridLabel, '冬至');
      expect(solstice.labelIsSolarTerm, isTrue);
      expect(solstice.lunarMonthDay, '冬月十四');
    });

    test('2027 节假日快照可用；2028 只提供农历节气黄历而不猜节假日', () {
      final ChineseDayInfo springFestival = ChineseAlmanac.forDate(
        DateTime(2027, 2, 6),
      );
      expect(springFestival.lunarMonthDay, '正月初一');
      expect(springFestival.gridLabel, '春节');
      expect(springFestival.statusBadge, '休');
      expect(springFestival.yearGanZhi, '丁未');
      expect(springFestival.yearZodiac, '羊');
      expect(springFestival.officialDataAvailable, isTrue);

      final ChineseDayInfo beyondSnapshot = ChineseAlmanac.forDate(
        DateTime(2028, 1, 1),
      );
      expect(beyondSnapshot.officialDataAvailable, isFalse);
      expect(beyondSnapshot.isOfficialHoliday, isFalse);
      expect(beyondSnapshot.isMakeupWorkday, isFalse);
      expect(beyondSnapshot.statusBadge, isNull);
      expect(beyondSnapshot.lunarMonthDay, isNotEmpty);
      expect(beyondSnapshot.yearGanZhi, isNotEmpty);
      expect(beyondSnapshot.yi, isNotEmpty);
    });

    test('黄历解析缓存有容量上限，重复访问近期日期直接命中', () {
      final ChineseDayInfo recent = ChineseAlmanac.forDate(
        DateTime(2030, 2, 1),
      );
      final ChineseDayInfo recentAgain = ChineseAlmanac.forDate(
        DateTime(2030, 2, 1, 23, 59),
      );
      expect(identical(recent, recentAgain), isTrue);

      for (
        int offset = 0;
        offset < ChineseAlmanac.cacheCapacity + 40;
        offset++
      ) {
        ChineseAlmanac.forDate(DateTime(2040, 1, 1 + offset));
      }
      expect(
        ChineseAlmanac.cachedDayCount,
        lessThanOrEqualTo(ChineseAlmanac.cacheCapacity),
      );
      // The old entry was evicted and can be rebuilt with identical data.
      final ChineseDayInfo rebuilt = ChineseAlmanac.forDate(
        DateTime(2030, 2, 1),
      );
      expect(identical(recentAgain, rebuilt), isFalse);
      expect(rebuilt.lunarMonthDay, recent.lunarMonthDay);
      expect(rebuilt.dayGanZhi, recent.dayGanZhi);
      expect(
        ChineseAlmanac.cachedDayCount,
        lessThanOrEqualTo(ChineseAlmanac.cacheCapacity),
      );
    });
  });
}
