import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/recent_game.dart';

/// Draws one row of a game.
///
/// [onToggle] is set only on the row a match folds into, and flips whether its
/// rounds show; [isRound] marks a round drawn under that row.
typedef GameRowBuilder =
    Widget Function(
      RecentGame game, {
      required bool isExpanded,
      required VoidCallback? onToggle,
      required bool isRound,
    });

/// One entry of a games table (EG-814): a game as its row, or a match as the
/// one row its rounds fold into — collapsed until asked, then with every round
/// under it, each opening the game on that round.
class GameEntryGroup extends HookWidget {
  const GameEntryGroup({super.key, required this.entry, required this.row});

  final GameEntry entry;
  final GameRowBuilder row;

  @override
  Widget build(BuildContext context) {
    final isExpanded = useState(false);

    if (entry.rounds.length < 2) {
      return row(entry.row, isExpanded: false, onToggle: null, isRound: false);
    }

    void toggle() => isExpanded.value = !isExpanded.value;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        row(
          entry.row,
          isExpanded: isExpanded.value,
          onToggle: toggle,
          isRound: false,
        ),
        if (isExpanded.value)
          ...entry.rounds.map(
            (round) =>
                row(round, isExpanded: false, onToggle: null, isRound: true),
          ),
      ],
    );
  }
}
