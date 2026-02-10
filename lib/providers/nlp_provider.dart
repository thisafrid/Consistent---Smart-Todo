/// NLP Provider
///
/// Provides the enhanced NLP processor with optional AI support
/// throughout the application using Riverpod.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/settings.dart';
import '../services/nlp/enhanced_nlp_processor.dart';
import '../services/nlp/gemini_api_key_service.dart';
import 'settings_provider.dart';

/// Provider for the enhanced NLP processor
final enhancedNLPProvider = Provider<EnhancedNaturalLanguageProcessor>((ref) {
  final processor = EnhancedNaturalLanguageProcessor();

  // Initialize AI if API key exists
  _initializeAI(processor, ref);

  // Watch settings for AI toggle changes
  ref.listen<AsyncValue<SettingsModel>>(settingsProvider, (previous, next) {
    next.whenData((settings) {
      processor.useAIParsing = settings.enableAIParsing ?? false;
      debugPrint('NLP Provider: AI parsing ${settings.enableAIParsing == true ? "enabled" : "disabled"}');
    });
  });

  ref.onDispose(() {
    processor.dispose();
  });

  return processor;
});

/// Initialize AI with stored API key
Future<void> _initializeAI(
  EnhancedNaturalLanguageProcessor processor,
  ProviderRef<EnhancedNaturalLanguageProcessor> ref,
) async {
  try {
    final apiKeyService = GeminiApiKeyService();
    final apiKey = await apiKeyService.getApiKey();

    if (apiKey != null && apiKey.isNotEmpty) {
      await processor.initializeAI(apiKey);
      debugPrint('NLP Provider: AI initialized');
    }

    // Set initial AI parsing preference from settings
    final settings = ref.read(settingsProvider).valueOrNull;
    if (settings != null) {
      processor.useAIParsing = settings.enableAIParsing ?? false;
    }
  } catch (e) {
    debugPrint('NLP Provider: Failed to initialize AI: $e');
  }
}

/// Provider to check if AI is available
final isAIAvailableProvider = Provider<bool>((ref) {
  final processor = ref.watch(enhancedNLPProvider);
  return processor.isAIAvailable;
});
