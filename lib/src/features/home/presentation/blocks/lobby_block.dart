import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/src/features/create_game/integration/widgets.dart';
import 'package:playchess2earn/src/features/lobby/integration/widgets.dart';

/// The create-game form beside the lobby board — side by side, or stacked into
/// one column when stacked.
///
/// Stacked, the rail is capped and centred rather than run edge to edge:
/// `.hp-rail{max-width:620;margin:0 auto}` at `≤980`. The mockup lifts the cap
/// again at `≤860` (`.hp-rail{max-width:none}`), where the column is already
/// pinned to 680 — so it bites only in the 861–980 band, which is exactly where
/// a full-width form would look adrift. Below that the form takes the column.
class LobbyBlock extends StatelessWidget {
  const LobbyBlock({
    super.key,
    required this._railKey,
    required this._lobbyKey,
    required this._balance,
    required this._stacked,
    required this._onAddFunds,
    this._onRetryBalance,
    required this._onHowItWorks,
    required this._onCreateGame,
  });

  final GlobalKey _railKey;
  final GlobalKey _lobbyKey;

  /// Null until the wallet has answered.
  final double? _balance;
  final bool _stacked;
  final ValueChanged<double?> _onAddFunds;

  /// Reads the balance again; non-null only when the last read failed.
  final VoidCallback? _onRetryBalance;
  final VoidCallback _onHowItWorks;

  /// Brings the form into view — the empty lobby's way to post the first game.
  final VoidCallback _onCreateGame;

  @override
  Widget build(BuildContext context) {
    final form = KeyedSubtree(
      key: _railKey,
      child: CreateGameForm(
        balance: _balance,
        onAddFunds: _onAddFunds,
        onRetryBalance: _onRetryBalance,
        onHowItWorks: _onHowItWorks,
      ),
    );

    final lobby = KeyedSubtree(
      key: _lobbyKey,
      child: LobbyBoard(
        balance: _balance,
        onAddFunds: _onAddFunds,
        onRetryBalance: _onRetryBalance,
        onCreateGame: _onCreateGame,
      ),
    );

    if (_stacked) {
      // The rail cap is a page-tier rule, so it reads the window: the column it
      // would cap is itself window-derived.
      final isCapped = MediaQuery.sizeOf(context).width > Breakpoints.tablet;

      return Column(
        crossAxisAlignment: .stretch,
        children: [
          if (isCapped)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: form,
              ),
            )
          else
            form,
          const SizedBox(height: 22),
          lobby,
        ],
      );
    }

    // `.hp-rail { position: sticky; top: 84px }` (`design/homepage.css:18`) is
    // deliberately not ported. Flutter has no sticky in a plain scroll view:
    // the rail would need a slot as tall as the row, which means wrapping the
    // whole lobby in an `IntrinsicHeight` and paying an extra layout pass over
    // every row on every frame. A nicety is not worth that; it wants the page
    // rebuilt on slivers, which is its own change.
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
