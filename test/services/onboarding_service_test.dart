import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:todo/services/onboarding_service.dart';

void main() {
  late OnboardingService onboardingService;

  setUpAll(() async {
    // Initialize Hive for testing
    await Hive.initFlutter();
  });

  setUp(() async {
    // Clear any existing data
    await Hive.deleteBoxFromDisk('onboarding');
    onboardingService = OnboardingService();
    await onboardingService.init();
  });

  tearDown(() async {
    await onboardingService.dispose();
  });

  group('OnboardingService', () {
    test('initial state should be not completed', () {
      expect(onboardingService.isOnboardingCompleted(), false);
    });

    test('marking onboarding as completed should persist', () async {
      // Initially not completed
      expect(onboardingService.isOnboardingCompleted(), false);

      // Mark as completed
      await onboardingService.markOnboardingCompleted();
      expect(onboardingService.isOnboardingCompleted(), true);

      // Verify persistence by creating a new instance
      final newService = OnboardingService();
      await newService.init();
      expect(newService.isOnboardingCompleted(), true);
      await newService.dispose();
    });

    test('resetting onboarding should clear the flag', () async {
      // Mark as completed
      await onboardingService.markOnboardingCompleted();
      expect(onboardingService.isOnboardingCompleted(), true);

      // Reset
      await onboardingService.resetOnboarding();
      expect(onboardingService.isOnboardingCompleted(), false);
    });

    test('service should handle multiple complete calls', () async {
      await onboardingService.markOnboardingCompleted();
      expect(onboardingService.isOnboardingCompleted(), true);

      // Call again shouldn't cause issues
      await onboardingService.markOnboardingCompleted();
      expect(onboardingService.isOnboardingCompleted(), true);
    });
  });
}
