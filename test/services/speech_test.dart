import 'package:flutter_test/flutter_test.dart';

import 'package:todo/services/speech/speech_models.dart';
import 'package:todo/services/speech/speech_audio_meter.dart';
import 'package:todo/services/speech/speech_cache.dart';
import 'package:todo/services/speech/speech_service.dart';
import 'package:todo/services/speech/speech_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SpeechError', () {
    test('creates error from type with default message', () {
      final error = SpeechError.fromType(SpeechErrorType.noSpeechDetected);

      expect(error.type, SpeechErrorType.noSpeechDetected);
      expect(error.message, contains("didn't catch"));
      expect(error.canRetry, true);
    });

    test('permission errors cannot retry', () {
      final error = SpeechError.fromType(SpeechErrorType.microphonePermissionDenied);

      expect(error.canRetry, false);
    });

    test('network error can retry', () {
      final error = SpeechError.fromType(SpeechErrorType.networkError);

      expect(error.canRetry, true);
      expect(error.message, contains('Network'));
    });

    test('includes technical details', () {
      final error = SpeechError.fromType(
        SpeechErrorType.unknown,
        'Detailed error info',
      );

      expect(error.technicalDetails, 'Detailed error info');
    });
  });

  group('SpeechResult', () {
    test('creates empty result', () {
      final result = SpeechResult.empty();

      expect(result.transcription, '');
      expect(result.confidence, 0);
      expect(result.isEmpty, true);
    });

    test('creates interim result', () {
      final result = SpeechResult.interim('hello');

      expect(result.transcription, 'hello');
      expect(result.isFinal, false);
      expect(result.isEmpty, false);
    });

    test('requiresConfirmation is true for low confidence', () {
      final result = SpeechResult(
        transcription: 'test',
        confidence: 0.6,
      );

      expect(result.requiresConfirmation, true);
    });

    test('requiresConfirmation is false for high confidence', () {
      final result = SpeechResult(
        transcription: 'test',
        confidence: 0.85,
      );

      expect(result.requiresConfirmation, false);
    });

    test('isUnreliable is true for very low confidence', () {
      final result = SpeechResult(
        transcription: 'test',
        confidence: 0.4,
      );

      expect(result.isUnreliable, true);
    });

    test('confidenceDescription returns appropriate string', () {
      expect(
        SpeechResult(transcription: 'a', confidence: 0.95).confidenceDescription,
        'High confidence',
      );
      expect(
        SpeechResult(transcription: 'a', confidence: 0.75).confidenceDescription,
        'Good confidence',
      );
      expect(
        SpeechResult(transcription: 'a', confidence: 0.55).confidenceDescription,
        contains('verify'),
      );
    });

    test('copyWith preserves fields', () {
      final original = SpeechResult(
        transcription: 'hello',
        confidence: 0.9,
        isFinal: true,
      );

      final copied = original.copyWith(transcription: 'world');

      expect(copied.transcription, 'world');
      expect(copied.confidence, 0.9);
      expect(copied.isFinal, true);
    });
  });

  group('SpeechLocale', () {
    test('provides common locales', () {
      expect(SpeechLocale.englishUS.displayName, 'English (US)');
      expect(SpeechLocale.hindi.displayName, 'Hindi');
    });

    test('supported contains all common locales', () {
      expect(SpeechLocale.supported, contains(SpeechLocale.englishUS));
      expect(SpeechLocale.supported, contains(SpeechLocale.hindi));
    });

    test('fromLanguageCode finds locale', () {
      final locale = SpeechLocale.fromLanguageCode('en');

      expect(locale, isNotNull);
      expect(locale!.locale.languageCode, 'en');
    });

    test('fromLanguageCode returns null for unknown', () {
      final locale = SpeechLocale.fromLanguageCode('xx');

      expect(locale, isNull);
    });
  });

  group('SpeechConfig', () {
    test('defaults are sensible', () {
      const config = SpeechConfig.defaults;

      expect(config.locale, SpeechLocale.englishUS);
      expect(config.showPartialResults, true);
      expect(config.maxDuration.inSeconds, 60);
      expect(config.preferOffline, true);
    });

    test('copyWith updates fields', () {
      const config = SpeechConfig.defaults;
      final updated = config.copyWith(locale: SpeechLocale.hindi);

      expect(updated.locale, SpeechLocale.hindi);
      expect(updated.showPartialResults, true);
    });
  });

  group('AudioLevel', () {
    test('creates level with current timestamp', () {
      final level = AudioLevel.now(0.5);

      expect(level.level, 0.5);
      expect(level.timestamp, isNotNull);
    });

    test('clamps level to 0-1 range', () {
      final high = AudioLevel.now(1.5);
      final low = AudioLevel.now(-0.5);

      expect(high.level, 1.0);
      expect(low.level, 0.0);
    });

    test('silent creates zero level', () {
      final silent = AudioLevel.silent;

      expect(silent.level, 0);
    });
  });

  group('SpeechAudioMeter', () {
    late SpeechAudioMeter meter;

    setUp(() {
      meter = SpeechAudioMeter();
    });

    tearDown(() {
      meter.dispose();
    });

    test('starts inactive', () {
      expect(meter.isActive, false);
    });

    test('start activates the meter', () {
      meter.start();

      expect(meter.isActive, true);
    });

    test('stop deactivates the meter', () {
      meter.start();
      meter.stop();

      expect(meter.isActive, false);
    });

    test('emits level updates through stream', () async {
      meter.start();

      final levels = <double>[];
      final subscription = meter.levelStream.listen((level) {
        levels.add(level.level);
      });

      meter.updateLevel(0.5);
      meter.updateLevel(0.8);

      await Future.delayed(const Duration(milliseconds: 50));
      subscription.cancel();

      expect(levels.length, greaterThanOrEqualTo(2));
    });

    test('dbToLevel converts correctly', () {
      expect(SpeechAudioMeter.dbToLevel(0), 1.0);
      expect(SpeechAudioMeter.dbToLevel(-60), 0.0);
      expect(SpeechAudioMeter.dbToLevel(-30), closeTo(0.5, 0.01));
    });
  });

  group('AudioLevelVisualization Extension', () {
    test('toBars converts to bar count', () {
      expect(0.5.toBars(maxBars: 10), 5);
      expect(1.0.toBars(maxBars: 10), 10);
      expect(0.0.toBars(maxBars: 10), 0);
    });

    test('toVisualBars creates visual string', () {
      final bars = 0.5.toVisualBars(maxBars: 10);

      expect(bars.length, 10);
      expect(bars.contains('█'), true);
      expect(bars.contains('░'), true);
    });
  });

  group('SpeechCache', () {
    late SpeechCache cache;

    setUp(() {
      cache = SpeechCache(maxEntries: 3);
    });

    test('starts empty', () {
      expect(cache.isEmpty, true);
      expect(cache.length, 0);
    });

    test('stores and retrieves results', () {
      final result = SpeechResult(transcription: 'hello', confidence: 0.9);
      cache.put('session1', result);

      expect(cache.get('session1')?.transcription, 'hello');
    });

    test('returns null for unknown session', () {
      expect(cache.get('unknown'), isNull);
    });

    test('lastResult returns most recent', () {
      cache.put('s1', SpeechResult(transcription: 'first', confidence: 0.9));
      cache.put('s2', SpeechResult(transcription: 'second', confidence: 0.9));

      expect(cache.lastResult?.transcription, 'second');
    });

    test('respects maxEntries limit', () {
      cache.put('s1', SpeechResult(transcription: 'one', confidence: 0.9));
      cache.put('s2', SpeechResult(transcription: 'two', confidence: 0.9));
      cache.put('s3', SpeechResult(transcription: 'three', confidence: 0.9));
      cache.put('s4', SpeechResult(transcription: 'four', confidence: 0.9));

      expect(cache.length, 3);
      expect(cache.get('s1'), isNull); // Oldest removed
      expect(cache.get('s4'), isNotNull);
    });

    test('clear removes all entries', () {
      cache.put('s1', SpeechResult(transcription: 'test', confidence: 0.9));
      cache.clear();

      expect(cache.isEmpty, true);
    });

    test('generateSessionId creates unique IDs', () async {
      final id1 = SpeechCache.generateSessionId();
      await Future.delayed(const Duration(milliseconds: 2));
      final id2 = SpeechCache.generateSessionId();

      expect(id1, isNot(equals(id2)));
    });
  });

  group('SpeechProviderState', () {
    test('defaults to idle state', () {
      const state = SpeechProviderState();

      expect(state.state, SpeechState.idle);
      expect(state.isListening, false);
      expect(state.canStart, true);
    });

    test('statusMessage reflects state', () {
      const idle = SpeechProviderState(state: SpeechState.idle);
      const listening = SpeechProviderState(state: SpeechState.listening);
      const processing = SpeechProviderState(state: SpeechState.processing);

      expect(idle.statusMessage, 'Tap to speak');
      expect(listening.statusMessage, 'Listening...');
      expect(processing.statusMessage, 'Processing...');
    });

    test('hasError when state is error with error object', () {
      const noError = SpeechProviderState(state: SpeechState.error);
      final withError = SpeechProviderState(
        state: SpeechState.error,
        error: SpeechError.fromType(SpeechErrorType.networkError),
      );

      expect(noError.hasError, false);
      expect(withError.hasError, true);
    });

    test('canStart is true for idle, success, error states', () {
      const idle = SpeechProviderState(state: SpeechState.idle);
      const success = SpeechProviderState(state: SpeechState.success);
      const error = SpeechProviderState(state: SpeechState.error);
      const listening = SpeechProviderState(state: SpeechState.listening);

      expect(idle.canStart, true);
      expect(success.canStart, true);
      expect(error.canStart, true);
      expect(listening.canStart, false);
    });

    test('reset returns to initial state with config preserved', () {
      final state = SpeechProviderState(
        state: SpeechState.success,
        result: SpeechResult(transcription: 'test', confidence: 0.9),
        config: SpeechConfig.defaults.copyWith(locale: SpeechLocale.hindi),
      );

      final reset = state.reset();

      expect(reset.state, SpeechState.idle);
      expect(reset.result, isNull);
      expect(reset.config.locale, SpeechLocale.hindi);
    });
  });

  group('SpeechService', () {
    late SpeechService service;

    setUp(() {
      service = createSpeechService();
    });

    tearDown(() {
      service.dispose();
    });

    test('starts in idle state', () {
      expect(service.state, SpeechState.idle);
    });

    test('default config is set', () {
      expect(service.config.locale, SpeechLocale.englishUS);
    });

    test('updateConfig changes configuration', () {
      service.updateConfig(SpeechConfig.defaults.copyWith(
        locale: SpeechLocale.hindi,
      ));

      expect(service.config.locale, SpeechLocale.hindi);
    });

    test('getAvailableLocales returns supported locales', () async {
      final locales = await service.getAvailableLocales();

      expect(locales, isNotEmpty);
      expect(locales.any((l) => l.locale.languageCode == 'en'), true);
    });
  });

  group('SpeechNotifier', () {
    late SpeechNotifier notifier;

    setUp(() {
      notifier = createSpeechNotifier();
    });

    tearDown(() {
      notifier.dispose();
    });

    test('initial state is idle', () {
      // Initial state before async init
      expect(notifier.state.state, SpeechState.idle);
    });

    test('clearError resets error state', () {
      notifier.clearError();

      expect(notifier.state.hasError, false);
      expect(notifier.state.state, SpeechState.idle);
    });

    test('setLocale updates configuration', () {
      notifier.setLocale(SpeechLocale.hindi);

      expect(notifier.state.config.locale, SpeechLocale.hindi);
    });

    test('reset returns to idle state', () {
      notifier.reset();

      expect(notifier.state.state, SpeechState.idle);
      expect(notifier.state.result, isNull);
    });
  });
}
