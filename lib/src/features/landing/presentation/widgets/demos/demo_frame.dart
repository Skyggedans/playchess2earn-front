import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/running_games/integration/providers.dart';

/// The bordered frame every demo sits in: a titled bar with a "no real money"
/// badge, and the demo itself underneath.
class DemoFrame extends StatelessWidget {
  const DemoFrame({
    super.key,
    required this._title,
    required this._subtitle,
    required this._badge,
    required this._child,
  });

  final String _title;
  final String _subtitle;
  final String _badge;
  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isTight = constraints.isNarrowerThan(Breakpoints.smallPhone);

        return _Frame(
          title: _title,
          subtitle: _subtitle,
          badge: _badge,
          isTight: isTight,
          child: _child,
        );
      },
    );
  }
}

/// The frame itself, once it knows how much room it has.
class _Frame extends StatelessWidget {
  const _Frame({
    required this._title,
    required this._subtitle,
    required this._badge,
    required this._isTight,
    required this._child,
  });

  final String _title;
  final String _subtitle;
  final String _badge;
  final bool _isTight;
  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: AppRadii.brXl,
        border: Border.all(color: Palette.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Palette.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: .start,
                    mainAxisSize: .min,
                    children: [
                      Text(
                        _title,
                        style: AppText.bodyStrong.copyWith(fontSize: 15),
                      ),
                      if (!_isTight) ...[
                        const SizedBox(height: 2),
                        Text(_subtitle, style: AppText.captionFaint),
                      ],
                    ],
                  ),
                ),
                Flexible(
                  child: Pill(
                    background: Palette.navy3,
                    foreground: Palette.inkDim,
                    child: Text(_badge),
                  ),
                ),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(20), child: _child),
        ],
      ),
    );
  }
}

/// A one-line "nothing here" inside a demo body.
class DemoEmpty extends StatelessWidget {
  const DemoEmpty({super.key, required this._label});

  final String _label;

  @override
  Widget build(BuildContext context) {
    return EmptyState.line(
      _label,
      padding: const EdgeInsets.symmetric(vertical: 40),
    );
  }
}

/// The live feed while it is still connecting: the demo waits out loud.
///
/// A socket that has not answered yet knows nothing about the platform, so it
/// has nothing to report about it — least of all that it is empty.
class DemoFeedConnecting extends StatelessWidget {
  const DemoFeedConnecting({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 34),
      child: Column(
        mainAxisSize: .min,
        children: [
          const PfSpinner(),
          const SizedBox(height: 12),
          Text(context.t.landing.demos.feedConnecting, style: AppText.caption),
        ],
      ),
    );
  }
}

/// The live feed after it failed, with the way back onto it.
///
/// Reconnecting is a re-subscribe rather than a reload: the feed is the public
/// `/topic/games/live` snapshot, so invalidating the provider is what opens the
/// subscription again.
class DemoFeedError extends ConsumerWidget {
  const DemoFeedError({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.landing.demos;

    return PfError(
      t.feedError,
      onRetry: () => ref.invalidate(liveGamesProvider),
      retryLabel: t.findRetry,
    );
  }
}

/// The first live board the public feed is offering — and, when it is offering
/// none, which of the three reasons that is.
///
/// Used by the watch demo, which wants whichever board is most interesting
/// rather than one at a particular stake.
///
/// The [AsyncValue] is handed over whole rather than flattened to a nullable
/// board: a connecting socket, a failed one and a genuinely quiet platform are
/// three different things to say, and reading the feed as `.value ?? []` said
/// the third one for all three. Render them with [DemoFeedConnecting],
/// [DemoFeedError] and [DemoEmpty] respectively.
AsyncValue<GameState?> topLiveGame(WidgetRef ref) {
  return ref
      .watch(liveGamesProvider)
      .whenData(
        (live) => live.where((g) => g.id != null && g.fen != null).firstOrNull,
      );
}
