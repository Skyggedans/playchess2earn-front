import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/settings/integration/widgets.dart';

/// How often to be told how long this has been going on (mockup
/// `RgRealityCard`).
class RgRealityCard extends StatelessWidget {
  const RgRealityCard({
    super.key,
    required this.state,
    required this.onSelect,
    required this.onPreview,
  });

  final ResponsibleState state;

  /// Null turns the reminder off.
  final void Function(int? minutes) onSelect;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    final t = context.t.responsible.reality;

    return SettingsCard(
      title: t.title,
      trailing: Text(
        t.hint,
        style: AppText.caption.copyWith(color: Palette.inkFaint),
      ),
      children: [
        SettingsRow(
          label: t.label,
          description: t.desc,
          hasDivider: false,
          control: SettingsSegmented<int?>(
            options: [
              (null, t.off),
              ...state.realityCheckOptions.map(
                (minutes) => (minutes, realityCheckLabel(context, minutes)),
              ),
            ],
            selected: state.realityCheckMinutes,
            onSelect: onSelect,
          ),
        ),
        Align(
          alignment: .centerLeft,
          child: GhostButton(
            onPressed: onPreview,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(t.preview, style: AppText.captionStrong),
          ),
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}

/// `30 min` under the hour, `1 h` / `2 h` above it — the mockup's own wording.
String realityCheckLabel(BuildContext context, int minutes) {
  final t = context.t.responsible.reality;

  if (minutes < 60) return t.minutes(count: minutes);

  return t.hours(count: minutes ~/ 60);
}
