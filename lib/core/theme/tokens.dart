import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const lightPrimary = Color(0xFFE86A4A);
  static const lightAccent = Color(0xFF5B50A6);
  static const lightBackground = Color(0xFFFAF8FB);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceMuted = Color(0xFFF3EFF6);
  static const lightText = Color(0xFF1E1B2E);
  static const lightSecondary = Color(0xFF6E6A80);
  static const lightBorder = Color(0xFFEAE6F0);
  static const lightError = Color(0xFFDC2626);
  static const darkPrimary = Color(0xFFF28D6B);
  static const darkAccent = Color(0xFFA79BFF);
  static const darkBackground = Color(0xFF0E101D);
  static const darkSurface = Color(0xFF1A1D2E);
  static const darkSurfaceMuted = Color(0xFF23273D);
  static const darkText = Color(0xFFF5F3FF);
  static const darkSecondary = Color(0xFFA6A3BA);
  static const darkBorder = Color(0xFF2C3048);
  static const darkError = Color(0xFFF87171);
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
  static const double contentWidth = 640;
  static const double controlHeight = 48;
}

abstract final class AppRadius {
  static const control = BorderRadius.all(Radius.circular(16));
  static const card = BorderRadius.all(Radius.circular(24));
}

abstract final class AppMotion {
  static const short = Duration(milliseconds: 220);
  static const entrance = Duration(milliseconds: 320);
}

abstract final class DashboardTokens {
  static const chartHeight = 116.0;
  static const barWidth = 24.0;
  static const summaryMinWidth = 148.0;
  static const hero = Color(0xFF2C2754);
  static const heroSecondary = Color(0xFF4F468E);
  static const onHero = AppColors.darkText;
  static const heroMuted = Color(0xFFD5CFF0);
}

abstract final class AppTypography {
  static const family = 'Manrope';
  static const fallback = ['Roboto', 'Arial', 'sans-serif'];
  static const amount = TextStyle(
    fontSize: 36,
    fontWeight: FontWeight.w800,
    height: 1.2,
  );
  static const title = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    height: 1.3,
  );
  static const heading = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.4,
  );
  static const body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.6,
  );
  static const label = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );
}

abstract final class CategoryTokens {
  static const light = [
    Color(0xFF6652A3),
    Color(0xFF387B82),
    Color(0xFF346F73),
    Color(0xFF75517C),
    Color(0xFF805D37),
    Color(0xFF4E6584),
    Color(0xFF9B4A5A),
    Color(0xFF62599A),
    Color(0xFF337B75),
    Color(0xFF8A576B),
    Color(0xFF666B71),
  ];
  static const dark = [
    Color(0xFF85C99A),
    Color(0xFFB0CE8B),
    Color(0xFF8BC7CA),
    Color(0xFFC5A0CE),
    Color(0xFFDBB486),
    Color(0xFF9CB7DE),
    Color(0xFFEAA2B0),
    Color(0xFFB8ACEA),
    Color(0xFF80D1C5),
    Color(0xFFD7A0BA),
    Color(0xFFAFB6BF),
  ];
}

abstract final class HeatmapTokens {
  static const pitch = 44.0;
  static const cell = 28.0;
  static const light = [
    Color(0xFFEDE9FE),
    Color(0xFFC4B5FD),
    Color(0xFF8B5CF6),
    Color(0xFF5B21B6),
  ];
  static const dark = [
    Color(0xFF2C263B),
    Color(0xFF6B484E),
    Color(0xFFB36B5E),
    Color(0xFFF28D6B),
  ];
}

abstract final class AnalyticsTokens {
  static const pointWidth = 80.0;
  static const trendHeight = 208.0;
  static const barHeight = 144.0;
  static const donutSize = 280.0;
}
