import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/entities/spectator.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// The "Spectators" panel — who is watching the game live, mirroring the
/// improved-game mockup: a header with the live count, a short note, then the
/// ranked list of spectators with their ratings and a "live" badge.
class SpectatorsBlock extends ConsumerWidget {
  const SpectatorsBlock({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audience =
        ref.watch(spectatorsFeedProvider(_gameId)).value ??
        const GameAudience();

    final spectators = audience.spectators;

    final currentUserId = ref.watch(currentUserProvider).value?.id;

    return Container(
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(
        color: Palette.navy2,
        border: Border.all(color: Palette.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          _Header(count: audience.viewers),
          if (spectators.isEmpty)
            // The headcount includes guests and this list cannot, so an
            // audience of guests reads as "3 watching" over an empty list.
            // Say which of the two is happening rather than leaving them to
            // contradict each other.
            _Empty(hasGuests: audience.viewers > 0)
          else ...[
            const _Note(),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    ...spectators.toList().mapIndexed(
                      (index, spectator) => _SpectatorRow(
                        rank: index + 1,
                        spectator: spectator,
                        isMe: spectator.userId == currentUserId,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this._count});

  final int _count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          Flexible(
            child: Row(
              spacing: 9,
              children: [
                const Icon(
                  Icons.people_alt_outlined,
                  size: 18,
                  color: Palette.ink,
                ),
                Flexible(
                  child: Text(
                    context.t.game.spectators.title,
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: AppText.bodyStrong,
                  ),
                ),
              ],
            ),
          ),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$_count ',
                  style: AppText.captionStrong.copyWith(color: Palette.ink),
                ),
                TextSpan(
                  text: context.t.game.spectators.watching,
                  style: AppText.captionStrong.copyWith(color: Palette.inkDim),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        crossAxisAlignment: .start,
        spacing: 8,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 5),
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: Palette.green,
              shape: .circle,
              boxShadow: [
                BoxShadow(
                  color: Palette.greenFill16,
                  blurRadius: 3,
                  spreadRadius: 3,
                ),
              ],
            ),
          ),
          Expanded(
            child: Text(
              context.t.game.spectators.note,
              style: AppText.caption.copyWith(
                color: Palette.inkDim,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this._hasGuests});

  /// Whether the headcount above found somebody this list cannot name.
  final bool _hasGuests;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game.spectators;

    return EmptyState.line(
      _hasGuests ? l10n.guestsOnly : l10n.empty,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
    );
  }
}

class _SpectatorRow extends StatelessWidget {
  const _SpectatorRow({
    required this._rank,
    required this._spectator,
    required this._isMe,
  });

  final int _rank;
  final Spectator _spectator;
  final bool _isMe;

  @override
  Widget build(BuildContext context) {
    final name = _isMe
        ? context.t.game.spectators.you(nickname: _spectator.nickname)
        : _spectator.nickname;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: _isMe ? Palette.yellowFill08 : Colors.transparent,
        border: const Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        spacing: 9,
        children: [
          SizedBox(
            width: 16,
            child: Text(
              '$_rank',
              textAlign: .center,
              style: AppText.captionStrong.copyWith(color: Palette.inkFaint),
            ),
          ),
          // `design/game.jsx:162`. A spectator with no picture gets the piece
          // their name picks rather than the one mark everybody shared (EG-733).
          UserAvatar(
            avatarUrl: _spectator.avatarUrl,
            nickname: _spectator.nickname,
            size: 26,
          ),
          // `design/game.jsx:163`: the badge rides right after the name, so
          // the name takes what is left and the badge never ellipsizes.
          Expanded(
            child: Row(
              spacing: 6,
              children: [
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: AppText.captionStrong.copyWith(color: Palette.ink),
                  ),
                ),
                if (_spectator.title case final title?) TitleBadge(title),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(
              color: Palette.yellowFill12,
              border: Border.all(color: Palette.lineStrong),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              '${_spectator.rating}',
              style: AppText.statusLabel.copyWith(
                fontSize: 9.5,
                color: Palette.yellowSoft,
              ),
            ),
          ),
          Row(
            spacing: 3,
            children: [
              const Icon(Icons.videocam, size: 12, color: Palette.green),
              Text(
                context.t.game.spectators.live,
                style: AppText.statusLabel.copyWith(
                  fontSize: 9.5,
                  color: Palette.green,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
