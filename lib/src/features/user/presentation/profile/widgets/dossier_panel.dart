import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/fair_play_dossier.dart';

/// The detector's working for one case, opened from the case card.
///
/// Requested only once it is on screen, so a queue of ten open cases costs
/// zero requests until a reviewer actually opens one.
///
/// The two failure shapes are told apart on purpose. **404** means the accused
/// has no fair-play measurements at all — "we measured nothing" and "we
/// measured and found nothing" are different answers, and a panel that
/// confuses them is being misled. **403** is unreachable by construction (the
/// caller checks the same condition the server does), so it is rendered as the
/// moderators-only line and is worth noticing if it ever appears.
class DossierPanel extends ConsumerWidget {
  const DossierPanel({super.key, required this.caseId});

  final int caseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.tribunal;

    return ref
        .watch(caseDossierProvider(caseId))
        .when(
          data: (dossier) => _DossierBody(dossier: dossier),
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
          error: (error, _) => _DossierError(
            message: switch (_statusOf(error)) {
              404 => t.dossierNoReports,
              403 => t.moderatorsOnly,
              _ => t.dossierCantLoad,
            },
            onRetry: _statusOf(error) == 404 || _statusOf(error) == 403
                ? null
                : () => ref.invalidate(caseDossierProvider(caseId)),
          ),
        );
  }

  int? _statusOf(Object error) =>
      error is DioException ? error.response?.statusCode : null;
}

class _DossierError extends StatelessWidget {
  const _DossierError({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: AppText.caption.copyWith(color: Palette.inkDim),
            ),
          ),
          if (onRetry != null)
            GestureDetector(
              onTap: onRetry,
              child: Text(
                context.t.user.profile.tribunal.dossierRetry,
                style: AppText.captionStrong.copyWith(color: Palette.yellow),
              ),
            ),
        ],
      ),
    );
  }
}

class _DossierBody extends StatelessWidget {
  const _DossierBody({required this.dossier});

  final FairPlayDossier dossier;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.tribunal;
    final risk = dossier.aggregateRisk;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  risk == null
                      ? t.dossierAggregateNone
                      : '${t.dossierAggregate} ${_pct(risk)}',
                  style: AppText.bodyStrong.copyWith(fontSize: 13.5),
                ),
              ),
              Text(
                t.dossierModel(version: dossier.modelVersion),
                style: AppText.caption.copyWith(
                  fontSize: 12,
                  color: Palette.inkFaint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            t.dossierGamesConsidered(
              considered: dossier.gamesConsidered,
              over: dossier.gamesOverFloor,
            ),
            style: AppText.caption.copyWith(
              fontSize: 12.5,
              color: Palette.inkDim,
            ),
          ),
          const SizedBox(height: 12),
          if (dossier.games.isEmpty)
            Text(
              t.dossierNoGames,
              style: AppText.caption.copyWith(color: Palette.inkDim),
            )
          else
            for (final game in dossier.games) _DossierGameRow(game: game),
        ],
      ),
    );
  }
}

class _DossierGameRow extends StatelessWidget {
  const _DossierGameRow({required this.game});

  final FairPlayDossierGame game;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.tribunal;
    final risk = game.risk;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  t.dossierGame(
                    round: game.roundNumber,
                    speed: game.speed.name,
                  ),
                  style: AppText.captionStrong.copyWith(fontSize: 12.5),
                ),
              ),
              Text(
                risk == null
                    ? t.dossierNoRisk
                    : t.dossierRisk(risk: _pct(risk)),
                style: AppText.captionStrong.copyWith(
                  fontSize: 12.5,
                  color: risk == null ? Palette.inkFaint : Palette.yellow,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                t.dossierWeight(weight: game.contextWeight.toStringAsFixed(2)),
                style: AppText.caption.copyWith(
                  fontSize: 12,
                  color: Palette.inkFaint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            game.insufficient
                ? (game.reason == null
                      ? t.dossierInsufficientNoReason
                      : t.dossierInsufficient(reason: game.reason!))
                : t.dossierPlies(
                    scored: game.scoredPlies,
                    total: game.totalPlies,
                    critical: game.criticalPlies,
                  ),
            style: AppText.caption.copyWith(
              fontSize: 12,
              color: Palette.inkFaint,
            ),
          ),
          for (final signal in game.signals) _SignalRow(signal: signal),
        ],
      ),
    );
  }
}

class _SignalRow extends StatelessWidget {
  const _SignalRow({required this.signal});

  final FairPlaySignal signal;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.tribunal;
    final score = signal.score;
    final size = signal.sampleSize;

    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 10),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Expanded(
            child: Text(
              signal.plainLanguage,
              style: AppText.caption.copyWith(
                fontSize: 12.5,
                color: Palette.ink,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: .end,
            mainAxisSize: .min,
            children: [
              Text(
                score == null ? '—' : _pct(score),
                style: AppText.captionStrong.copyWith(fontSize: 12.5),
              ),
              // The sample size rides beside every score, never behind a
              // tooltip: "agreed on 12 of 12" and "on 40 of 48" are different
              // claims, and a panel that cannot see which it is cannot weigh it.
              Text(
                size == null ? t.dossierNoSample : t.dossierSample(size: size),
                style: AppText.caption.copyWith(
                  fontSize: 11,
                  color: Palette.inkFaint,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A 0..1 reading as a percentage. One decimal, because a detector score is a
/// measurement and rounding it to whole points hides the distance between 74.4
/// and 74.6 at exactly the threshold where it matters.
String _pct(double value) => '${(value * 100).toStringAsFixed(1)}%';
