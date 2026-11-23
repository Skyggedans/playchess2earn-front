import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/integration/sounds.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_segmented.dart';

/// Settings → Game → Sounds (EG-801): which set the board plays, how loud,
/// and a preview to hear it before a game does. Kept on this device, so it
/// reads its own provider rather than the account's settings.
///
/// Two settings rows where there is room; on a phone the four sets would
/// squeeze the label to nothing, so the controls go under it instead.
class GameSoundSetting extends ConsumerWidget {
  const GameSoundSetting({super.key});

  static const _stackBelow = 560.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.settings.game;
    final preference = ref.watch(gameSoundControllerProvider);

    final sets = SettingsSegmented<GameSoundSet>(
      options: [
        (.classic, t.soundsClassic),
        (.wood, t.soundsWood),
        (.minimal, t.soundsMinimal),
        (.off, t.soundsOff),
      ],
      selected: preference.soundSet,
      onSelect: (soundSet) =>
          ref.read(gameSoundControllerProvider.notifier).selectSet(soundSet),
    );

    final preview = _PreviewButton(isEnabled: preference.soundSet != .off);

    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < _stackBelow
          ? _StackedSoundSetting(
              sets: sets,
              volume: preference.volume,
              preview: preview,
            )
          : Column(
              crossAxisAlignment: .stretch,
              mainAxisSize: .min,
              children: [
                SettingsRow(
                  label: t.sounds,
                  description: t.soundsDesc,
                  control: sets,
                ),
                SettingsRow(
                  label: t.soundsVolume,
                  control: Row(
                    mainAxisSize: .min,
                    children: [
                      SizedBox(
                        width: 170,
                        child: _VolumeSlider(volume: preference.volume),
                      ),
                      const SizedBox(width: 10),
                      preview,
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

/// The phone's Sounds row: the label and description, then the sets, then
/// the volume beside the preview.
class _StackedSoundSetting extends StatelessWidget {
  const _StackedSoundSetting({
    required this._sets,
    required this._volume,
    required this._preview,
  });

  final Widget _sets;
  final double _volume;
  final Widget _preview;

  @override
  Widget build(BuildContext context) {
    final t = context.t.settings.game;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(t.sounds, style: AppText.bodyStrong),
          const SizedBox(height: 3),
          Text(
            t.soundsDesc,
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
          const SizedBox(height: 12),
          FittedBox(fit: .scaleDown, alignment: .centerStart, child: _sets),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(t.soundsVolume, style: AppText.bodyStrong),
              Expanded(child: _VolumeSlider(volume: _volume)),
              _preview,
            ],
          ),
        ],
      ),
    );
  }
}

/// The volume, 0 to 1. Followed locally while dragged and kept when let go,
/// so a drag writes the preference once rather than on every frame.
class _VolumeSlider extends HookConsumerWidget {
  const _VolumeSlider({required this._volume});

  final double _volume;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final drag = useState<double?>(null);

    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        activeTrackColor: Palette.yellow,
        inactiveTrackColor: Palette.line,
        thumbColor: Palette.yellow,
        overlayColor: Palette.yellowFill16,
        trackHeight: 4,
        showValueIndicator: .never,
      ),
      // A slider draws its ink on a Material, and the settings card is not
      // one.
      child: Material(
        type: .transparency,
        child: Slider(
          value: drag.value ?? _volume,
          onChanged: (volume) => drag.value = volume,
          onChangeEnd: (volume) {
            drag.value = null;

            ref.read(gameSoundControllerProvider.notifier).setVolume(volume);
          },
        ),
      ),
    );
  }
}

/// Plays the chosen set's move, then its capture on the next tap, at the
/// chosen volume. Nothing to hear with the sounds off.
class _PreviewButton extends HookConsumerWidget {
  const _PreviewButton({required this._isEnabled});

  final bool _isEnabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final taps = useRef(0);

    return GhostButton(
      onPressed: _isEnabled
          ? () {
              final sound = taps.value.isEven
                  ? GameSound.move
                  : GameSound.capture;

              taps.value += 1;

              ref.read(gameSoundPlayerProvider).play(sound);
            }
          : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Text(context.t.settings.game.soundsPreview),
    );
  }
}
