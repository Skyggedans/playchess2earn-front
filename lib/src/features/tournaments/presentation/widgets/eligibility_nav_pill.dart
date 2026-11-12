import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/eligibility_panel.dart';

/// `enav` — the entry conditions, in the slot the section nav has always had.
///
/// The slot was built and documented for exactly this and nothing ever filled
/// it, so the only way to find out whether you could enter was to scroll to a
/// card near the bottom of the page. It answers the collapsed question in one
/// word — registered, eligible, or how many requirements are left — and opens
/// the full checklist, with the way in, without leaving the top of the page.
class EligibilityNavPill extends HookWidget {
  const EligibilityNavPill({
    super.key,
    required this._eligibility,
    required this._recordingMode,
    required this._isBusy,
    required this._onJoin,
  });

  final TournamentEligibility _eligibility;
  final TournamentRecordingMode _recordingMode;
  final bool _isBusy;
  final VoidCallback _onJoin;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.eligibility;
    final controller = useMemoized(OverlayPortalController.new);
    final groupId = useMemoized(Object.new);

    final isReady = _eligibility.isEligible;
    final tone = isReady ? Palette.green : Palette.yellow;

    return RawFlexDropDown(
      controller: controller,
      // The follower hangs from the pill's bottom-right corner, so without
      // the shift back by its own width the card started where the pill ends
      // and lay over the chat column.
      targetAnchor: Alignment.bottomRight,
      offset: const Offset(-_menuWidth, 0),
      buttonBuilder: (context, onTap) => TapRegion(
        groupId: groupId,
        child: GestureDetector(
          onTap: onTap,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: _Button(
              label: t.title,
              status: eligibilityStatusLabel(context, _eligibility),
              isReady: isReady,
            ),
          ),
        ),
      ),
      menuBuilder: (context, _) => TapRegion(
        groupId: groupId,
        onTapOutside: (_) => controller.hide(),
        child: DropdownCard(
          width: _menuWidth,
          title: t.title,
          trailing: Pill(
            background: tone.withValues(alpha: 0.14),
            foreground: tone,
            child: Text(eligibilityStatusLabel(context, _eligibility)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 2, 10, 8),
            child: Column(
              crossAxisAlignment: .stretch,
              mainAxisSize: .min,
              children: [
                ..._eligibility.requirements.map(
                  (it) => EligibilityRequirementRow(requirement: it),
                ),
                if (_eligibility.isJoined)
                  _Registered(label: t.youAreRegistered),
                if (_recordingMode.recordsGames) ...[
                  const SizedBox(height: 10),
                  Text(t.recNote, style: AppText.captionFaint),
                ],
                // Offered only where it can be taken: the CTA in the header
                // says the same thing, and a second one that fails would be
                // worse than no second one at all.
                if (!_eligibility.isJoined && isReady) ...[
                  const SizedBox(height: 6),
                  GoldButton(
                    onPressed: _isBusy
                        ? null
                        : () {
                            controller.hide();
                            _onJoin();
                          },
                    child: Text(context.t.tournaments.cta.join),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const double _menuWidth = 320;

/// The line that closes the checklist for a viewer who is already in.
class _Registered extends StatelessWidget {
  const _Registered({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Palette.green.withValues(alpha: 0.1),
        borderRadius: AppRadii.brSm,
        border: Border.all(color: Palette.green.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.emoji_events_rounded,
            size: 16,
            color: Palette.green,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: AppText.caption)),
        ],
      ),
    );
  }
}

/// The collapsed button: a mark, the question, and the answer in one word.
class _Button extends StatelessWidget {
  const _Button({
    required this.label,
    required this.status,
    required this.isReady,
  });

  final String label;
  final String status;
  final bool isReady;

  @override
  Widget build(BuildContext context) {
    final tone = isReady ? Palette.green : Palette.yellow;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.12),
        borderRadius: AppRadii.brSm,
        border: Border.all(color: tone.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          Icon(
            isReady ? Icons.check_rounded : Icons.priority_high_rounded,
            size: 14,
            color: tone,
          ),
          const SizedBox(width: 6),
          Text(label, style: AppText.captionStrong),
          const SizedBox(width: 6),
          Text(status, style: AppText.captionFaint),
          const SizedBox(width: 2),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 16,
            color: Palette.inkFaint,
          ),
        ],
      ),
    );
  }
}
