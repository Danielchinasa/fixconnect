import 'package:flutter/material.dart';

class AppColors {
  // Brand colors
  static const cyprus = Color(0xFF004741);
  static const sand = Color(0xFFF0EDE4);

  static const primaryLight = cyprus;
  static const primaryDark = cyprus;
  static const secondary = sand;
  static const onPrimary = Colors.white;
  static Color grey900 = Color(0xff212121);
  static Color grey800 = Color(0xff424242);
  static Color grey700 = Color(0xff616161);
  static Color grey600 = Color(0xff757575);
  static Color grey500 = Color(0xff9e9e9e);
  static Color grey400 = Color(0xffbdbdbd);
  static Color grey300 = Color(0xffe0e0e0);
  static Color grey200 = Color(0xffeeeeee);
  static Color grey100 = Color(0xfff5f5f5);

  // Light mode (Sand background with crisp white cards)
  static const lightBackground = sand;
  static const lightText = Color(0xFF14211F);
  static const surfaceSelectedLight = Color(0xFFE2E8E5);
  static const surfaceLight = Color(0xFFFFFFFF);

  // Dark mode (Deep Cyprus-tinted background)
  static const darkBackground = Color(0xFF0E1715);
  static const darkText = sand;
  static const surfaceSelectedDark = Color(0x26F0EDE4);
  static const surfaceDark = Color(0xFF172522);

  // Common
  static const error = Color(0xFFEF4444);
  static const success = Color(0xFF22C55E);
}
