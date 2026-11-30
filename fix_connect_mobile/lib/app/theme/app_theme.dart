import 'package:fix_connect_mobile/app/theme/app_text_style_extension.dart';
import 'package:fix_connect_mobile/app/theme/app_theme_extension.dart';
import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_text_styles.dart';

class AppTheme {
  // Light Theme
  static ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: AppColors.lightBackground,
    primaryColor: AppColors.primaryLight,

    textTheme: TextTheme(
      titleLarge: AppTextStyles.heading.copyWith(color: AppColors.primaryLight),
      displayMedium: AppTextStyles.h3Heading.copyWith(
        color: AppColors.primaryLight,
      ),
      displayLarge: AppTextStyles.h2Heading.copyWith(
        color: AppColors.primaryLight,
      ),
      bodyMedium: AppTextStyles.body.copyWith(color: AppColors.lightText),
      bodySmall: AppTextStyles.description.copyWith(color: Colors.white70),
    ),

    colorScheme: ColorScheme.light(
      primary: AppColors.primaryLight,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.secondary,
      onSecondary: AppColors.cyprus,
      surface: AppColors.lightBackground,
      onSurface: AppColors.lightText,
      error: AppColors.error,
    ),
    extensions: [
      AppThemeExtension(
        surfaceSelected: AppColors.surfaceSelectedLight,
        surface: AppColors.surfaceLight,
      ),
      AppTextStyleExtension(
        bodyLargeSemibold: AppTextStyles.bodyLargeSemibold(
          color: AppColors.lightText,
        ),
      ),
    ],
  );

  // dark theme
  static ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: AppColors.darkBackground,
    primaryColor: AppColors.primaryDark,

    textTheme: TextTheme(
      titleLarge: AppTextStyles.heading.copyWith(color: AppColors.sand),
      displayLarge: AppTextStyles.h2Heading.copyWith(color: AppColors.sand),
      displayMedium: AppTextStyles.h3Heading.copyWith(color: AppColors.sand),
      bodyMedium: AppTextStyles.body.copyWith(color: AppColors.darkText),
      bodySmall: AppTextStyles.description.copyWith(color: Colors.white70),
    ),

    colorScheme: ColorScheme.dark(
      primary: AppColors.primaryDark,
      onPrimary: AppColors.sand,
      secondary: AppColors.secondary,
      onSecondary: AppColors.cyprus,
      surface: AppColors.darkBackground,
      onSurface: AppColors.darkText,
      error: AppColors.error,
    ),

    extensions: [
      AppThemeExtension(
        surfaceSelected: AppColors.surfaceSelectedDark,
        surface: AppColors.surfaceDark,
      ),
      AppTextStyleExtension(
        bodyLargeSemibold: AppTextStyles.bodyLargeSemibold(
          color: AppColors.darkText,
        ),
      ),
    ],
  );
}
