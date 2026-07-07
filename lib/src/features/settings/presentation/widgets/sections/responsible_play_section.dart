import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';

/// Settings → Responsible play: placeholder until the responsible-gaming
/// screen exists.
class ResponsiblePlaySection extends StatelessWidget {
  const ResponsiblePlaySection({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.settings.responsiblePlay;

    return SettingsCard(
      title: t.title,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Text(
            t.comingSoon,
            style: AppText.body.copyWith(color: Palette.inkDim),
          ),
        ),
      ],
    );
  }
}
