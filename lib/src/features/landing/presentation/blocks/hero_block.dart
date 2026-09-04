import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/landing_bits.dart';
import 'package:playchess2earn/src/features/running_games/integration/providers.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';

/// The hero: the value proposition on the left, and a real ongoing money game
/// on the right — pulled from the public live-games snapshot, not a scripted
/// animation.
class HeroBlock extends ConsumerWidget {
  const HeroBlock({super.key, required this._onStart, required this._onWatch});

  final VoidCallback _onStart;
  final VoidCallback _onWatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live =
        ref.watch(liveGamesProvider).value ?? const IListConst<GameState>([]);

    final featured = live
        .where((g) => g.id != null && g.fen != null)
        .firstOrNull;

    final visual = _HeroBoard(game: featured);

    return LandingSection(
      maxWidth: 1280,
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(.85, -1),
          radius: 1.2,
          colors: [Palette.yellowFill12, Palette.navy1],
          stops: [0, .55],
        ),
      ),
      child: AdaptiveArea(
        at: Breakpoints.desktop,
        narrow: (_) => Column(
          crossAxisAlignment: .stretch,
          children: [
            _HeroCopy(onStart: _onStart, onWatch: _onWatch, isStacked: true),
            const SizedBox(height: 40),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: visual,
              ),
            ),
          ],
        ),
        wide: (_) => Row(
          crossAxisAlignment: .center,
          children: [
            Expanded(
              flex: 6,
              child: _HeroCopy(
                onStart: _onStart,
                onWatch: _onWatch,
                isStacked: false,
              ),
            ),
            const SizedBox(width: 56),
            SizedBox(width: 420, child: visual),
          ],
        ),
      ),
    );
  }
}

class _HeroCopy extends StatelessWidget {
  const _HeroCopy({
    required this.onStart,
    required this.onWatch,
    required this.isStacked,
  });

  final VoidCallback onStart;
  final VoidCallback onWatch;

  /// Told, not measured: the headline follows the layout the hero chose, and
  /// the copy column is narrower than the rung even when the hero is wide.
  final bool isStacked;

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.hero;

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        LandingEyebrow(label: t.eyebrow),
        const SizedBox(height: 22),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: t.titleLead),
              goldSpan(t.titleAccent),
            ],
          ),
          style: AppText.display.copyWith(
            fontSize: isStacked ? 44 : 78,
            height: 1,
          ),
        ),
        const SizedBox(height: 22),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Text(
            t.subtitle,
            style: AppText.bodyDim.copyWith(fontSize: 17, height: 1.6),
          ),
        ),
        const SizedBox(height: 28),
        LandingCtaButtons(
          startLabel: t.ctaStart,
          watchLabel: t.ctaWatch,
          onStart: onStart,
          onWatch: onWatch,
        ),
        const SizedBox(height: 34),
        _TrustStrip(
          items: [
            (Icons.workspace_premium_outlined, t.trustSkill),
            (Icons.lock_outline, t.trustEscrow),
            (Icons.monetization_on_outlined, t.trustPayouts),
            (Icons.shield_outlined, t.trustAge),
          ],
        ),
      ],
    );
  }
}

class _TrustStrip extends StatelessWidget {
  const _TrustStrip({required this._items});

  final List<(IconData, String)> _items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 22,
      runSpacing: 12,
      children: [
        for (final (icon, label) in _items)
          Row(
            mainAxisSize: .min,
            children: [
              Icon(icon, size: 16, color: Palette.yellow),
              const SizedBox(width: 8),
              Text(label, style: AppText.captionMedium),
            ],
          ),
      ],
    );
  }
}

class _HeroBoard extends StatelessWidget {
  const _HeroBoard({required this.game});

  final GameState? game;

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.hero;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (game != null)
          LiveGameCard(key: ValueKey(game!.id), snapshot: game!)
        else
          const _HeroBoardPlaceholder(),
        Positioned(left: -10, bottom: -14, child: _FairPlayChip(label: t.chip)),
      ],
    );
  }
}

class _HeroBoardPlaceholder extends StatelessWidget {
  const _HeroBoardPlaceholder();

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      radius: const BorderRadius.all(Radius.circular(16)),
      padding: const EdgeInsets.all(14),
      child: AspectRatio(
        aspectRatio: 1,
        child: Center(
          child: Column(
            mainAxisSize: .min,
            children: [
              const BrandPawn(),
              const SizedBox(height: 14),
              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Palette.yellow,
                ),
              ),
              const SizedBox(height: 14),
              Text(context.t.landing.hero.findingBoard, style: AppText.caption),
            ],
          ),
        ),
      ),
    );
  }
}

class _FairPlayChip extends StatelessWidget {
  const _FairPlayChip({required this._label});

  final String _label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.lineStrong),
        boxShadow: surfaceShadow,
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          const Icon(
            Icons.verified_user_outlined,
            size: 15,
            color: Palette.green,
          ),
          const SizedBox(width: 8),
          Text(_label, style: AppText.captionStrong),
        ],
      ),
    );
  }
}
