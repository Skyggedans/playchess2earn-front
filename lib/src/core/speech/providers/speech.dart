import 'package:playchess2earn/src/core/speech/speech.dart';
import 'package:playchess2earn/src/core/speech/speech_bridge.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/speech/speech_bridge_web.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'speech.g.dart';

/// Speech on this platform, kept for the session: it holds the one
/// recogniser and the voice being read (EG-897).
@Riverpod(keepAlive: true)
SpeechBridge speechBridge(Ref ref) => createSpeechBridge();
