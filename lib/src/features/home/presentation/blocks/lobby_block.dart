import 'package:flutter/material.dart';
import 'package:playchess2earn/src/features/create_game/integration/widgets.dart';
import 'package:playchess2earn/src/features/lobby/integration/widgets.dart';

/// The create-game form beside the lobby board — side by side, or stacked into
/// one column when [stacked].
class LobbyBlock extends StatelessWidget {
  const LobbyBlock({
    super.key,
    required this.balance,
    required this.stacked,
    required this.onAddFunds,
  });

  final double balance;
  final bool stacked;
  final VoidCallback onAddFunds;

  @override
  Widget build(BuildContext context) {
    final form = CreateGameForm(balance: balance, onAddFunds: onAddFunds);
    final lobby = LobbyBoard(balance: balance);

    if (stacked) {
      return Column(
        crossAxisAlignment: .stretch,
        children: [form, const SizedBox(height: 22), lobby],
      );
    }

    return Row(
      crossAxisAlignment: .start,
      children: [
        SizedBox(width: 360, child: form),
        const SizedBox(width: 22),
        Expanded(child: lobby),
      ],
    );
  }
}
