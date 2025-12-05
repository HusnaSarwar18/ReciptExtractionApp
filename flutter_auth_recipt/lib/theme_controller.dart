import 'package:flutter/material.dart';

// Global theme controller to toggle light/dark at runtime across pages
final ValueNotifier<ThemeMode> appThemeMode = ValueNotifier(ThemeMode.system);

void toggleAppTheme() {
  appThemeMode.value = appThemeMode.value == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
}


