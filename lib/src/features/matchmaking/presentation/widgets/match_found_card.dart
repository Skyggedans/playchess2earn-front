import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/matchmaking_terms.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// "Opponent found" — who you drew, what it costs, and how long you have to say
/// yes.
class MatchFoundCard extends StatelessWidget {
  const MatchFoundCard({
    super.key,
    required this._criteria,
    required this._pairing,
    required this._you,
    required this._isBusy,
    required this._onAccept,
    required this._onDecline,
  });

  final MatchmakingCriteria _criteria;
  final MatchmakingPairing _pairing;
  final User? _you;
  final bool _isBusy;
  final VoidCallback _onAccept;
  final VoidCallback _onDecline;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.matchmaking.found;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: SurfaceCard(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 30),
        child: Column(
          mainAxisSize: .min,
          spacing: 14,
          children: [
            Text(
              l10n.tag.toUpperCase(),
              style: AppText.statusLabel.copyWith(
                color: Palette.green,
                letterSpacing: 1,
              ),
            ),
            _Versus(pairing: _pairing, you: _you),
            MatchmakingTerms(criteria: _criteria),
            _Stakes(pairing: _pairing),
            _Countdown(expiresAt: _pairing.expiresAt, window: _pairing.window),
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: GhostButton(
                    expand: true,
                    onPressed: _isBusy ? null : _onDecline,
                    child: Text(l10n.decline),
                  ),
                ),
                Expanded(
                  child: GoldButton(
                    expand: true,
                    onPressed: _isBusy ? null : _onAccept,
                    child: Row(
                      mainAxisSize: .min,
                      mainAxisAlignment: .center,
                      spacing: 6,
                      children: [
                        Flexible(
                          child: Text(
                            l10n.accept,
                            overflow: .ellipsis,
                            style: AppText.actionStrong,
                          ),
                        ),
                        CoinAmount(
                          amount: formatMoneyNoTrailingZeroes(_pairing.bet),
                          size: 13,
                          color: Palette.onPrimary,
                          style: AppText.actionStrong,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Versus extends StatelessWidget {
  const _Versus({required this._pairing, required this._you});

  final MatchmakingPairing _pairing;
  final User? _you;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: .center,
      crossAxisAlignment: .center,
      spacing: 22,
      children: [
        Flexible(
          child: _Player(
            nickname: _you?.nickname ?? '',
            avatarUrl: _you?.avatarUrl,
            rating: _pairing.yourRating,
            isYou: true,
          ),
        ),
        const Icon(Icons.bolt, size: 22, color: Palette.yellow),
        Flexible(
          child: _Player(
            nickname: _pairing.opponent.nickname,
            avatarUrl: _pairing.opponent.avatarUrl,
            rating: _pairing.opponentRating,
            isYou: false,
          ),
        ),
      ],
    );
  }
}

class _Player extends StatelessWidget {
  const _Player({
    required this._nickname,
    required this._avatarUrl,
    required this._rating,
    required this._isYou,
  });

  final String _nickname;
  final String? _avatarUrl;
  final int _rating;
  final bool _isYou;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      spacing: 7,
      children: [
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: .circle,
            border: Border.all(
              color: _isYou ? Palette.yellow : Colors.transparent,
              width: 2,
            ),
          ),
          child: UserAvatar(
            avatarUrl: _avatarUrl,
            nickname: _nickname,
            size: 50,
          ),
        ),
        Text(
          _nickname,
          maxLines: 1,
          overflow: .ellipsis,
          style: AppText.captionStrong.copyWith(fontSize: 14),
        ),
        Pill(child: Text('$_rating')),
      ],
    );
  }
}

class _Stakes extends StatelessWidget {
  const _Stakes({required this._pairing});

  final MatchmakingPairing _pairing;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.matchmaking.found;

    return Wrap(
      alignment: .center,
      crossAxisAlignment: .center,
      spacing: 6,
      children: [
        Text(l10n.bothStake, style: AppText.captionMedium),
        CoinAmount(
          amount: formatMoneyNoTrailingZeroes(_pairing.bet),
          size: 14,
          style: AppText.captionStrong.copyWith(color: Palette.yellow),
        ),
        Text('· ${l10n.winnerTakes}', style: AppText.captionMedium),
        CoinAmount(
          amount: formatMoneyNoTrailingZeroes(_pairing.payout),
          size: 14,
          style: AppText.captionStrong.copyWith(color: Palette.yellow),
        ),
        // Only the opponent's half is worth saying: your own is the phase the
        // card is in, and repeating it back would tell you nothing.
        if (_pairing.opponentAccepted)
          Text(
            l10n.opponentAccepted(nickname: _pairing.opponent.nickname),
            style: AppText.captionStrong.copyWith(color: Palette.green),
          ),
      ],
    );
  }
}

/// The draining bar and "auto-declines in 0:08".
///
/// Driven off the server's deadline rather than a local duration, so both
/// players watch the same instant approach even if one of them got the offer a
/// beat later.
class _Countdown extends HookWidget {
  const _Countdown({required this._expiresAt, this._window});

  final DateTime _expiresAt;
  final Duration? _window;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.matchmaking.found;
    final now = useState(DateTime.now());

    useEffect(() {
      final ticker = Stream<void>.periodic(
        const Duration(milliseconds: 100),
      ).listen((_) => now.value = DateTime.now());

      return ticker.cancel;
    }, const []);

    final remaining = _expiresAt.difference(now.value);
    final seconds = remaining.inMilliseconds / 1000;
    final window = _window;
    final total = window == null
        ? _fallbackSeconds
        : window.inMilliseconds / 1000;

    final progress = (seconds / total).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 6,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: Palette.navyPanel,
            valueColor: const AlwaysStoppedAnimation(Palette.yellow),
          ),
        ),
        Text(
          l10n.expiresIn(time: _format(remaining)),
          style: AppText.captionFaint,
          textAlign: .center,
        ),
      ],
    );
  }

  /// The window the server allows, when it says so. Only the bar's full width
  /// depends on it — the text always shows the real remaining time — but a bar
  /// that empties over the wrong span is still a bar that lies about the pace.
  /// The fallback is what the two sides used to agree on by coincidence.
  static const double _fallbackSeconds = 8;

  String _format(Duration remaining) {
    final seconds = remaining.isNegative ? 0 : remaining.inSeconds;

    return '0:${seconds.toString().padLeft(2, '0')}';
  }
}
