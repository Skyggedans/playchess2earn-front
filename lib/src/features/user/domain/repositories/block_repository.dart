import 'package:playchess2earn/src/features/user/domain/entities/block.dart';

/// The signed-in player's block list (EG-734).
abstract interface class BlockRepository {
  /// Everyone the viewer has blocked, newest block first.
  Future<List<BlockedUser>> blocked();

  Future<void> block({required int userId});

  Future<void> unblock({required int userId});
}
