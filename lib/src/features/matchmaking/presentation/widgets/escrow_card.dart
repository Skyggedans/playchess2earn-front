import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/matchmaking_terms.dart';

/// "Stake escrowed" — you confirmed, the opponent has not.
///
/// The copy is explicit that the money has already moved, because it has: this
/// is the one pre-game state where cancelling is a refund rather than just
/// closing a screen.
class EscrowCard extends StatelessWidget {
  const EscrowCard({
    super.key,
    required this._criteria,
    required this._pairing,
    required this._isBusy,
    required this._onCancel,
  });

  final MatchmakingCriteria _criteria;
  final MatchmakingPairing _pairing;
  final bool _isBusy;
  final VoidCallback _onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.matchmaking.escrow;
    final opponent = _pairing.opponent.nickname;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: SurfaceCard(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 30),
        child: Column(
          mainAxisSize: .min,
          spacing: 14,
          children: [
            Row(
              mainAxisSize: .min,
              mainAxisAlignment: .center,
              spacing: 8,
              children: [
                const Icon(
                  Icons.shield_outlined,
                  size: 18,
                  color: Palette.yellow,
                ),
                Text(
                  l10n.title,
                  style: AppText.bodyStrong.copyWith(fontSize: 15),
                ),
              ],
            ),
            CoinAmount(
              amount: formatMoneyNoTrailingZeroes(_pairing.bet),
              size: 26,
              style: AppText.h3.copyWith(fontSize: 34),
            ),
            MatchmakingTerms(criteria: _criteria),
            Text(
              l10n.subtitle(nickname: opponent),
              style: AppText.caption.copyWith(height: 1.5),
              textAlign: .center,
            ),
            _WaitingRow(nickname: opponent),
            GhostButton(
              expand: true,
              onPressed: _isBusy ? null : _onCancel,
              child: Text(l10n.cancel),
            ),
          ],
        ),
      ),
    );
  }
}

class _WaitingRow extends StatelessWidget {
  const _WaitingRow({required this._nickname});

  final String _nickname;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: Palette.navyPanel,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: .center,
        spacing: 9,
        children: [
          const SizedBox(
            width: 13,
            height: 13,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Palette.yellow,
            ),
          ),
          Flexible(
            child: Text(
              context.t.matchmaking.escrow.waiting(nickname: _nickname),
              maxLines: 2,
              overflow: .ellipsis,
              style: AppText.captionStrong.copyWith(color: Palette.yellow),
            ),
          ),
        ],
      ),
    );
  }
}
