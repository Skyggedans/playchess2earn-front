import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/mini_tile_state.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/opponent_camera_note.dart';

final _t = AppLocale.en.buildSync().recording.videoPanel;

void main() {
  test('an opponent with camera and microphone off hid both', () {
    expect(
      opponentMediaNoteOf(
        state: .cameraOff,
        media: (
          isCameraOn: false,
          isMicOn: false,
          isSpeaking: false,
          isScreenOn: false,
          isPrivate: false,
        ),
      ),
      OpponentMediaNote.hidCameraAndMic,
    );
  });

  test('an opponent who only turned the camera off is still heard', () {
    expect(
      opponentMediaNoteOf(
        state: .cameraOff,
        media: (
          isCameraOn: false,
          isMicOn: true,
          isSpeaking: false,
          isScreenOn: false,
          isPrivate: false,
        ),
      ),
      OpponentMediaNote.cameraOff,
    );
  });

  test('nothing to say while the feed is live, joining or hidden here', () {
    for (final state in [
      MiniTileState.live,
      MiniTileState.connecting,
      MiniTileState.hiddenByMe,
      MiniTileState.unavailable,
      MiniTileState.keptPrivate,
    ]) {
      expect(opponentMediaNoteOf(state: state), isNull, reason: '$state');
    }
  });

  testWidgets('the note names the opponent and what is lost', (tester) async {
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: const Scaffold(
            body: OpponentCameraNoteView(
              nickname: 'qwerty56',
              note: .hidCameraAndMic,
            ),
          ),
        ),
      ),
    );

    expect(
      find.text(_t.opponentHidCameraAndMic(nickname: 'qwerty56')),
      findsOneWidget,
    );
    expect(find.text(_t.cantSeeOrHearThem), findsOneWidget);
  });
}
