import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/storage_service.dart';

final themeProvider = NotifierProvider<ThemeNotifier, ThemeMode>(
  ThemeNotifier.new,
);

class ThemeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final saved = StorageService.loadThemeMode();
    return switch (saved) {
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };
  }

  void toggleTheme() {
    if (state == ThemeMode.dark) {
      setLight();
    } else {
      setDark();
    }
  }

  void setLight() {
    state = ThemeMode.light;
    StorageService.saveThemeMode('light');
  }

  void setDark() {
    state = ThemeMode.dark;
    StorageService.saveThemeMode('dark');
  }

  void setSystem() {
    state = ThemeMode.system;
    StorageService.saveThemeMode('system');
  }
}
