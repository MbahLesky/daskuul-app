import 'package:flutter/material.dart';

import 'design_tokens.g.dart';

extension AppThemeColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>() ?? AppColors.light;
}

class AppTheme {
  const AppTheme._();

  static ThemeData light() => _build(Brightness.light, AppColors.light);

  static ThemeData dark() => _build(Brightness.dark, AppColors.dark);

  static ThemeData _build(Brightness brightness, AppColors colors) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      secondary: colors.primarySoft,
      onSecondary: colors.onPrimarySoft,
      error: colors.error,
      onError: colors.onError,
      surface: colors.surface,
      onSurface: colors.text,
      outline: colors.border,
      surfaceContainerHighest: colors.mutedSurface,
    );

    final textTheme = TextTheme(
      headlineLarge: AppTypographyTokens.headingXl.copyWith(color: colors.text),
      headlineMedium: AppTypographyTokens.headingLg.copyWith(color: colors.text),
      headlineSmall: AppTypographyTokens.headingMd.copyWith(color: colors.text),
      titleLarge: AppTypographyTokens.headingSm.copyWith(color: colors.text),
      titleMedium: AppTypographyTokens.labelLg.copyWith(color: colors.text),
      titleSmall: AppTypographyTokens.labelSm.copyWith(color: colors.text),
      bodyLarge: AppTypographyTokens.bodyLg.copyWith(color: colors.text),
      bodyMedium: AppTypographyTokens.bodyMd.copyWith(color: colors.text),
      bodySmall: AppTypographyTokens.labelMd.copyWith(color: colors.textMuted),
      labelLarge: AppTypographyTokens.labelLg.copyWith(color: colors.text),
      labelMedium: AppTypographyTokens.labelMd.copyWith(color: colors.textMuted),
      labelSmall: AppTypographyTokens.labelSm.copyWith(color: colors.textMuted),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.background,
      fontFamily: AppTypographyTokens.bodyFamily,
      textTheme: textTheme,
      extensions: [colors],
      dividerColor: colors.border,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: colors.surface,
        shape: Border(bottom: BorderSide(color: colors.border)),
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: colors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + AppSpacing.xs,
        ),
        hintStyle: AppTypographyTokens.bodyMd.copyWith(color: colors.textMuted),
        labelStyle: AppTypographyTokens.labelMd.copyWith(color: colors.text),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: BorderSide(color: colors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: BorderSide(color: colors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: BorderSide(color: colors.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: BorderSide(color: colors.error, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(double.infinity, AppLayoutTokens.touchTargetMin),
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          disabledBackgroundColor: colors.primaryDisabled,
          disabledForegroundColor: colors.onPrimary,
          textStyle: AppTypographyTokens.labelLg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          elevation: 0,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(
            AppLayoutTokens.touchTargetMin,
            AppLayoutTokens.touchTargetMin,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          disabledBackgroundColor: colors.primaryDisabled,
          disabledForegroundColor: colors.onPrimary,
          textStyle: AppTypographyTokens.labelLg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, AppLayoutTokens.touchTargetMin),
          backgroundColor: colors.surface,
          foregroundColor: colors.primary,
          textStyle: AppTypographyTokens.labelLg,
          side: BorderSide(color: colors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(AppLayoutTokens.touchTargetMin, AppLayoutTokens.touchTargetMin),
          foregroundColor: colors.primary,
          textStyle: AppTypographyTokens.labelLg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: colors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.card),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: colors.surface,
        indicatorColor: colors.primarySoft,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return AppTypographyTokens.labelMd.copyWith(
            color: isSelected ? colors.primary : colors.textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? colors.primary : colors.textMuted,
          );
        }),
      ),
    );
  }
}
