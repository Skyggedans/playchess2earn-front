import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/boost_flash.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_cells.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_rating_closed.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

/// How much room the name line needs before the reputation pill earns its
/// place. Below it the badge, the rating and the pill together outgrow the line
/// even with the nickname ellipsised away — which is also what the mockup does,
/// dropping `.lt-fp` outright at ≤860 (`design/homepage.css:678`).
const _reputationNeeds = 190.0;

/// `@media (max-width:860px)` reflow — rank | player | action on top, a packed
/// meta row (mode · awaiting · stake) below. Video is dropped; reputation rides
/// along with the nickname instead of taking a column of its own.
class LobbyGameCard extends StatelessWidget {
  const LobbyGameCard({
    super.key,
    required this._game,
    required this._now,
    required this._onJoin,
    required this._onBoost,
    required this._boostingId,
    this._hasRisen = false,
  });

  final LobbyRow _game;
  final DateTime _now;
  final ValueChanged<LobbyRow> _onJoin;
  final ValueChanged<String> _onBoost;

  /// The game whose boost panel is open, if any.
  final String? _boostingId;
  final bool _hasRisen;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(13, 13, 16, 13),
      decoration: BoxDecoration(
        color: _game.mine ? Palette.yellowFill08 : Palette.navy3,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        border: BorderDirectional(
          start: _game.mine
              ? const BorderSide(color: Palette.yellow, width: 3)
              : BorderSide.none,
        ),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 24,
                child: Row(
                  mainAxisSize: .min,
                  children: [
                    if (_hasRisen) const BoostRiseMark(),
                    Flexible(
                      child: Text(
                        '${_game.position}',
                        overflow: .clip,
                        style: AppText.display.copyWith(
                          fontSize: 16,
                          color: _game.mine ? Palette.yellow : Palette.inkDim,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              PlayerAvatar(
                name: _game.name,
                isOnline: _game.isOnline,
                size: 30,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisSize: .min,
                  children: [
                    // Badge, rating and reputation are all fixed width, so
                    // once the name has shrunk to nothing they are what runs
                    // past the card — 5.5px of it on a 390 phone, which the
                    // app's global scale hands the layout as 325 logical.
                    // The reputation pill yields, exactly as the dense live
                    // card drops it for the same reason.
                    LayoutBuilder(
                      builder: (context, c) => Row(
                        children: [
                          if (_game.title case final title?) ...[
                            TitleBadge(title),
                            const SizedBox(width: 6),
                          ],
                          if (_game.backerBadgeLabel case final backer?) ...[
                            BackerBadge(
                              label: backer,
                              icon: _game.backerBadgeIcon,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: ProfileLink(
                              nickname: _game.name,
                              child: Text(
                                _game.name,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.bodyStrong,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Pill(child: Text('${_game.rating}')),
                          if (c.maxWidth >= _reputationNeeds) ...[
                            const SizedBox(width: 6),
                            ReputationPill(
                              reputation: _game.reputation,
                              isDense: true,
                            ),
                          ],
                        ],
                      ),
                    ),
                    PresenceLine(
                      isOnline: _game.isOnline,
                      lastSeen: _game.lastSeen,
                      now: _now,
                      isPromoted: _game.isPromoted,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _game.mine
                  ? BoostButton(
                      isOpen: _boostingId == _game.id,
                      onTap: () => _onBoost(_game.id),
                      isDense: true,
                    )
                  : switch (LobbyRatingClosed.labelOf(context, _game.id)) {
                      final range? => RatingClosedPill(label: range),
                      null => JoinButton(
                        key: E2eKeys.lobbyJoin(_game.name),
                        onTap: () => _onJoin(_game),
                      ),
                    },
            ],
          ),
          const SizedBox(height: 9),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 24),
            child: Wrap(
              spacing: 14,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ModeCell(mode: _game.mode, tc: _game.tc),
                WaitCell(wait: _game.wait),
                CoinAmount(
                  amount: _game.stake,
                  size: 13,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
