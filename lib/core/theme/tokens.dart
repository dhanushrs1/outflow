import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const lightPrimary = Color(0xFF4F46E5);
  static const lightAccent = Color(0xFFB86524);
  static const lightBackground = Color(0xFFF5F5FB);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightText = Color(0xFF202035);
  static const lightSecondary = Color(0xFF66677D);
  static const lightBorder = Color(0xFFE2E2F0);
  static const lightError = Color(0xFFDC2626);
  static const darkPrimary = Color(0xFFB8AEFF);
  static const darkAccent = Color(0xFFF2B878);
  static const darkBackground = Color(0xFF10101B);
  static const darkSurface = Color(0xFF1B1B2B);
  static const darkText = Color(0xFFF5F3FF);
  static const darkSecondary = Color(0xFFAEACC3);
  static const darkBorder = Color(0xFF33334A);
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
  static const chartHeight = 112.0;
  static const barWidth = 24.0;
  static const summaryMinWidth = 160.0;
  static const hero = Color(0xFF27234D);
  static const onHero = AppColors.darkText;
  static const heroMuted = Color(0xFFD1CBEE);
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
  static const pitch = 48.0;
  static const cell = 32.0;
  static const light = [
    Color(0xFFEDE9FE),
    Color(0xFFC4B5FD),
    Color(0xFF8B5CF6),
    Color(0xFF5B21B6),
  ];
  static const dark = [
    Color(0xFF2D244B),
    Color(0xFF4C357C),
    Color(0xFF8055C8),
    Color(0xFFB8AEFF),
  ];
}

abstract final class AnalyticsTokens {
  static const pointWidth = 80.0;
  static const trendHeight = 208.0;
  static const barHeight = 144.0;
  static const donutSize = 280.0;
}
