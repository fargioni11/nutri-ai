import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Dictation through the operating system's speech recognizer.
///
/// Only the transcribed text reaches the app; no audio is recorded, stored or
/// sent to our backend. The OS service itself may process audio on-device or
/// on the platform vendor's servers (disclosed in the UI).
abstract interface class SpeechRecognizer {
  /// Asks for microphone/speech permission on first use. `false` when the
  /// permission was denied or the device has no recognizer.
  Future<bool> initialize();

  /// Starts a session. [onResult] receives the full transcript so far;
  /// [onDone] fires once when the session ends (final result, pause, error).
  Future<void> listen({
    required String languageCode,
    required void Function(String text, {required bool isFinal}) onResult,
    required void Function({String? error}) onDone,
  });

  Future<void> stop();
  Future<void> cancel();
}

class OsSpeechRecognizer implements SpeechRecognizer {
  final _speech = SpeechToText();
  void Function({String? error})? _onDone;
  Map<String, String>? _localeByLanguage;

  @override
  Future<bool> initialize() async {
    try {
      // Listeners are registered once by the plugin; forward to the session.
      return await _speech.initialize(
        onError: (SpeechRecognitionError e) => _finish(error: e.errorMsg),
        onStatus: (status) {
          if (status == SpeechToText.doneStatus) _finish();
        },
      );
    } catch (_) {
      return false;
    }
  }

  void _finish({String? error}) {
    final done = _onDone;
    _onDone = null;
    done?.call(error: error);
  }

  /// Picks a device locale for the app language, preferring Argentina for
  /// Spanish; `null` lets the OS use its default.
  Future<String?> _localeFor(String languageCode) async {
    _localeByLanguage ??= {
      for (final l in await _speech.locales())
        l.localeId.replaceAll('-', '_'): l.localeId,
    };
    final ids = _localeByLanguage!;
    final preferred = languageCode == 'es' ? 'es_AR' : 'en_US';
    if (ids.containsKey(preferred)) return ids[preferred];
    for (final entry in ids.entries) {
      if (entry.key.startsWith('${languageCode}_')) return entry.value;
    }
    return null;
  }

  @override
  Future<void> listen({
    required String languageCode,
    required void Function(String text, {required bool isFinal}) onResult,
    required void Function({String? error}) onDone,
  }) async {
    _onDone = onDone;
    await _speech.listen(
      onResult: (SpeechRecognitionResult r) {
        onResult(r.recognizedWords, isFinal: r.finalResult);
        if (r.finalResult) _finish();
      },
      listenOptions: SpeechListenOptions(
        localeId: await _localeFor(languageCode),
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 4),
        partialResults: true,
        cancelOnError: true,
        listenMode: ListenMode.dictation,
      ),
    );
  }

  @override
  Future<void> stop() => _speech.stop();

  @override
  Future<void> cancel() async {
    _onDone = null;
    await _speech.cancel();
  }
}

final speechRecognizerProvider = Provider<SpeechRecognizer>((ref) {
  final recognizer = OsSpeechRecognizer();
  ref.onDispose(recognizer.cancel);
  return recognizer;
});
