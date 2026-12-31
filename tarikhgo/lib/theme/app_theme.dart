import 'package:flutter/material.dart';

/// Shared color tokens for TarikhGo (White Mode & Dark Obsidian Mode).
abstract final class AppColors {
  // Light surfaces
  static const Color background = Color(0xFFF7F6F2);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceElevated = Color(0xFFEFEDE7);
  static const Color border = Color(0xFFE2DFD6);

  // Dark obsidian surfaces
  static const Color darkBackground = Color(0xFF111214);
  static const Color darkSurface = Color(0xFF1B1D21);
  static const Color darkSurfaceElevated = Color(0xFF23262B);
  static const Color darkBorder = Color(0xFF2E3239);

  // Brand accents
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldSoft = Color(0xFFE5C76B);
  static const Color goldDark = Color(0xFF9A7610);
  static const Color goldMuted = Color(0x22D4AF37);
  static const Color darkGoldMuted = Color(0x33D4AF37);

  static const Color crimson = Color(0xFFC83E37);
  static const Color crimsonSoft = Color(0xFFDF5C55);
  static const Color crimsonDark = Color(0xFFA62F29);
  static const Color crimsonMuted = Color(0x18C83E37);
  static const Color darkCrimsonMuted = Color(0x33C83E37);

  // Kept for high-contrast accents where needed
  static const Color obsidian = Color(0xFF181A1F);

  // Light typography
  static const Color textPrimary = Color(0xFF181A1F);
  static const Color textSecondary = Color(0xFF555963);
  static const Color textMuted = Color(0xFF7B808C);

  // Dark typography
  static const Color darkTextPrimary = Color(0xFFF3F0E8);
  static const Color darkTextSecondary = Color(0xFFB3B0A8);
  static const Color darkTextMuted = Color(0xFF7D7B74);

  // Semantic feedback
  static const Color success = Color(0xFF2E7D4F);
  static const Color successMuted = Color(0x1A2E7D4F);
  static const Color darkSuccess = Color(0xFF4FB073);
  static const Color darkSuccessMuted = Color(0x2B4FB073);
}

/// Context-aware color tokens so every screen adapts cleanly between
/// White Mode and Dark Obsidian Mode.
class AppPalette {
  const AppPalette({
    required this.isDark,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.goldAccent,
    required this.goldMuted,
    required this.crimsonAccent,
    required this.crimsonMuted,
    required this.success,
    required this.successMuted,
  });

  final bool isDark;
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color goldAccent;
  final Color goldMuted;
  final Color crimsonAccent;
  final Color crimsonMuted;
  final Color success;
  final Color successMuted;

  static const AppPalette light = AppPalette(
    isDark: false,
    background: AppColors.background,
    surface: AppColors.surface,
    surfaceElevated: AppColors.surfaceElevated,
    border: AppColors.border,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textMuted: AppColors.textMuted,
    goldAccent: AppColors.goldDark,
    goldMuted: AppColors.goldMuted,
    crimsonAccent: AppColors.crimsonDark,
    crimsonMuted: AppColors.crimsonMuted,
    success: AppColors.success,
    successMuted: AppColors.successMuted,
  );

  static const AppPalette dark = AppPalette(
    isDark: true,
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    surfaceElevated: AppColors.darkSurfaceElevated,
    border: AppColors.darkBorder,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textMuted: AppColors.darkTextMuted,
    goldAccent: AppColors.goldSoft,
    goldMuted: AppColors.darkGoldMuted,
    crimsonAccent: AppColors.crimsonSoft,
    crimsonMuted: AppColors.darkCrimsonMuted,
    success: AppColors.darkSuccess,
    successMuted: AppColors.darkSuccessMuted,
  );

  static AppPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

abstract final class AppTheme {
  /// Default layout direction for Arabic (Morocco 1BAC / 2BAC).
  static const TextDirection textDirection = TextDirection.rtl;

  /// Supported Arabic locale.
  static const Locale locale = Locale('ar', 'MA');

  /// Bundled offline Arabic font family.
  static const String fontFamily = 'Tajawal';

  static ThemeData light() => _build(
        brightness: Brightness.light,
        palette: AppPalette.light,
        colorScheme: const ColorScheme(
          brightness: Brightness.light,
          primary: AppColors.gold,
          onPrimary: AppColors.obsidian,
          primaryContainer: AppColors.goldMuted,
          onPrimaryContainer: AppColors.goldDark,
          secondary: AppColors.crimson,
          onSecondary: Colors.white,
          secondaryContainer: AppColors.crimsonMuted,
          onSecondaryContainer: AppColors.crimsonDark,
          error: AppColors.crimson,
          onError: Colors.white,
          errorContainer: AppColors.crimsonMuted,
          onErrorContainer: AppColors.crimsonDark,
          surface: AppColors.surface,
          onSurface: AppColors.textPrimary,
          onSurfaceVariant: AppColors.textSecondary,
          outline: AppColors.border,
          outlineVariant: Color(0xFFECE9E2),
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: AppColors.background,
          surfaceContainer: AppColors.surface,
          surfaceContainerHigh: AppColors.surfaceElevated,
          surfaceContainerHighest: Color(0xFFE7E4DC),
          inverseSurface: AppColors.obsidian,
          onInverseSurface: AppColors.background,
          inversePrimary: AppColors.gold,
        ),
        snackBarBg: AppColors.obsidian,
        snackBarFg: Colors.white,
      );

