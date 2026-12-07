import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/blocks/fair_play_banner.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/hub_frame.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_mode_look.dart';

/// What a signed-out visitor sees at /puzzles (EG-881): the same headline the
/// hub opens with, every way to play, and the way in.
///
/// It replaces a bounce to the full-bleed sign-in, which swapped the whole
/// header out from under a guest who had only clicked a menu item and told
/// them nothing about what was behind it. Nothing here is a player's own —
/// no rating, streak or balance — so it asks the server for nothing.
class PuzzlesShowcase extends StatelessWidget {
  const PuzzlesShowcase({super.key});

  /// The free puzzle first — it is where a newcomer starts — then the arenas
  /// in the order the hub's grid pins them.
  static const _modes = [
    PuzzleMode.free,
    PuzzleMode.duel,
    PuzzleMode.tournament,
    PuzzleMode.rush,
    PuzzleMode.race,
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles;
    final isPhone = HubFrame.isPhone(context);

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        SizedBox(height: HubFrame.heroTopMargin(context)),
        const _ShowcaseHero(),
        SizedBox(height: isPhone ? 28 : 36),
        Text(
          t.guest.modesTitle,
          style: HubFrame.sectionTitle(context),
          maxLines: 1,
          overflow: .ellipsis,
        ),
        const SizedBox(height: 14),
        const FairPlayBanner(),
        const SizedBox(height: 16),
        SteppedColumns(
          columns: 3,
          narrower: {Breakpoints.smallPhone: 1, Breakpoints.laptop: 2},
          spacing: isPhone ? 12 : 16,
          runSpacing: isPhone ? 12 : 16,
          isStretched: true,
          children: [
            for (final mode in _modes)
              _ShowcaseModeCard(key: ValueKey(mode), mode: mode),
          ],
        ),
      ],
    );
  }
}

class _ShowcaseHero extends StatelessWidget {
  const _ShowcaseHero();

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles;
    final isPhone = HubFrame.isPhone(context);

    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          t.hero.eyebrow.toUpperCase(),
          style: AppText.captionStrong.copyWith(
            fontSize: 12,
            color: Palette.yellowDeep,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 14),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '${t.hero.title} '),
              TextSpan(
                text: t.hero.titleAccent,
                style: const TextStyle(color: Palette.yellow),
              ),
            ],
          ),
          style: AppText.display.copyWith(
            fontSize: isPhone ? 36 : 54,
            height: isPhone ? 1.05 : 1.02,
          ),
        ),
        SizedBox(height: isPhone ? 12 : 16),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isPhone ? 450 : 560),
          child: Text(
            t.hero.subtitle,
            style: AppText.bodyDim.copyWith(
              fontSize: isPhone ? 15 : 17,
              height: 1.5,
            ),
          ),
        ),
        SizedBox(height: isPhone ? 18 : 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            GoldButton(
              onPressed: () => const SignInRoute(from: '/puzzles').go(context),
              child: Text(t.guest.signIn),
            ),
            GhostButton(
              onPressed: () => const SignUpRoute().go(context),
              child: Text(t.guest.createAccount),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Text(t.guest.note, style: AppText.caption),
        ),
      ],
    );
  }
}

/// One way to play, as the hub's mode card names it — its glyph, accent and
/// copy from [PuzzleModeLook] — without the stakes and seat counts that only
/// a signed-in player's hub knows.
class _ShowcaseModeCard extends StatelessWidget {
  const _ShowcaseModeCard({super.key, required this._mode});

  final PuzzleMode _mode;

  @override
  Widget build(BuildContext context) {
    final copy = _mode.copy(context);

    return Container(
      padding: HubFrame.cardPadding,
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              GlyphBadge(
                glyph: Icon(_mode.icon, color: _mode.accent, size: 22),
                boxSize: 40,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisSize: .min,
                  children: [
                    Text(copy.name, style: HubFrame.modeName(context)),
                    Text(
                      copy.tagline,
                      style: AppText.caption.copyWith(color: _mode.accent),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(copy.blurb, style: AppText.bodyDim.copyWith(height: 1.45)),
        ],
      ),
    );
  }
}
