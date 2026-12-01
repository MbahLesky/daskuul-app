// GENERATED FROM platform/design/tokens.json — DO NOT EDIT BY HAND
import 'package:flutter/material.dart';

class AppBrandTokens {
  const AppBrandTokens._();

  static const String wordmark = 'Daskuul';
}

class AppSpacing {
  const AppSpacing._();

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;
}

class AppRadius {
  const AppRadius._();

  static const double sm = 4.0;
  static const double control = 8.0;
  static const double card = 12.0;
  static const double pill = 9999.0;
}

class AppLayoutTokens {
  const AppLayoutTokens._();

  static const double touchTargetMin = 48.0;
  static const double sidebarWidth = 260.0;
  static const double mobileFrameWidth = 390.0;
  static const double mobileFrameHeight = 844.0;
  static const Duration stateChangeDuration = Duration(milliseconds: 100);
  static const Duration surfaceEnterDuration = Duration(milliseconds: 200);
}

class AppTypographyTokens {
  const AppTypographyTokens._();

  static const String headingFamily = 'Plus Jakarta Sans';
  static const String bodyFamily = 'Inter';

  static const TextStyle headingXl = TextStyle(
    fontFamily: AppTypographyTokens.headingFamily,
    fontSize: 32.0,
    height: 1.2500,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
  );

  static const TextStyle headingLg = TextStyle(
    fontFamily: AppTypographyTokens.headingFamily,
    fontSize: 24.0,
    height: 1.3333,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.25,
  );

  static const TextStyle headingMd = TextStyle(
    fontFamily: AppTypographyTokens.headingFamily,
    fontSize: 20.0,
    height: 1.4000,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
  );

  static const TextStyle headingSm = TextStyle(
    fontFamily: AppTypographyTokens.headingFamily,
    fontSize: 18.0,
    height: 1.4444,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.0,
  );

  static const TextStyle bodyLg = TextStyle(
    fontFamily: AppTypographyTokens.bodyFamily,
    fontSize: 18.0,
    height: 1.5556,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.0,
  );

  static const TextStyle bodyMd = TextStyle(
    fontFamily: AppTypographyTokens.bodyFamily,
    fontSize: 16.0,
    height: 1.5000,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.0,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: AppTypographyTokens.bodyFamily,
    fontSize: 16.0,
    height: 1.5000,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.0,
  );

  static const TextStyle labelLg = TextStyle(
    fontFamily: AppTypographyTokens.bodyFamily,
    fontSize: 16.0,
    height: 1.5000,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.0,
  );

  static const TextStyle labelMd = TextStyle(
    fontFamily: AppTypographyTokens.bodyFamily,
    fontSize: 14.0,
    height: 1.4286,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.0,
  );

  static const TextStyle labelSm = TextStyle(
    fontFamily: AppTypographyTokens.bodyFamily,
    fontSize: 14.0,
    height: 1.4286,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.0,
  );

