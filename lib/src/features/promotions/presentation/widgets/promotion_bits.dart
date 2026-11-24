import 'dart:async';

import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/enums/promotion_enums.dart';
import 'package:playchess2earn/src/features/promotions/presentation/promotion_format.dart';
import 'package:playchess2earn/src/features/settings/integration/board_appearance.dart';

/// A campaign's art, or — with none, or one that will not load — a navy
/// panel with a pawn, so a card never shows a broken image.
class PromotionArt extends ConsumerWidget {
  const PromotionArt({super.key, this._url, this._height = 120});

  final String? _url;
  final double _height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pawn = ref
        .watch(boardAppearanceProvider)
        .pieceAssets[dc.PieceKind.whitePawn]!;

    final placeholder = DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: .topLeft,
          end: .bottomRight,
          colors: [Palette.navy4, Palette.navy2],
        ),
      ),
      child: Center(
        child: Image(image: pawn, height: _height * 0.55),
      ),
    );

    final url = _url;

    return SizedBox(
      height: _height,
      width: double.infinity,
      child: url == null || url.isEmpty
          ? placeholder
          : Image.network(
              url,
              fit: .cover,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}

/// "Ends in 3 days 4 hours", kept current by a minute ticker; "Starts in …"
/// before the period and "Ended" after it.
class PeriodCountdown extends HookWidget {
  const PeriodCountdown({
    super.key,
    required this._startsAt,
    required this._endsAt,
    this._style,
  });

  final DateTime _startsAt;
  final DateTime _endsAt;
  final TextStyle? _style;

  @override
  Widget build(BuildContext context) {
    final now = useState(DateTime.now());

    useEffect(() {
      final timer = Timer.periodic(
        const Duration(minutes: 1),
        (_) => now.value = DateTime.now(),
      );

      return timer.cancel;
    }, const []);

    final t = context.t.promotions.period;

    final text = switch (now.value) {
      final at when at.isBefore(_startsAt) => t.startsIn(
        left: durationLeft(context, _startsAt.difference(at)),
      ),
      final at when at.isBefore(_endsAt) => t.endsIn(
        left: durationLeft(context, _endsAt.difference(at)),
      ),
      _ => t.ended,
    };

    return Row(
      mainAxisSize: .min,
      spacing: 6,
      children: [
        const Icon(Icons.schedule, size: 14, color: Palette.inkDim),
        Flexible(
          child: Text(
            text,
            style: _style ?? AppText.caption.copyWith(color: Palette.inkDim),
          ),
        ),
      ],
    );
  }
}

/// A labelled progress bar: "32 / 50 games" over its share.
class _Meter extends StatelessWidget {
  const _Meter({required this._label, required this._share});

  final String _label;
  final double _share;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 6,
      children: [
        Text(_label, style: AppText.bodyBold),
        LinearProgressIndicator(
          value: _share,
          minHeight: 8,
          borderRadius: AppRadii.brMd,
          backgroundColor: Palette.navy3,
          color: _share >= 1 ? Palette.green : Palette.yellow,
        ),
      ],
    );
  }
}

/// Where the player stands: the counted games, the opponents, why some games
/// did not count, the pawns to play, the games to the next one and today's
/// cap.
class PromotionProgressPanel extends StatelessWidget {
  const PromotionProgressPanel({super.key, required this._progress});

  final PromotionProgress _progress;

  @override
  Widget build(BuildContext context) {
    final t = context.t.promotions.progress;
    final dim = AppText.caption.copyWith(color: Palette.inkDim);
    final p = _progress;
    final toQualify = (p.requiredGames - p.counted).clamp(0, p.requiredGames);
    final cap = p.dailyCap;

    return Column(
      key: const ValueKey('promotion-progress'),
      crossAxisAlignment: .stretch,
      spacing: 10,
      children: [
        _Meter(
          label: t.games(counted: p.counted, total: p.requiredGames),
          share: p.countedShare,
        ),
        if (p.requiredDistinctOpponents > 0)
          _Meter(
            label: t.opponents(
              counted: p.distinctOpponents,
              total: p.requiredDistinctOpponents,
            ),
            share: (p.distinctOpponents / p.requiredDistinctOpponents)
                .clamp(0, 1)
                .toDouble(),
          ),
        Text(
          p.isEligible ? t.eligible : t.toQualify(n: toQualify),
          style: AppText.body.copyWith(
            color: p.isEligible ? Palette.green : Palette.ink,
          ),
        ),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            Text(
              t.pawnsAvailable(n: p.pawnsAvailable),
              key: const ValueKey('promotion-pawns-available'),
              style: AppText.captionStrong.copyWith(color: Palette.yellow),
            ),
            if (p.gamesToNextPawn case final next?)
              Text(t.toNextPawn(n: next), style: dim),
            if (cap != null)
              Text(
                t.dailyCap(used: p.attemptsToday, cap: cap),
                style: dim,
              ),
          ],
        ),
        if (p.excludedTotal > 0) _Excluded(progress: p),
      ],
    );
  }
}

/// Why games did not count, summed per reason.
class _Excluded extends StatelessWidget {
  const _Excluded({required this._progress});

  final PromotionProgress _progress;

  @override
  Widget build(BuildContext context) {
    final t = context.t.promotions.progress;
    final dim = AppText.caption.copyWith(color: Palette.inkDim);

    String reason(PromotionExclusionReason reason, int n) => switch (reason) {
      .annulled => t.excluded.annulled(n: n),
      .serviceOpponent => t.excluded.serviceOpponent(n: n),
      .linkedOpponent => t.excluded.linkedOpponent(n: n),
      .notRated => t.excluded.notRated(n: n),
      .notStaked => t.excluded.notStaked(n: n),
      .tooShort => t.excluded.tooShort(n: n),
      .unknown => t.excluded.unknown(n: n),
    };

    return Column(
      key: const ValueKey('promotion-excluded'),
      crossAxisAlignment: .start,
      spacing: 4,
      children: [
        Text(
          t.excludedTitle(n: _progress.excludedTotal),
          style: AppText.captionStrong,
        ),
        for (final entry in _progress.excluded.entries)
          Text(reason(entry.key, entry.value), style: dim),
      ],
    );
  }
}

/// What a guest sees where the progress would be.
class PromotionGuestPanel extends StatelessWidget {
  const PromotionGuestPanel({super.key, required this._from});

  /// Where sign-in returns to.
  final String _from;

  @override
  Widget build(BuildContext context) {
    final t = context.t.promotions.guest;

    return Column(
      key: const ValueKey('promotion-guest'),
      crossAxisAlignment: .start,
      spacing: 8,
      children: [
        Text(t.title, style: AppText.bodyBold),
        Text(t.body, style: AppText.caption.copyWith(color: Palette.inkDim)),
        GhostButton(
          onPressed: () => SignInRoute(from: _from).go(context),
          child: Text(t.signIn),
        ),
      ],
    );
  }
}
