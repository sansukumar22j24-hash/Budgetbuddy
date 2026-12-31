import 'package:material_ui/material_ui.dart';

/// Semantic color tokens for SpendWise light and dark fintech themes.
abstract final class AppColors {
  // Brand accents (deep emerald-teal primary with restrained bright emerald)
  static const Color primaryLight = Color(0xFF0B6E5B);
  static const Color primaryContainerLight = Color(0xFFD6F2EB);
  static const Color accentLight = Color(0xFF10B981);

  static const Color primaryDark = Color(0xFF2DD4BF);
  static const Color primaryContainerDark = Color(0xFF123B35);
  static const Color accentDark = Color(0xFF34D399);

  // Neutral surfaces & borders
  static const Color backgroundLight = Color(0xFFF5F7F6);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceMutedLight = Color(0xFFEDF2F0);
  static const Color borderLight = Color(0xFFDDE6E2);
  static const Color textPrimaryLight = Color(0xFF0E1B18);
  static const Color textSecondaryLight = Color(0xFF526661);

  static const Color backgroundDark = Color(0xFF08100F);
  static const Color surfaceDark = Color(0xFF101C1A);
  static const Color surfaceMutedDark = Color(0xFF172724);
  static const Color borderDark = Color(0xFF223632);
  static const Color textPrimaryDark = Color(0xFFEEF5F3);
  static const Color textSecondaryDark = Color(0xFF93ABA5);

  // Budget threshold & status semantics
  static const Color success = Color(0xFF059669);
  static const Color warning = Color(0xFFD97706);
  static const Color danger = Color(0xFFDC2626);
  static const Color info = Color(0xFF0284C7);

  static const LinearGradient heroGradientLight = LinearGradient(
    colors: <Color>[Color(0xFF0B6E5B), Color(0xFF0F8B72)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroGradientDark = LinearGradient(
    colors: <Color>[Color(0xFF0F3D36), Color(0xFF0B6E5B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
