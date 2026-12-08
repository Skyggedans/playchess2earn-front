import 'package:flutter/foundation.dart';

/// Speech on this platform (EG-897): hearing what the player says and saying
/// text aloud. On the web it is the browser's own Web Speech API; elsewhere
/// there is none yet, and both halves report themselves absent.
abstract interface class SpeechBridge {
  /// The platform can turn the player's speech into text.
  bool get canListen;

  /// The platform can read text aloud.
  bool get canSpeak;

  /// Listens for one utterance in [lang], a bare app language code (`en`,
  /// `pt`), calling [onHeard] with the words as far as they are heard.
  ///
  /// Completes with what was said once the player stops, or null when
  /// nothing was heard or [stopListening] cut it short with nothing said.
  /// Throws [SpeechDeniedException] when the microphone is not allowed.
  Future<String?> listen({
    required String lang,
    required ValueChanged<String> onHeard,
  });

  /// Stops listening; the [listen] in flight completes with what it has.
  void stopListening();

  /// Reads [text] aloud in [lang]; completes once it has been read or
  /// [stopSpeaking] stopped it.
  Future<void> speak(String text, {required String lang});

  /// Stops whatever is being read.
  void stopSpeaking();
}

/// The microphone is blocked for this site.
class SpeechDeniedException implements Exception {
  const SpeechDeniedException();
}

/// The BCP 47 tag the speech engines want for a bare app language code: a
/// bare `pt` or `zh` gets an engine's guess, which is often not the one the
/// player speaks.
String speechLocale(String code) => switch (code) {
  'en' => 'en-US',
  'ru' => 'ru-RU',
  'zh' => 'zh-CN',
  'es' => 'es-ES',
  'ar' => 'ar-SA',
  'pt' => 'pt-BR',
  'id' => 'id-ID',
  'fr' => 'fr-FR',
  'ja' => 'ja-JP',
  'de' => 'de-DE',
  _ => code,
};
