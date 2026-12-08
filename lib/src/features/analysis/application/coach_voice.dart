import 'package:playchess2earn/src/core/speech/providers/speech.dart';
import 'package:playchess2earn/src/features/analysis/domain/coach_speech.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'coach_voice.g.dart';

/// The coach's voice in a finished game's review (EG-897): which answer is
/// being read aloud — its text as the coach wrote it — or null while none is.
///
/// One voice for the whole review, so starting one answer stops another, and
/// leaving the review — nothing watching any more — stops it too.
@riverpod
class CoachVoice extends _$CoachVoice {
  @override
  String? build() {
    final bridge = ref.watch(speechBridgeProvider);

    ref.onDispose(bridge.stopSpeaking);

    return null;
  }

  /// Reads [answer] aloud in [lang], a bare app language code, cutting off
  /// whatever was being read.
  Future<void> speak(String answer, {required String lang}) async {
    final bridge = ref.read(speechBridgeProvider);

    if (!bridge.canSpeak || answer.trim().isEmpty) return;

    bridge.stopSpeaking();
    state = answer;

    await bridge.speak(speakableCoachText(answer), lang: lang);

    if (ref.mounted && state == answer) state = null;
  }

  /// Stops reading.
  void stop() {
    ref.read(speechBridgeProvider).stopSpeaking();
    state = null;
  }
}
