import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';
import 'package:playchess2earn/src/features/watch/application/watch_tweaks_controller.dart';
import 'package:playchess2earn/src/features/watch/domain/enums/watch_accent.dart';

/// Opens the hub's layout controls.
Future<void> showWatchTweaksDialog(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => const _WatchTweaksDialog(),
);

/// Card density, what leads the page, whether the rail is there, and the colour
/// it is all picked out in — applied as they are tapped, and remembered.
class _WatchTweaksDialog extends ConsumerWidget {
  const _WatchTweaksDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.watch.tweaks;
    final tweaks = ref.watch(watchTweaksControllerProvider);
    final controller = ref.read(watchTweaksControllerProvider.notifier);

    return AlertDialog(
      title: Text(t.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            _Section(label: t.densityLabel),
            _DensityChoice(
              density: tweaks.density,
              onChanged: controller.setDensity,
            ),
            _Section(label: t.layoutLabel),
            _Toggle(
              label: t.featured,
              isOn: tweaks.hasFeatured,
              onChanged: (isOn) => controller.setFeatured(isShown: isOn),
            ),
            _Toggle(
              label: t.rail,
              isOn: tweaks.hasRail,
              onChanged: (isOn) => controller.setRail(isShown: isOn),
            ),
            _Section(label: t.brandLabel),
            _AccentChoice(
              accent: tweaks.accent,
              onChanged: controller.setAccent,
            ),
          ],
        ),
      ),
      actions: [
        // Popped on the builder context: the dialog is on the root navigator
        // while the hub behind it is on the shell one.
        GhostButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.done),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this._label});

  final String _label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 8),
      child: Text(_label.toUpperCase(), style: AppText.label),
    );
  }
}

class _DensityChoice extends StatelessWidget {
  const _DensityChoice({required this._density, required this._onChanged});

  final LiveCardDensity _density;
  final ValueChanged<LiveCardDensity> _onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t.watch.tweaks;

    return Row(
      children: [
        for (final option in LiveCardDensity.values) ...[
          if (option != LiveCardDensity.values.first) const SizedBox(width: 8),
          AppFilterChip(
            label: option == .grid ? t.densityGrid : t.densityFeed,
            selected: _density == option,
            onTap: () => _onChanged(option),
          ),
        ],
      ],
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this._label,
    required this._isOn,
    required this._onChanged,
  });

  final String _label;
  final bool _isOn;
  final ValueChanged<bool> _onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(_label, style: AppText.body)),
        Switch(value: _isOn, onChanged: _onChanged),
      ],
    );
  }
}

class _AccentChoice extends StatelessWidget {
  const _AccentChoice({required this._accent, required this._onChanged});

  final WatchAccent _accent;
  final ValueChanged<WatchAccent> _onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final option in WatchAccent.values) ...[
          if (option != WatchAccent.values.first) const SizedBox(width: 10),
          _Swatch(
            accent: option,
            isSelected: _accent == option,
            onTap: () => _onChanged(option),
          ),
        ],
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this._accent,
    required this._isSelected,
    required this._onTap,
  });

  final WatchAccent _accent;
  final bool _isSelected;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: _accent.name,
      selected: _isSelected,
      button: true,
      child: GestureDetector(
        onTap: _onTap,
        behavior: .opaque,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: _accent.color,
              shape: BoxShape.circle,
              border: Border.all(
                color: _isSelected ? Palette.ink : Palette.line,
                width: _isSelected ? 2 : 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
