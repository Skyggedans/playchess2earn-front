import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/settings/integration/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

/// Where to go when it stops being a game (mockup `RgSupportCard`).
///
/// The design's own self-assessment row points at a questionnaire that does not
/// exist here, so it points at Gambling Therapy's instead — a real, free one —
/// rather than shipping a link into nothing.
class RgSupportCard extends StatelessWidget {
  const RgSupportCard({super.key, required this.onWriteToSupport});

  final VoidCallback onWriteToSupport;

  static final _selfAssessment = Uri.parse(
    'https://www.gamblingtherapy.org/self-assessment/',
  );

  static final _gamblingTherapy = Uri.parse('https://www.gamblingtherapy.org/');

  @override
  Widget build(BuildContext context) {
    final t = context.t.responsible.support;

    return SettingsCard(
      title: t.title,
      children: [
        SettingsRow(
          label: t.selfAssessment,
          description: t.selfAssessmentDesc,
          control: _Action(
            label: t.selfAssessmentAction,
            onPressed: () =>
                launchUrl(_selfAssessment, mode: .externalApplication),
          ),
        ),
        SettingsRow(
          label: t.gamblingTherapy,
          description: t.gamblingTherapyDesc,
          control: _Action(
            label: t.gamblingTherapyAction,
            onPressed: () =>
                launchUrl(_gamblingTherapy, mode: .externalApplication),
          ),
        ),
        SettingsRow(
          label: t.talkToUs,
          description: t.talkToUsDesc,
          hasDivider: false,
          control: _Action(
            label: t.talkToUsAction,
            onPressed: onWriteToSupport,
          ),
        ),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Text(
        label,
        style: AppText.captionStrong.copyWith(color: Palette.yellow),
      ),
    );
  }
}
