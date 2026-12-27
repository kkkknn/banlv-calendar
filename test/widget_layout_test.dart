import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Android 原生卡片资源', () {
    final String standard =
        File(
          'android/app/src/main/res/layout/banlv_widget.xml',
        ).readAsStringSync();
    final String compact =
        File(
          'android/app/src/main/res/layout/banlv_widget_compact.xml',
        ).readAsStringSync();
    final String provider =
        File(
          'android/app/src/main/res/xml/banlv_widget_info.xml',
        ).readAsStringSync();

    test('默认尺寸为可缩放 4×3，并保留四行备忘面板', () {
      expect(provider, contains('android:minHeight="180dp"'));
      expect(provider, contains('android:minResizeHeight="180dp"'));
      expect(provider, contains('android:resizeMode="horizontal|vertical"'));
      expect(provider, contains('android:targetCellHeight="3"'));
      expect(provider, contains('android:targetCellWidth="4"'));
      expect(standard, contains('widget_memo_0'));
      expect(standard, contains('widget_memo_3'));
      expect(standard, contains('banlv_widget_memo_background'));
      expect(standard, contains('android:ellipsize="end"'));
    });

    test('4×3 与旧 4×2 两种布局都保留完整两周的日期与班次三态控件', () {
      for (final String layout in <String>[standard, compact]) {
        for (int week = 1; week <= 2; week++) {
          for (int day = 0; day < 7; day++) {
            expect(layout, contains('widget_week${week}_day_$day'));
            expect(layout, contains('widget_week${week}_chip_$day'));
          }
        }
        for (final String icon in <String>[
          'widget_today_name',
          'widget_today_range',
        ]) {
          expect(layout, contains(icon));
        }
        expect(layout, contains('widget_countdown_value'));
        expect(layout, contains('widget_root'));
      }
      // The legacy short form omits only the notes panel; it keeps both weeks
      // complete instead of clipping the second row as the old layout did.
      expect(compact, isNot(contains('widget_memo_')));
    });
  });
}
