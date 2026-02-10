import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Service to manage onboarding state and persistence
class OnboardingService {
  static const String _boxName = 'onboarding';
  static const String _completedKey = 'onboarding_completed';

  Box<bool>? _box;

  // Singleton pattern
  static final OnboardingService _instance = OnboardingService._internal();
  factory OnboardingService() => _instance;
  OnboardingService._internal();

  /// Initialize the onboarding service and open Hive box
  Future<void> init() async {
    try {
      _box = await Hive.openBox<bool>(_boxName);
    } catch (e) {
      // Box data is corrupted, delete and recreate
      debugPrint('Onboarding box corrupted during open, deleting: $e');
      await Hive.deleteBoxFromDisk(_boxName);
      _box = await Hive.openBox<bool>(_boxName);
    }
  }

  /// Check if onboarding has been completed
  bool isOnboardingCompleted() {
    if (_box == null) {
      debugPrint('Warning: OnboardingService not initialized');
      return false;
    }
    return _box!.get(_completedKey, defaultValue: false) ?? false;
  }

  /// Mark onboarding as completed
  Future<void> markOnboardingCompleted() async {
    if (_box == null) {
      debugPrint('Warning: OnboardingService not initialized');
      return;
    }
    await _box!.put(_completedKey, true);
    debugPrint('Onboarding marked as completed');
  }

  /// Reset onboarding state (useful for testing)
  Future<void> resetOnboarding() async {
    if (_box == null) {
      debugPrint('Warning: OnboardingService not initialized');
      return;
    }
    await _box!.delete(_completedKey);
    debugPrint('Onboarding reset');
  }

  /// Close the box (call on app dispose if needed)
  Future<void> dispose() async {
    await _box?.close();
  }
}
