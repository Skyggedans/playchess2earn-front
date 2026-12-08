/// The native half of the speech bridge, selected by a conditional import
/// (`if (dart.library.js_interop)`) the way `core/support/support_chat_bridge.dart`
/// is. An app binary has no speech yet, so the voice controls stay hidden.
library;

import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/core/speech/speech.dart';

/// The bridge for this platform.
SpeechBridge createSpeechBridge() => const _NoSpeech();

class _NoSpeech implements SpeechBridge {
  const _NoSpeech();

  @override
  bool get canListen => false;

  @override
  bool get canSpeak => false;

  @override
  Future<String?> listen({
    required String lang,
    required ValueChanged<String> onHeard,
  }) async => null;

  @override
  void stopListening() {}

  @override
  Future<void> speak(String text, {required String lang}) async {}

  @override
  void stopSpeaking() {}
}
