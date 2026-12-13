import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final primary = dark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final text = dark ? AppColors.darkText : AppColors.lightText;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: brightness,
        ).copyWith(
          primary: primary,
          onPrimary: dark ? AppColors.darkBackground : Colors.white,
          secondary: dark ? AppColors.darkAccent : AppColors.lightAccent,
          primaryContainer: dark
              ? const Color(0xFF39262B)
              : const Color(0xFFFDECE7),
          onPrimaryContainer: dark
              ? const Color(0xFFFFD5C8)
              : const Color(0xFF9E3A22),
          surface: dark ? AppColors.darkSurface : AppColors.lightSurface,
          onSurface: text,
          onSurfaceVariant: dark
              ? AppColors.darkSecondary
              : AppColors.lightSecondary,
          outline: dark ? AppColors.darkBorder : AppColors.lightBorder,
          error: dark ? AppColors.darkError : AppColors.lightError,
          onError: dark ? AppColors.darkBackground : Colors.white,
        );
    final textTheme =
        TextTheme(
          displaySmall: AppTypography.amount,
          headlineMedium: AppTypography.title,
          titleMedium: AppTypography.heading,
          bodyLarge: AppTypography.body.copyWith(fontSize: 16),
          bodyMedium: AppTypography.body,
          labelLarge: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
          labelSmall: AppTypography.label,
        ).apply(
          fontFamily: AppTypography.family,
          fontFamilyFallback: AppTypography.fallback,
          bodyColor: text,
          displayColor: text,
        );
    final shape = RoundedRectangleBorder(borderRadius: AppRadius.control);
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: AppTypography.family,
      fontFamilyFallback: AppTypography.fallback,
      scaffoldBackgroundColor: dark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      textTheme: textTheme,
      dividerColor: scheme.outline,
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, AppSpacing.controlHeight),
          textStyle: textTheme.labelLarge,
          shape: shape,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surface,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: scheme.outline),
        shape: shape,
        labelStyle: textTheme.bodyMedium,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        shape: shape,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, AppSpacing.controlHeight),
          shape: shape,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, AppSpacing.controlHeight),
          shape: shape,
          side: BorderSide(color: scheme.outline),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.control,
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.control,
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        floatingLabelStyle: TextStyle(
          color: scheme.primary,
          fontWeight: FontWeight.w600,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.control,
          borderSide: BorderSide(color: scheme.outline),
        ),
        contentPadding: const EdgeInsets.all(AppSpacing.md),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
    );
  }
}
