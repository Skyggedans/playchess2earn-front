import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'video_hidden.g.dart';

/// Whether this viewer has hidden the camera feeds of a game on their own
/// screen.
///
/// Local only: recording and publishing keep running, and the opponent still
/// sees and hears this player. A provider rather than widget state, because the
/// Hide button sits in the info bar while the tiles it hides hug the board on a
/// phone — sibling subtrees — and because the responsive layout and each new
/// round of a rematch rebuild those subtrees from scratch.
@riverpod
class VideoHidden extends _$VideoHidden {
  @override
  bool build(String gameId) => false;

  void toggle() => state = !state;

  void hide() => state = true;

  void show() => state = false;
}
