// Public game widgets exposed for cross-feature composition.
// Consumers: lobby (game-config controls/icons used in the create-game flow),
// running_games (game previews/bet display), home (live preview boards) and
// matchmaking (the terms line on the pre-game cards). Every board preview —
// running_games, watch, tournaments, maintenance — wraps its board in
// BoardWithHands, which adds a crazyhouse board's hands.
export 'package:playchess2earn/src/features/game/presentation/widgets/board_with_hands.dart';
export 'package:playchess2earn/src/features/game/presentation/widgets/common/game_bet.dart';
export 'package:playchess2earn/src/features/game/presentation/widgets/common/game_side_button_bar.dart';
export 'package:playchess2earn/src/features/game/presentation/widgets/common/game_tag.dart';
export 'package:playchess2earn/src/features/game/presentation/widgets/common/game_times_short.dart';
export 'package:playchess2earn/src/features/game/presentation/widgets/common/game_type_button_bar.dart';
export 'package:playchess2earn/src/features/game/presentation/widgets/common/game_variant_text.dart';
export 'package:playchess2earn/src/features/game/presentation/widgets/game.dart';
export 'package:playchess2earn/src/features/game/presentation/widgets/icons/game_speed_icon.dart';
export 'package:playchess2earn/src/features/game/presentation/widgets/icons/game_time_limit_icon.dart';
export 'package:playchess2earn/src/features/game/presentation/widgets/icons/game_variant_icon.dart';
export 'package:playchess2earn/src/features/game/presentation/widgets/raw_board.dart';
