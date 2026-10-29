// Public recording widgets exposed for cross-feature composition.
// Consumers: game (the in-game video block on the game page feeds this view
// from the live game state; the compact info bar shows the tiles and notes),
// and the shell (the notice that says why a Full table was withdrawn). The
// game page's capture-lapse banner carries Share again.
export 'package:playchess2earn/src/features/recording/presentation/widgets/capture_withdrawn_notice.dart';
export 'package:playchess2earn/src/features/recording/presentation/widgets/rec_mode_chip.dart';
export 'package:playchess2earn/src/features/recording/presentation/widgets/recording_mini_tile.dart';
export 'package:playchess2earn/src/features/recording/presentation/widgets/recording_video_view.dart';
export 'package:playchess2earn/src/features/recording/presentation/widgets/restore_capture_button.dart';
export 'package:playchess2earn/src/features/recording/presentation/widgets/video_hidden_note.dart';
export 'package:playchess2earn/src/features/recording/presentation/widgets/opponent_camera_note.dart'
    show OpponentCameraNote;
export 'package:playchess2earn/src/features/recording/presentation/widgets/voice_note.dart';
