import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The five self-serve steps, from picking a package to reading the numbers,
/// and the one thing every step needs first: a registered brand.
///
/// Its own block rather than a tail of [PackagesBlock]: the steps and the
/// register button are static, and the door into the funnel must not vanish
/// with a failed request for the tiers. Registering costs nothing, and the
/// caption says so next to the button.
class SelfServeFlowBlock extends StatelessWidget {
  const SelfServeFlowBlock({super.key, required this.onRegister});

  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor;

    final steps = <(String, String)>[
      (t.flow.pick, t.flow.pickHint),
      (t.flow.brand, t.flow.brandHint),
      (t.flow.events, t.flow.eventsHint),
      (t.flow.fund, t.flow.fundHint),
      (t.flow.live, t.flow.liveHint),
    ];

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        SurfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          color: Palette.navy2,
          radius: AppRadii.brLg,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isStacked = constraints.isNarrowerThan(Breakpoints.desktop);

              if (isStacked) {
                return Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    for (final (index, step) in steps.indexed) ...[
                      if (index > 0) const SizedBox(height: 12),
                      _Step(
                        number: index + 1,
                        title: step.$1,
                        hint: step.$2,
                        isStacked: true,
                      ),
                    ],
                  ],
                );
              }

              // Top-aligned, not centred: a title that wraps to a second
              // line must not lift its badge above its neighbours'.
              return Row(
                crossAxisAlignment: .start,
                children: [
                  for (final (index, step) in steps.indexed) ...[
                    if (index > 0) const _Arrow(),
                    Expanded(
                      child: _Step(
                        number: index + 1,
                        title: step.$1,
                        hint: step.$2,
                        isStacked: false,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        _RegisterRow(onRegister: onRegister),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.hint,
    required this.isStacked,
  });

  final int number;
  final String title;
  final String hint;
  final bool isStacked;

  @override
  Widget build(BuildContext context) {
    if (isStacked) {
      return Row(
        crossAxisAlignment: .start,
        children: [
          _StepBadge(number: number),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(title, style: AppText.captionStrong),
                const SizedBox(height: 2),
                Text(hint, style: AppText.captionFaint),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        _StepBadge(number: number),
        const SizedBox(height: 6),
        Text(title, style: AppText.captionStrong),
        const SizedBox(height: 2),
        Text(hint, style: AppText.captionFaint),
      ],
    );
  }
}

class _StepBadge extends StatelessWidget {
  const _StepBadge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: .circle,
        color: Palette.navy3,
        border: Border.all(color: Palette.lineStrong),
      ),
      child: Center(
        child: Text(
          '$number',
          style: AppText.badge.copyWith(color: Palette.yellow),
        ),
      ),
    );
  }
}

/// The arrow between two steps. An icon rather than the mockup's →: Lato has
/// no glyph for it, so a host without a fallback face — the goldens among
/// them — draws a box where the arrow was.
class _Arrow extends StatelessWidget {
  const _Arrow();

  @override
  Widget build(BuildContext context) {
    // Two down so the 18px icon sits on the 22px badges' centre line.
    return const Padding(
      padding: EdgeInsets.fromLTRB(9, 2, 9, 0),
      child: Icon(
        Icons.arrow_forward_rounded,
        size: 18,
        color: Palette.inkFaint,
      ),
    );
  }
}

class _RegisterRow extends StatelessWidget {
  const _RegisterRow({required this.onRegister});

  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.packages;

    return Wrap(
      spacing: 14,
      runSpacing: 8,
      crossAxisAlignment: .center,
      children: [
        GhostButton(onPressed: onRegister, child: Text(t.registerBrand)),
        Text(t.registerHint, style: AppText.captionFaint),
      ],
    );
  }
}