  static const TextStyle markLg = TextStyle(
    fontFamily: AppTypographyTokens.bodyFamily,
    fontSize: 24.0,
    height: 1.3333,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.0,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.mutedSurface,
    required this.border,
    required this.text,
    required this.textMuted,
    required this.primary,
    required this.onPrimary,
    required this.primaryHover,
    required this.primaryPressed,
    required this.primarySoft,
    required this.onPrimarySoft,
    required this.primaryDisabled,
    required this.success,
    required this.onSuccess,
    required this.successSoft,
    required this.onSuccessSoft,
    required this.warning,
    required this.onWarning,
    required this.warningSoft,
    required this.onWarningSoft,
    required this.error,
    required this.onError,
    required this.errorSoft,
    required this.onErrorSoft,
  });

  final Color background;
  final Color surface;
  final Color mutedSurface;
  final Color border;
  final Color text;
  final Color textMuted;
  final Color primary;
  final Color onPrimary;
  final Color primaryHover;
  final Color primaryPressed;
  final Color primarySoft;
  final Color onPrimarySoft;
  final Color primaryDisabled;
  final Color success;
  final Color onSuccess;
  final Color successSoft;
  final Color onSuccessSoft;
  final Color warning;
  final Color onWarning;
  final Color warningSoft;
  final Color onWarningSoft;
  final Color error;
  final Color onError;
  final Color errorSoft;
  final Color onErrorSoft;

  static const AppColors light = AppColors(
    background: Color(0xFFF7F9FC),
    surface: Color(0xFFFFFFFF),
    mutedSurface: Color(0xFFEEF2F6),
    border: Color(0xFFDDE3EE),
    text: Color(0xFF101828),
    textMuted: Color(0xFF475467),
    primary: Color(0xFF1E4FD8),
    onPrimary: Color(0xFFFFFFFF),
    primaryHover: Color(0xFF1A42B5),
    primaryPressed: Color(0xFF153590),
    primarySoft: Color(0xFFE8EEFD),
    onPrimarySoft: Color(0xFF101828),
    primaryDisabled: Color(0xFFA9BDF0),
    success: Color(0xFF15803D),
    onSuccess: Color(0xFFFFFFFF),
    successSoft: Color(0xFFE6F4EA),
    onSuccessSoft: Color(0xFF003916),
    warning: Color(0xFFB45309),
    onWarning: Color(0xFFFFFFFF),
    warningSoft: Color(0xFFFFEDE5),
    onWarningSoft: Color(0xFF532200),
    error: Color(0xFFB42318),
    onError: Color(0xFFFFFFFF),
    errorSoft: Color(0xFFFFEDEA),
    onErrorSoft: Color(0xFF690001),
  );

  static const AppColors dark = AppColors(
    background: Color(0xFF0B1220),
    surface: Color(0xFF121B2E),
    mutedSurface: Color(0xFF1A243A),
    border: Color(0xFF24304A),
    text: Color(0xFFE6EBF5),
    textMuted: Color(0xFF9AA7C0),
    primary: Color(0xFF6C93FF),
    onPrimary: Color(0xFF0B1220),
    primaryHover: Color(0xFF86A6FF),
    primaryPressed: Color(0xFF557CEB),
    primarySoft: Color(0xFF1A2744),
    onPrimarySoft: Color(0xFFE6EBF5),
    primaryDisabled: Color(0xFF344773),
    success: Color(0xFF4ADE80),
    onSuccess: Color(0xFF052E16),
    successSoft: Color(0xFF112D1F),
    onSuccessSoft: Color(0xFF86EFAC),
    warning: Color(0xFFFBBF24),
    onWarning: Color(0xFF451A03),
    warningSoft: Color(0xFF31210F),
    onWarningSoft: Color(0xFFFCD34D),
    error: Color(0xFFF87171),
    onError: Color(0xFF450A0A),
    errorSoft: Color(0xFF35161A),
    onErrorSoft: Color(0xFFFCA5A5),
  );

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? mutedSurface,
    Color? border,
    Color? text,
    Color? textMuted,
    Color? primary,
    Color? onPrimary,
    Color? primaryHover,
    Color? primaryPressed,
    Color? primarySoft,
    Color? onPrimarySoft,
    Color? primaryDisabled,
    Color? success,
    Color? onSuccess,
    Color? successSoft,
    Color? onSuccessSoft,
    Color? warning,
    Color? onWarning,
    Color? warningSoft,
    Color? onWarningSoft,
    Color? error,
    Color? onError,
    Color? errorSoft,
    Color? onErrorSoft,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      mutedSurface: mutedSurface ?? this.mutedSurface,
      border: border ?? this.border,
      text: text ?? this.text,
      textMuted: textMuted ?? this.textMuted,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryHover: primaryHover ?? this.primaryHover,
      primaryPressed: primaryPressed ?? this.primaryPressed,
      primarySoft: primarySoft ?? this.primarySoft,
      onPrimarySoft: onPrimarySoft ?? this.onPrimarySoft,
      primaryDisabled: primaryDisabled ?? this.primaryDisabled,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successSoft: successSoft ?? this.successSoft,
      onSuccessSoft: onSuccessSoft ?? this.onSuccessSoft,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningSoft: warningSoft ?? this.warningSoft,
      onWarningSoft: onWarningSoft ?? this.onWarningSoft,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      errorSoft: errorSoft ?? this.errorSoft,
      onErrorSoft: onErrorSoft ?? this.onErrorSoft,
    );
  }

  @override
  AppColors lerp(covariant ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) {
      return this;
    }
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      mutedSurface: Color.lerp(mutedSurface, other.mutedSurface, t)!,
      border: Color.lerp(border, other.border, t)!,
      text: Color.lerp(text, other.text, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primaryHover: Color.lerp(primaryHover, other.primaryHover, t)!,
      primaryPressed: Color.lerp(primaryPressed, other.primaryPressed, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      onPrimarySoft: Color.lerp(onPrimarySoft, other.onPrimarySoft, t)!,
      primaryDisabled: Color.lerp(primaryDisabled, other.primaryDisabled, t)!,
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      onSuccessSoft: Color.lerp(onSuccessSoft, other.onSuccessSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      onWarningSoft: Color.lerp(onWarningSoft, other.onWarningSoft, t)!,
      error: Color.lerp(error, other.error, t)!,
      onError: Color.lerp(onError, other.onError, t)!,
      errorSoft: Color.lerp(errorSoft, other.errorSoft, t)!,
      onErrorSoft: Color.lerp(onErrorSoft, other.onErrorSoft, t)!,
    );
  }
}
