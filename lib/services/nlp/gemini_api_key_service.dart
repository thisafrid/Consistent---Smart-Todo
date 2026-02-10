/// Gemini API Key Service
///
/// Securely stores and retrieves the Gemini API key.
/// 
/// Supports two methods (in order of priority):
/// 1. Environment variable (via --dart-define=API_KEY=your_key)
/// 2. Secure storage (user-entered in settings)
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Service for secure API key management
class GeminiApiKeyService {
  static const String _apiKeyStorageKey = 'gemini_api_key';
  
  /// Environment variable API key (set via --dart-define=API_KEY=xxx)
  /// Usage: flutter run --dart-define=API_KEY=AIzaXXXXXXXX
  static const String _envApiKey = String.fromEnvironment('API_KEY');
  
  final FlutterSecureStorage _secureStorage;

  // Singleton
  static final GeminiApiKeyService _instance = GeminiApiKeyService._internal();
  factory GeminiApiKeyService() => _instance;
  
  GeminiApiKeyService._internal()
      : _secureStorage = const FlutterSecureStorage(
          aOptions: AndroidOptions(
            encryptedSharedPreferences: true,
          ),
          iOptions: IOSOptions(
            accessibility: KeychainAccessibility.first_unlock,
          ),
        );

  /// Check if API key is available from environment variable
  bool get hasEnvApiKey => _envApiKey.isNotEmpty;

  /// Save API key securely (for user-entered keys)
  Future<void> saveApiKey(String apiKey) async {
    try {
      await _secureStorage.write(
        key: _apiKeyStorageKey,
        value: apiKey,
      );
      debugPrint('GeminiApiKeyService: API key saved');
    } catch (e) {
      debugPrint('GeminiApiKeyService: Failed to save API key: $e');
      rethrow;
    }
  }

  /// Get API key (checks environment first, then secure storage)
  Future<String?> getApiKey() async {
    // 1. Check environment variable first (like TypeScript process.env.API_KEY)
    if (_envApiKey.isNotEmpty) {
      debugPrint('GeminiApiKeyService: Using API key from environment');
      return _envApiKey;
    }
    
    // 2. Fall back to secure storage
    try {
      return await _secureStorage.read(key: _apiKeyStorageKey);
    } catch (e) {
      debugPrint('GeminiApiKeyService: Failed to read API key: $e');
      return null;
    }
  }

  /// Check if API key exists (either env or storage)
  Future<bool> hasApiKey() async {
    if (_envApiKey.isNotEmpty) return true;
    final key = await _secureStorage.read(key: _apiKeyStorageKey);
    return key != null && key.isNotEmpty;
  }

  /// Delete API key from storage (doesn't affect env key)
  Future<void> deleteApiKey() async {
    try {
      await _secureStorage.delete(key: _apiKeyStorageKey);
      debugPrint('GeminiApiKeyService: API key deleted');
    } catch (e) {
      debugPrint('GeminiApiKeyService: Failed to delete API key: $e');
    }
  }

  /// Get masked API key for display
  Future<String> getMaskedApiKey() async {
    final key = await getApiKey();
    if (key == null || key.length < 8) return 'Not configured';
    
    final source = hasEnvApiKey ? ' (env)' : '';
    return '${key.substring(0, 4)}••••${key.substring(key.length - 4)}$source';
  }
}
