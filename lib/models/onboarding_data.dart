import 'package:flutter/material.dart';

/// Data model for a single onboarding page
class OnboardingPageData {
  final String title;
  final String description;
  final IconData? icon;
  final String? imagePath;
  final List<FeatureItem>? features;

  const OnboardingPageData({
    required this.title,
    required this.description,
    this.icon,
    this.imagePath,
    this.features,
  });
}

/// Data model for a feature item (used in features page)
class FeatureItem {
  final String title;
  final String description;
  final IconData icon;

  const FeatureItem({
    required this.title,
    required this.description,
    required this.icon,
  });
}

/// Static onboarding data
class OnboardingData {
  static const List<OnboardingPageData> pages = [
    // Page 1: Welcome
    OnboardingPageData(
      title: 'Consistent',
      description: 'Your tasks, organized effortlessly',
      icon: Icons.check_circle_outline,
    ),
    
    // Page 2: Features
    OnboardingPageData(
      title: 'What makes us different',
      description: 'Powerful features to stay productive',
      features: [
        FeatureItem(
          title: 'Quick Add with Voice',
          description: 'Add tasks instantly using your voice or quick input',
          icon: Icons.mic_outlined,
        ),
        FeatureItem(
          title: 'Smart Notifications',
          description: 'Never miss a deadline with intelligent reminders',
          icon: Icons.notifications_outlined,
        ),
        FeatureItem(
          title: 'Projects & Organization',
          description: 'Organize tasks into projects and categories',
          icon: Icons.folder_outlined,
        ),
      ],
    ),
    
    // Page 3: Get Started
    OnboardingPageData(
      title: 'Ready to get organized?',
      description: 'Create your first task in seconds',
      icon: Icons.rocket_launch_outlined,
    ),
  ];
}
