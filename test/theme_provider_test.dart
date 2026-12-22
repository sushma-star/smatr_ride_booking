import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_ridebooking/provider/theme_provider.dart';
import 'package:smart_ridebooking/services/storage_service.dart';

void main() {
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    container = ProviderContainer();
  });

  tearDown(() => container.dispose());

  test('default theme is light', () {
    expect(container.read(themeProvider), ThemeMode.light);
  });

  test('toggleTheme switches and persists theme mode', () {
    final notifier = container.read(themeProvider.notifier);

    notifier.toggleTheme();
    expect(container.read(themeProvider), ThemeMode.dark);
    expect(StorageService.loadThemeMode(), 'dark');

    notifier.toggleTheme();
    expect(container.read(themeProvider), ThemeMode.light);
    expect(StorageService.loadThemeMode(), 'light');
  });

  test('setDark, setLight, and setSystem work', () {
    final notifier = container.read(themeProvider.notifier);

    notifier.setDark();
    expect(container.read(themeProvider), ThemeMode.dark);

    notifier.setSystem();
    expect(container.read(themeProvider), ThemeMode.system);

    notifier.setLight();
    expect(container.read(themeProvider), ThemeMode.light);
  });
}
