/// Audio level meter for real-time visualization
///
/// Captures audio levels during speech recording and provides
/// a stream for UI visualization.
library;

import 'dart:async';
import 'dart:math' as math;

import 'speech_models.dart';

/// Provides real-time audio level monitoring
class SpeechAudioMeter {
  final StreamController<AudioLevel> _levelController =
      StreamController<AudioLevel>.broadcast();

  Timer? _simulationTimer;
  double _lastLevel = 0;
  bool _isActive = false;

  /// Stream of audio levels (0.0 to 1.0)
  Stream<AudioLevel> get levelStream => _levelController.stream;

  /// Whether the meter is currently active
  bool get isActive => _isActive;

  /// Start monitoring audio levels
  void start() {
    if (_isActive) return;
    _isActive = true;
    _lastLevel = 0;
    _levelController.add(AudioLevel.now(0));
  }

  /// Stop monitoring audio levels
  void stop() {
    _isActive = false;
    _simulationTimer?.cancel();
    _simulationTimer = null;
    _levelController.add(AudioLevel.now(0));
  }

  /// Update the audio level from external source
  ///
  /// Call this when receiving audio level updates from the
  /// speech_to_text package or audio recorder.
  void updateLevel(double level) {
    if (!_isActive) return;

    // Apply smoothing to avoid jumpy visualization
    final smoothedLevel = _applySmoothing(level);
    _lastLevel = smoothedLevel;
    _levelController.add(AudioLevel.now(smoothedLevel));
  }

  /// Apply exponential smoothing for natural visualization
  double _applySmoothing(double newLevel) {
    const smoothingFactor = 0.3;
    return _lastLevel + (newLevel - _lastLevel) * smoothingFactor;
  }

  /// Start simulated audio levels (for testing/demo)
  void startSimulation() {
    if (_isActive) return;
    _isActive = true;

    final random = math.Random();
    _simulationTimer = Timer.periodic(
      const Duration(milliseconds: 100),
      (_) {
        if (!_isActive) return;

        // Generate realistic-looking audio levels
        double targetLevel;
        if (random.nextDouble() < 0.3) {
          // Occasional silence
          targetLevel = random.nextDouble() * 0.1;
        } else {
          // Normal speech
          targetLevel = 0.3 + random.nextDouble() * 0.5;
        }

        updateLevel(targetLevel);
      },
    );
  }

  /// Calculate average level from recent samples
  double calculateRMS(List<double> samples) {
    if (samples.isEmpty) return 0;

    final sumOfSquares = samples.fold<double>(
      0,
      (sum, sample) => sum + sample * sample,
    );
    return math.sqrt(sumOfSquares / samples.length);
  }

  /// Convert decibels to normalized level (0.0 to 1.0)
  static double dbToLevel(double db) {
    // Typical range: -60 dB (silence) to 0 dB (max)
    const minDb = -60.0;
    const maxDb = 0.0;

    final normalized = (db - minDb) / (maxDb - minDb);
    return normalized.clamp(0.0, 1.0);
  }

  /// Dispose resources
  void dispose() {
    stop();
    _levelController.close();
  }
}

/// Extension to get visual representation of audio level
extension AudioLevelVisualization on double {
  /// Get number of bars to show for this level (out of maxBars)
  int toBars({int maxBars = 10}) {
    return (this * maxBars).round().clamp(0, maxBars);
  }

  /// Get visual string representation
  String toVisualBars({int maxBars = 10, String filledChar = '█', String emptyChar = '░'}) {
    final filled = toBars(maxBars: maxBars);
    final empty = maxBars - filled;
    return filledChar * filled + emptyChar * empty;
  }
}
