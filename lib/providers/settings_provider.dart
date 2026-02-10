import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/settings.dart';
import '../services/settings_service.dart';

final settingsProvider = AsyncNotifierProvider<SettingsNotifier, SettingsModel>(() {
  return SettingsNotifier();
});

class SettingsNotifier extends AsyncNotifier<SettingsModel> {
  final SettingsService _service = SettingsService();

  @override
  Future<SettingsModel> build() async {
    return _service.settings;
  }
  
  // Method to refresh from service
  Future<void> loadSettings() async {
    state = AsyncValue.data(_service.settings);
  }

  Future<void> toggleTheme(String mode) async {
    await _service.saveSettings(state.value!.copyWith(themeMode: mode));
    state = AsyncValue.data(_service.settings);
  }

  Future<void> toggleNotifications(bool value) async {
    await _service.saveSettings(state.value!.copyWith(notificationsEnabled: value));
    state = AsyncValue.data(_service.settings);
  }
  
  Future<void> setNotificationMinutes(int minutes) async {
    await _service.saveSettings(state.value!.copyWith(notificationMinutes: minutes));
    state = AsyncValue.data(_service.settings);
  }
  
  // Generic update helper for direct settings updates
  Future<void> updateSettings(SettingsModel newSettings) async {
    await _service.saveSettings(newSettings);
    state = AsyncValue.data(_service.settings);
  }
  
  Future<void> resetSettings() async {
    await _service.resetSettings();
    state = AsyncValue.data(_service.settings);
  }
}

// Derived provider for ThemeMode to be used in MaterialApp
final themeModeProvider = Provider<ThemeMode>((ref) {
  final settingsState = ref.watch(settingsProvider);
  return settingsState.maybeWhen(
    data: (settings) => settings.flutterThemeMode,
    orElse: () => ThemeMode.system,
  );
});
