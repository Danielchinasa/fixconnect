import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  static const _prefKey = 'app_theme_mode';

  ThemeCubit() : super(ThemeMode.light) {
    _loadSavedTheme();
  }

  Future<void> _loadSavedTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved == 'dark') {
        emit(ThemeMode.dark);
      } else if (saved == 'light') {
        emit(ThemeMode.light);
      }
    } catch (_) {
      // Keep default light theme if preferences are unavailable.
    }
  }

  Future<void> _saveTheme(ThemeMode mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, mode == ThemeMode.dark ? 'dark' : 'light');
    } catch (_) {
      // Best-effort persistence.
    }
  }

  void setLightMode() {
    emit(ThemeMode.light);
    _saveTheme(ThemeMode.light);
  }

  void setDarkMode() {
    emit(ThemeMode.dark);
    _saveTheme(ThemeMode.dark);
  }

  void toggleTheme() {
    final next = state == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    emit(next);
    _saveTheme(next);
  }
}
