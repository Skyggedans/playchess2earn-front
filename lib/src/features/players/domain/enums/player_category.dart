import 'package:playchess2earn/src/features/game/domain/enums/game_speed.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';

/// A rating-type bar entry — "all", a chess variant, or a speed. [variant] /
/// [speed] drive the shared app icon; [wire] is the value sent to the API (the
/// backend variant/speed name), null for "all".
enum PlayerCategory {
  all(wire: null, variant: null, speed: null),
  classic(wire: 'CLASSIC', variant: GameVariant.classic, speed: null),
  crazyhouse(wire: 'CRAZY_HOUSE', variant: GameVariant.crazyHouse, speed: null),
  chess960(wire: 'CHESS_960', variant: GameVariant.chess960, speed: null),
  bullet(wire: 'BULLET', variant: null, speed: GameSpeed.bullet),
  blitz(wire: 'BLITZ', variant: null, speed: GameSpeed.blitz),
  rapid(wire: 'RAPID', variant: null, speed: GameSpeed.rapid);

  const PlayerCategory({this.wire, this.variant, this.speed});

  final String? wire;
  final GameVariant? variant;
  final GameSpeed? speed;
}
