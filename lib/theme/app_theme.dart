import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const Color paper = Color(0xFFF4EFE5);
  static const Color paperDeep = Color(0xFFEAE2D3);
  static const Color surface = Color(0xFFFFFCF7);
  static const Color ink = Color(0xFF1E2926);
  static const Color inkSoft = Color(0xFF5E6963);
  static const Color inkFaint = Color(0xFF8A928C);
  static const Color forest = Color(0xFF1E4D43);
  static const Color forestDark = Color(0xFF153B33);
  static const Color forestLight = Color(0xFFB9D5C7);
  static const Color sage = Color(0xFFDCE8DF);
  static const Color terra = Color(0xFFE26745);
  static const Color terraSoft = Color(0xFFF7DDD1);
  static const Color amber = Color(0xFFE7B85B);
  static const Color divider = Color(0xFFE7DFD1);
  static const Color white = Color(0xFFFFFBF5);
  static const Color danger = Color(0xFFB54736);
}

TextStyle tabularStyle(TextStyle? base) => (base ?? const TextStyle()).copyWith(
  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
);

ThemeData buildAppTheme() {
  final ColorScheme scheme = ColorScheme.fromSeed(
    seedColor: AppColors.forest,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.forest,
    onPrimary: AppColors.white,
    secondary: AppColors.terra,
    onSecondary: AppColors.white,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    error: AppColors.danger,
    outline: const Color(0xFFC7BEB0),
    outlineVariant: AppColors.divider,
    surfaceContainerLowest: AppColors.surface,
    surfaceContainerLow: const Color(0xFFFAF5EC),
    surfaceContainer: const Color(0xFFF1EADD),
    surfaceContainerHigh: const Color(0xFFEAE2D5),
    surfaceContainerHighest: const Color(0xFFE3DACB),
  );

  final ThemeData base = ThemeData(
    useMaterial3: true,
    fontFamily: 'NotoSansSC',
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.paper,
    splashFactory: InkSparkle.splashFactory,
    visualDensity: VisualDensity.standard,
  );

  final TextTheme text = base.textTheme
      .apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
        fontFamilyFallback: const <String>[
          'Noto Sans SC',
          'Microsoft YaHei',
          'sans-serif',
        ],
      )
      .copyWith(
        displayLarge: const TextStyle(
          fontSize: 42,
          fontWeight: FontWeight.w800,
          height: 1.05,
          letterSpacing: -1.4,
          color: AppColors.ink,
        ),
        displayMedium: const TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.w800,
          height: 1.08,
          letterSpacing: -1.1,
          color: AppColors.ink,
        ),
        headlineLarge: const TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w800,
          height: 1.15,
          letterSpacing: -0.8,
          color: AppColors.ink,
        ),
        headlineMedium: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          height: 1.2,
          letterSpacing: -0.45,
          color: AppColors.ink,
        ),
        titleLarge: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          height: 1.3,
          letterSpacing: -0.2,
          color: AppColors.ink,
        ),
        titleMedium: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          height: 1.35,
          color: AppColors.ink,
        ),
        titleSmall: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          height: 1.35,
          color: AppColors.ink,
        ),
        bodyLarge: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          height: 1.55,
          color: AppColors.ink,
        ),
        bodyMedium: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          height: 1.5,
          color: AppColors.ink,
        ),
        bodySmall: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          height: 1.45,
          color: AppColors.inkSoft,
        ),
        labelLarge: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          height: 1.3,
          letterSpacing: 0.1,
          color: AppColors.ink,
        ),
        labelMedium: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          height: 1.3,
          letterSpacing: 0.25,
          color: AppColors.inkSoft,
        ),
      );

  return base.copyWith(
    textTheme: text,
    dividerColor: AppColors.divider,
    dividerTheme: const DividerThemeData(
      color: AppColors.divider,
      thickness: 1,
      space: 1,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: AppColors.ink,
      centerTitle: false,
      surfaceTintColor: Colors.transparent,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.forest,
        foregroundColor: AppColors.white,
        minimumSize: const Size(48, 54),
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: text.labelLarge?.copyWith(fontSize: 15),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.forest,
        foregroundColor: AppColors.white,
        minimumSize: const Size(48, 54),
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: text.labelLarge?.copyWith(fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        minimumSize: const Size(48, 50),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        side: const BorderSide(color: Color(0xFFD4CABB)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
        textStyle: text.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.forest,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: text.labelLarge,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.ink,
        backgroundColor: Colors.transparent,
        highlightColor: AppColors.sage,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      hintStyle: text.bodyMedium?.copyWith(color: AppColors.inkFaint),
      labelStyle: text.bodyMedium?.copyWith(color: AppColors.inkSoft),
      floatingLabelStyle: text.labelMedium?.copyWith(color: AppColors.forest),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: AppColors.forest, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.paper,
      modalBackgroundColor: AppColors.paper,
      surfaceTintColor: Colors.transparent,
      showDragHandle: false,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      titleTextStyle: text.titleLarge,
      contentTextStyle: text.bodyMedium?.copyWith(color: AppColors.inkSoft),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.ink,
      contentTextStyle: text.bodyMedium?.copyWith(color: AppColors.white),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
      actionTextColor: AppColors.amber,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: AppColors.sage,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return text.labelMedium?.copyWith(
          color: selected ? AppColors.forest : AppColors.inkSoft,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          fontSize: 11.5,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 24,
          color: selected ? AppColors.forest : AppColors.inkSoft,
        );
      }),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: AppColors.forest,
      headerForegroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      dayStyle: text.bodyMedium,
      todayBorder: const BorderSide(color: AppColors.terra, width: 1.5),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected)
                ? AppColors.white
                : AppColors.inkSoft,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected)
                ? AppColors.forest
                : AppColors.paperDeep,
      ),
      trackOutlineColor: const WidgetStatePropertyAll<Color>(
        Colors.transparent,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.terra,
      linearTrackColor: Color(0x33FFFFFF),
      circularTrackColor: AppColors.divider,
    ),
  );
}

Color shiftForeground(int colorValue) =>
    Color(colorValue).computeLuminance() > 0.48
        ? AppColors.ink
        : AppColors.white;

Color shiftSoftBackground(int colorValue) => Color.alphaBlend(
  Color(colorValue).withValues(alpha: 0.14),
  AppColors.surface,
);
