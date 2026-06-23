import 'package:playchess2earn/src/features/user/data/models/profile_game.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';

/// Maps a wire [ProfileGameModel] to the domain [ProfileGame].
ProfileGame profileGameModelToEntity(ProfileGameModel model) {
  return ProfileGame(
    id: model.id,
    variant: model.variant,
    timeBase: model.timeBase,
    timeIncrement: model.timeIncrement,
    opponentNickname: model.opponentNickname,
    opponentRating: model.opponentRating,
    isWhite: model.white,
    result: _result(model.result),
    ratingDelta: model.ratingDelta,
    stake: model.stake,
    money: model.money,
    playedAt: DateTime.fromMillisecondsSinceEpoch(model.playedAt),
  );
}

ProfileGameResult _result(String raw) => switch (raw) {
  'WIN' => .win,
  'LOSS' => .loss,
  _ => .draw,
};
