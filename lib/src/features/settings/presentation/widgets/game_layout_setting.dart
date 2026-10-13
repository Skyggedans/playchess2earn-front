import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/game/integration/layout.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_segmented.dart';

/// Settings → Game: how the game screen seats the players on a phone or a
/// tablet. Kept on this device, so it reads its own provider rather than the
/// account's settings.
class GameLayoutSetting extends ConsumerWidget {
  const GameLayoutSetting({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.settings.game;

    return SettingsRow(
      label: t.layout,
      description: t.layoutDesc,
      control: SettingsSegmented<CompactGameLayout>(
        options: [
          (.auto, t.layoutAuto),
          (.stacked, t.layoutStacked),
          (.split, t.layoutSplit),
        ],
        selected: ref.watch(gameLayoutControllerProvider),
        onSelect: (layout) =>
            ref.read(gameLayoutControllerProvider.notifier).set(layout),
      ),
    );
  }
}
