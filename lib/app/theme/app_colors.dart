import 'package:flutter/material.dart';

/// Design color tokens aligned with the Proposed UI mockups and brand identity.
class AppColors {
  const AppColors._();

  static const Color primaryBlue = Color(0xFF0B5FFF);
  static const Color primaryBlueLight = Color(0xFF2575FC);
  static const Color controlNavy = Color(0xFF071B33);
  static const Color freshAqua = Color(0xFF20C7B5);

  static const Color activeGreen = Color(0xFF16A34A);
  static const Color activeGreenBg = Color(0xFFDCFCE7);
  static const Color whatsappGreen = Color(0xFF25D366);

  static const Color skyTint = Color(0xFFEAF4FF);
  static const Color background = Color(0xFFF5F7FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color slate = Color(0xFF4A5568);
  static const Color mutedText = Color(0xFF718096);
  static const Color border = Color(0xFFE2E8F0);

  static const Color danger = Color(0xFFDC2626);
  static const Color dangerBg = Color(0xFFFEE2E2);
  static const Color warning = Color(0xFFD97706);
  static const Color warningBg = Color(0xFFFEF3C7);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryBlue, primaryBlueLight],
  );
}
