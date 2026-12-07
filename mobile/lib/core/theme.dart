import 'package:material_ui/material_ui.dart';

/// Colours of the Sprint 1 mock-ups (zrodlo_makiet/makiety.html).
abstract final class AppColors {
  static const accent = Color(0xFFD7263D);
  static const accentSoft = Color(0xFFFBE3E6);
  static const onboardingTop = Color(0xFFFBEDEE);
  static const ink = Color(0xFF1F2430);
  static const body = Color(0xFF374151);
  static const muted = Color(0xFF6B7280);
  static const line = Color(0xFFE5E7EB);
  static const background = Color(0xFFF6F5F2);
  static const neutralSoft = Color(0xFFF3F4F6);
  static const gold = Color(0xFFF2A900);
  static const goldText = Color(0xFF9A6B00);
  static const goldSoft = Color(0xFFFFF5DA);
  static const myMajor = Color(0xFF2F6FED);
  static const myMajorText = Color(0xFF1E4FB8);
  static const myMajorSoft = Color(0xFFEEF3FE);
  static const myMajorTile = Color(0xFFE8EFFD);
  static const free = Color(0xFF9CA3AF);
  static const freeBar = Color(0xFFD1D5DB);
  static const success = Color(0xFF1E8E4A);
  static const successSoft = Color(0xFFE7F6EC);
  static const barTrack = Color(0xFFECE9E3);
}

ThemeData buildTheme() {
  final base = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      primary: AppColors.accent,
      surface: AppColors.background,
    ),
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: 'Inter',
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 72,
      indicatorColor: AppColors.accentSoft,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11.5,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: states.contains(WidgetState.selected) ? AppColors.ink : AppColors.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) =>
            IconThemeData(size: 22, color: states.contains(WidgetState.selected) ? AppColors.accent : AppColors.muted),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.line,
        disabledForegroundColor: AppColors.muted,
        minimumSize: const Size.fromHeight(50),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

abstract final class AppText {
  static const label = TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w500);
  static const screenTitle = TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.ink);
}
