import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';

/// The Comfortable / Compact row-density segmented toggle.
class PlayersDensityToggle extends ConsumerWidget {
  const PlayersDensityToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.players.density;
    final selected = ref.watch(playersDensitySelectionProvider);
    final notifier = ref.read(playersDensitySelectionProvider.notifier);

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          _Segment(
            label: t.comfortable,
            isSelected: selected == .comfortable,
            onTap: () => notifier.select(.comfortable),
          ),
          _Segment(
            label: t.compact,
            isSelected: selected == .compact,
            onTap: () => notifier.select(.compact),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? Palette.yellowFill16 : Colors.transparent,
          borderRadius: AppRadii.brSm,
        ),
        child: Text(
          label,
          style: AppText.captionStrong.copyWith(
            color: isSelected ? Palette.yellow : Palette.inkDim,
          ),
        ),
      ),
    );
  }
}