  static ThemeData dark() => _build(
        brightness: Brightness.dark,
        palette: AppPalette.dark,
        colorScheme: const ColorScheme(
          brightness: Brightness.dark,
          primary: AppColors.gold,
          onPrimary: AppColors.darkBackground,
          primaryContainer: AppColors.darkGoldMuted,
          onPrimaryContainer: AppColors.goldSoft,
          secondary: AppColors.crimson,
          onSecondary: AppColors.darkTextPrimary,
          secondaryContainer: AppColors.darkCrimsonMuted,
          onSecondaryContainer: AppColors.crimsonSoft,
          error: AppColors.crimson,
          onError: AppColors.darkTextPrimary,
          errorContainer: AppColors.darkCrimsonMuted,
          onErrorContainer: AppColors.crimsonSoft,
          surface: AppColors.darkSurface,
          onSurface: AppColors.darkTextPrimary,
          onSurfaceVariant: AppColors.darkTextSecondary,
          outline: AppColors.darkBorder,
          outlineVariant: Color(0xFF25282E),
          surfaceContainerLowest: AppColors.darkBackground,
          surfaceContainerLow: Color(0xFF15171A),
          surfaceContainer: AppColors.darkSurface,
          surfaceContainerHigh: AppColors.darkSurfaceElevated,
          surfaceContainerHighest: Color(0xFF2A2D34),
          inverseSurface: AppColors.darkTextPrimary,
          onInverseSurface: AppColors.darkBackground,
          inversePrimary: Color(0xFF8C6E10),
        ),
        snackBarBg: AppColors.darkSurfaceElevated,
        snackBarFg: AppColors.darkTextPrimary,
      );

  static ThemeData _build({
    required Brightness brightness,
    required AppPalette palette,
    required ColorScheme colorScheme,
    required Color snackBarBg,
    required Color snackBarFg,
  }) {
    final textTheme = TextTheme(
      displayLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w800,
        height: 1.35,
        color: palette.textPrimary,
      ),
      displayMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.35,
        color: palette.textPrimary,
      ),
      headlineLarge: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.4,
        color: palette.textPrimary,
      ),
      headlineMedium: TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.w700,
        height: 1.4,
        color: palette.textPrimary,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.45,
        color: palette.textPrimary,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.5,
        color: palette.textPrimary,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.5,
        color: palette.goldAccent,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.65,
        color: palette.textPrimary,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.6,
        color: palette.textSecondary,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: palette.textMuted,
      ),
      labelLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: AppColors.obsidian,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: palette.goldAccent,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: palette.textSecondary,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.background,
      canvasColor: palette.background,
      textTheme: textTheme,
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: palette.textPrimary,
        ),
        iconTheme: IconThemeData(color: palette.goldAccent),
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: palette.border),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.obsidian,
          disabledBackgroundColor: palette.surfaceElevated,
          disabledForegroundColor: palette.textMuted,
          elevation: 0,
          minimumSize: const Size(double.infinity, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.goldAccent,
          side: const BorderSide(color: AppColors.gold, width: 1.3),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.goldAccent,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.surfaceElevated,
        selectedColor: palette.goldMuted,
        disabledColor: palette.surface,
        side: BorderSide(color: palette.border),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: palette.textPrimary,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: palette.goldAccent,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surface,
        hintStyle: TextStyle(color: palette.textMuted),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: AppColors.gold, width: 1.5),
        ),
        errorBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: AppColors.crimson, width: 1.2),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.gold,
        linearTrackColor: palette.surfaceElevated,
        circularTrackColor: palette.surfaceElevated,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.surface,
        indicatorColor: palette.goldMuted,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? palette.goldAccent : palette.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? palette.goldAccent : palette.textSecondary,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: snackBarBg,
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: snackBarFg,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: palette.isDark
              ? BorderSide(color: palette.border)
              : BorderSide.none,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.border),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: palette.goldAccent,
        textColor: palette.textPrimary,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
    );
  }
}

/// Manages and persists the active Dark / Light mode across the app.
class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController([super.initialMode = ThemeMode.light]);

  bool get isDark => value == ThemeMode.dark;

  void setMode(ThemeMode mode) {
    if (value == mode) return;
    value = mode;
  }

  void toggle() {
    value = isDark ? ThemeMode.light : ThemeMode.dark;
  }
}

/// Provides [ThemeController] down the widget tree without external packages.
class ThemeScope extends InheritedNotifier<ThemeController> {
  const ThemeScope({
    super.key,
    required ThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static ThemeController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<ThemeScope>()
        ?.notifier;
  }
}

/// Ensures consistent RTL layout direction across the app.
class RtlAppWrapper extends StatelessWidget {
  const RtlAppWrapper({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppTheme.textDirection,
      child: child,
    );
  }
}
