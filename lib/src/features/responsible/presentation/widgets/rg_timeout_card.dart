import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/presentation/responsible_format.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_usage_bar.dart';
import 'package:playchess2earn/src/features/settings/integration/widgets.dart';

/// A fixed pause on the money side (mockup `RgTimeoutCard`).
class RgTimeoutCard extends StatelessWidget {
  const RgTimeoutCard({super.key, required this.state, required this.onPick});

  final ResponsibleState state;
  final void Function(int days) onPick;

  @override
  Widget build(BuildContext context) {
    final t = context.t.responsible.timeout;

    return SettingsCard(
      title: t.title,
      trailing: Text(
        t.hint,
        style: AppText.caption.copyWith(color: Palette.inkFaint),
      ),
      children: [
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: t.body),
              const TextSpan(text: ' '),
              TextSpan(text: t.bodyStrong, style: AppText.captionStrong),
              TextSpan(text: t.bodyTail),
            ],
          ),
          style: AppText.caption.copyWith(color: Palette.inkDim, height: 1.5),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: state.timeoutDays
              .map(
                (days) => GhostButton(
                  onPressed: () => onPick(days),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Text(
                    timeoutLabel(context, days),
                    style: AppText.captionStrong,
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}

/// The shortest option reads as hours, because "1 day" and "24 hours" are the
/// same promise and the mockup makes the shorter one feel shorter.
String timeoutLabel(BuildContext context, int days) {
  final t = context.t.responsible.timeout;

  if (days == 1) return t.hours24;

  return t.days(count: days);
}

/// The strip above the cards while a timeout runs (mockup `.rg-banner`).
class RgTimeoutBanner extends StatelessWidget {
  const RgTimeoutBanner({super.key, required this.activeBreak});

  final ResponsibleBreak activeBreak;

  @override
  Widget build(BuildContext context) {
    final t = context.t.responsible.timeout;
    final endsAt = activeBreak.endsAt;

    return RgNoticeBox(
      icon: Icons.schedule_rounded,
      tone: .caution,
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            t.bannerTitle(
              date: endsAt == null ? '—' : rgDate(endsAt, withTime: true),
            ),
            style: AppText.bodyStrong.copyWith(color: Palette.caution),
          ),
          const SizedBox(height: 4),
          Text(
            t.bannerBody(
              left: endsAt == null
                  ? '—'
                  : rgTimeLeft(endsAt.difference(DateTime.now())),
            ),
            style: AppText.caption.copyWith(color: Palette.inkDim, height: 1.5),
          ),
        ],
      ),
    );
  }
}
