import 'package:flutter/material.dart';
import 'package:playchess2earn/src/features/create_game/integration/widgets.dart';
import 'package:playchess2earn/src/features/lobby/integration/widgets.dart';

/// The create-game form beside the lobby board — side by side, or stacked into
/// one column when stacked.
class LobbyBlock extends StatelessWidget {
  const LobbyBlock({
    super.key,
    required this._balance,
    required this._stacked,
    required this._onAddFunds,
  });

  final double _balance;
  final bool _stacked;
  final ValueChanged<double?> _onAddFunds;

  @override
  Widget build(BuildContext context) {
    final form = CreateGameForm(balance: _balance, onAddFunds: _onAddFunds);
    final lobby = LobbyBoard(balance: _balance, onAddFunds: _onAddFunds);

    if (_stacked) {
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
