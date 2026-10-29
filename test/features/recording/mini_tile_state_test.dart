import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/player_media.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/mini_tile_state.dart';

const PlayerMedia _cameraOn = (
  isCameraOn: true,
  isMicOn: true,
  isSpeaking: false,
  isScreenOn: false,
  isPrivate: false,
);

const PlayerMedia _cameraOff = (
  isCameraOn: false,
  isMicOn: false,
  isSpeaking: false,
  isScreenOn: false,
  isPrivate: false,
);

/// A player whose camera is on and who keeps it from spectators, as one of
/// them sees it.
const PlayerMedia _cameraOnPrivate = (
  isCameraOn: true,
  isMicOn: true,
  isSpeaking: false,
  isScreenOn: false,
  isPrivate: true,
);

void main() {
  test('a feed this viewer hid reads as hidden whatever the camera does', () {
    expect(
      miniTileStateOf(
        isHidden: true,
        isConnecting: false,
        hasError: false,
        media: _cameraOn,
      ),
      MiniTileState.hiddenByMe,
    );
  });

  test('a camera that is on is live, even beside a permission error', () {
    // The error is about this viewer's own camera; the opponent's feed can be
    // perfectly fine.
    expect(
      miniTileStateOf(
        isHidden: false,
        isConnecting: false,
        hasError: true,
        media: _cameraOn,
      ),
      MiniTileState.live,
    );
  });

  test('a player in the room with the camera off reads as camera off', () {
    // It used to be one eternal spinner, the same as "still connecting".
    expect(
      miniTileStateOf(
        isHidden: false,
        isConnecting: false,
        hasError: false,
        media: _cameraOff,
      ),
      MiniTileState.cameraOff,
    );
  });

  test('no camera yet while the room is still joining is connecting', () {
    expect(
      miniTileStateOf(
        isHidden: false,
        isConnecting: true,
        hasError: false,
        media: _cameraOff,
      ),
      MiniTileState.connecting,
    );
  });

  test('a player not in the room yet is connecting', () {
    expect(
      miniTileStateOf(isHidden: false, isConnecting: false, hasError: false),
      MiniTileState.connecting,
    );
  });

  test('a room that could not be joined is unavailable, not a spinner', () {
    expect(
      miniTileStateOf(isHidden: false, isConnecting: false, hasError: true),
      MiniTileState.unavailable,
    );
  });

  test('a player who keeps their video private reads so', () {
    // Their camera is on — a spectator just may not subscribe to it — so it
    // must not read as live and spin for a feed that never comes.
    expect(
      miniTileStateOf(
        isHidden: false,
        isConnecting: false,
        hasError: false,
        media: _cameraOnPrivate,
      ),
      MiniTileState.keptPrivate,
    );
  });

  test("the viewer's own Hide still comes first", () {
    expect(
      miniTileStateOf(
        isHidden: true,
        isConnecting: false,
        hasError: false,
        media: _cameraOnPrivate,
      ),
      MiniTileState.hiddenByMe,
    );
  });
}
