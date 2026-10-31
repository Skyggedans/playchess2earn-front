import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The danger card's red hairline (mockup `.st-danger`, red @ 40%).
const Color _dangerBorder = Color(0x66FD6746);

/// A settings surface card: header (title + optional trailing hint/chip) over
/// a body column (mockup `.st-card`).
class SettingsCard extends StatelessWidget {
  const SettingsCard({
    super.key,
    required this.title,
    this.trailing,
    this.isDanger = false,
    required this.children,
  });

  final String title;
  final Widget? trailing;
  final bool isDanger;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brXl,
        border: Border.all(color: isDanger ? _dangerBorder : Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Palette.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: AppText.h2.copyWith(
                      color: isDanger ? Palette.red : null,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
            child: Column(crossAxisAlignment: .stretch, children: children),
          ),
        ],
      ),
    );
  }
}

/// One setting row: label + optional description on the left, the control on
/// the right (mockup `.st-row`). Rows draw a bottom hairline except the last.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.label,
    this.description,
    required this.control,
    this.hasDivider = true,
  });

  final String label;
  final String? description;
  final Widget control;
  final bool hasDivider;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: hasDivider
          ? const BoxDecoration(
              border: Border(bottom: BorderSide(color: Palette.line)),
            )
          : null,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(label, style: AppText.bodyStrong),
                if (description != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    description!,
                    style: AppText.caption.copyWith(color: Palette.inkDim),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 18),
          control,
        ],
      ),
    );
  }
}

/// Stands in a row's control slot for a feature that has nothing behind it
/// yet.
///
/// A row keeps its place in the section — the player can see the setting is
/// coming — without being handed a switch that flips and changes nothing. The
/// reverse lie matters just as much: never leave this on a row whose feature
/// has since been built.
class UnbuiltControl extends StatelessWidget {
  const UnbuiltControl({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      context.t.settings.comingSoon,
      style: AppText.caption.copyWith(color: Palette.inkFaint),
    );
  }
}

/// The small status chip in a card header (mockup `.st-chip.ok`).
///
/// [color] carries the standing the chip reports, tinting both the text and
/// the fill. No default: the mockup only ever drew the good news, and a chip
/// that is green whatever it says is worse than no chip at all.
class SettingsChip extends StatelessWidget {
  const SettingsChip({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: const BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(text, style: AppText.captionStrong.copyWith(color: color)),
    );
  }
}
