import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/responsible/presentation/dialogs/rg_dialog_shell.dart';
import 'package:playchess2earn/src/features/responsible/presentation/responsible_format.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_reality_card.dart';

/// What the player chose when the reminder closed. Null means they dismissed
/// it without choosing, which is [keepPlaying] by another name — but only the
/// caller knows whether that distinction matters to it.
enum RgRealityChoice { takeBreak, keepPlaying, logOut }

/// The reminder itself (mockup `RgRealityDialog`).
///
/// Three numbers and no advice. The player asked to be told; being told is the
/// whole feature, and a lecture attached to it is the fastest way to have it
/// switched off.
///
/// Takes its figures as parameters rather than reading a provider, which is
/// what lets "Preview the reminder" show the same dialog with a fixture.
class RgRealityDialog extends StatelessWidget {
  const RgRealityDialog({
    super.key,
    required this.elapsed,
    required this.moneyGames,
    required this.netResultUsd,
    required this.intervalMinutes,
  });

  final Duration elapsed;
  final int moneyGames;
  final double netResultUsd;
  final int intervalMinutes;

  @override
  Widget build(BuildContext context) {
    final t = context.t.responsible.reality;

    return RgDialogShell(
      title: t.dialogTitle(duration: rgElapsed(elapsed)),
      subtitle: t.dialogSub(
        interval: realityCheckLabel(context, intervalMinutes),
      ),
      children: [
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: _Stat(value: rgElapsed(elapsed), label: t.atTheBoard),
            ),
            Expanded(
              child: _Stat(value: '$moneyGames', label: t.moneyGames),
            ),
            Expanded(
              child: _Stat(
                value: rgSignedAmount(netResultUsd),
                label: t.netResult,
                isNegative: netResultUsd < 0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: GoldButton(
                expand: true,
                onPressed: () =>
                    Navigator.of(context).pop(RgRealityChoice.takeBreak),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                child: Text(
                  t.takeBreak,
                  textAlign: .center,
                  style: AppText.captionStrong.copyWith(
                    color: Palette.onPrimary,
                  ),
                ),
              ),
            ),
            GhostButton(
              onPressed: () =>
                  Navigator.of(context).pop(RgRealityChoice.keepPlaying),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              child: Text(t.keepPlaying, style: AppText.captionStrong),
            ),
          ],
        ),
        // The mockup's third way out, written and translated months ago and
        // wired to nothing: for somebody who wants to stop now rather than in
        // ten minutes, the break is the wrong offer.
        const SizedBox(height: 12),
        Center(
          child: GestureDetector(
            onTap: () => Navigator.of(context).pop(RgRealityChoice.logOut),
            child: Text(
              t.logOut,
              style: AppText.captionStrong.copyWith(color: Palette.inkDim),
            ),
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.label,
    this.isNegative = false,
  });

  final String value;
  final String label;
  final bool isNegative;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        children: [
          Text(
            value,
            textAlign: .center,
            style: AppText.bodyBold.copyWith(
              fontSize: 17,
              color: isNegative ? Palette.red : Palette.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: .center,
            style: AppText.caption.copyWith(color: Palette.inkFaint),
          ),
        ],
      ),
    );
  }
}
