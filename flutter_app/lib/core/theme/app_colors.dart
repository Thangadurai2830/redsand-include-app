import 'package:flutter/material.dart';

class AppColors {
  // Primary Brand Colors
  static const Color deepRoyalPurple  = Color(0xFF5B3FD6);
  static const Color mainPurple       = Color(0xFF6C63FF);
  static const Color softLavender     = Color(0xFF8B7BFF);
  static const Color lightLavender    = Color(0xFFCFC7FF);
  static const Color veryLightPurpleBg = Color(0xFFF3F0FF);

  // Brand gradient ramp (splash / onboarding / role-selection backgrounds)
  static const Color gradientStart    = Color(0xFF3A2FB0); // darkest stop
  static const Color brandPurpleDark  = Color(0xFF4C3FC1);
  static const Color brandPurple      = Color(0xFF5B50E8); // primary CTA / accents
  static const Color brandPurpleMid   = Color(0xFF7B72F5);
  static const Color brandPurpleLight = Color(0xFF9D94FF);

  // Secondary Accent Colors
  static const Color cyanBlue  = Color(0xFF4DA8FF);
  static const Color softSkyBlue = Color(0xFFDDEEFF);
  static const Color mintGreen = Color(0xFF37D6B5);
  static const Color lightMint = Color(0xFFDFFAF4);

  // Role-card icon colors
  static const Color ownerBlue    = Color(0xFF3B82F6);
  static const Color sellerGreen  = Color(0xFF059669);
  static const Color companyAmber = Color(0xFFD97706);

  // Role-card icon backgrounds
  static const Color userRoleIconBg    = Color(0xFFEDE9FF);
  static const Color ownerRoleIconBg   = Color(0xFFE1F0FF);
  static const Color sellerRoleIconBg  = Color(0xFFE6F9F2);
  static const Color companyRoleIconBg = Color(0xFFFFF4E6);

  // Card / surface tokens
  static const Color cardBgUnselected     = Color(0xFFFAFAFE);
  static const Color cardBorderUnselected = Color(0xFFEAE8FF);
  static const Color logoGradientEnd      = Color(0xFFE8E4FF);

  // Text Colors
  static const Color primaryDarkText    = Color(0xFF1F2937);
  static const Color darkText           = Color(0xFF1A1640); // card titles
  static const Color labelPurple        = Color(0xFF4B4880); // section labels
  static const Color secondaryGrayText  = Color(0xFF6B7280);
  static const Color white              = Color(0xFFFFFFFF);

  // Supporting UI Colors
  static const Color softPink   = Color(0xFFFFD9E8);
  static const Color warmCream  = Color(0xFFFFF4E8);
  static const Color lightGrayBg = Color(0xFFF7F8FC);
  static const Color borderGray = Color(0xFFE5E7EB);

  // Gradients
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.45, 1.0],
    colors: [deepRoyalPurple, mainPurple, softLavender],
  );

  static const LinearGradient splashGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.5, 1.0],
    colors: [gradientStart, brandPurple, softLavender],
  );

  static const LinearGradient roleSelectionGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.6, 1.0],
    colors: [brandPurpleDark, brandPurpleMid, brandPurpleLight],
  );

  static const LinearGradient ctaGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [brandPurpleDark, brandPurpleMid],
  );
}
