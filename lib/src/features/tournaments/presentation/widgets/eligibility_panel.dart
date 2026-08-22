import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

/// "Who can play": each entry condition, whether the viewer meets it, and what
/// to do about the ones they do not.
///
/// The server sends only the key and the raw numbers. Every label and fix hint
/// is rendered here from the app's own translations, so the wire cannot carry
/// stale copy and the two cannot drift apart across a release.
class EligibilityPanel extends StatelessWidget {
  const EligibilityPanel({super.key, required this._eligibility});

  final TournamentEligibility _eligibility;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.eligibility;

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              Text(t.title, style: AppText.h3),
              const Spacer(),
              Pill(
                child: Text(
                  _eligibility.isJoined
                      ? t.registered
                      : _eligibility.isEligible
                      ? t.eligible
                      : t.toGo(count: _eligibility.remaining),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ..._eligibility.requirements.map(
            (requirement) => _RequirementRow(requirement: requirement),
          ),
          if (_eligibility.isJoined) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: Palette.green,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(t.youAreRegistered, style: AppText.caption),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RequirementRow extends StatelessWidget {
  const _RequirementRow({required this.requirement});

  final TournamentRequirement requirement;

  @override
  Widget build(BuildContext context) {
    final label = _label(context, requirement);
    final hint = requirement.isMet ? null : _hint(context, requirement);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Icon(
            requirement.isMet
                ? Icons.check_circle_rounded
                : Icons.error_outline_rounded,
            size: 16,
            color: requirement.isMet ? Palette.green : Palette.yellow,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(
                  label,
                  style: requirement.isMet
                      ? AppText.body
                      : AppText.bodyBold.copyWith(color: Palette.ink),
                ),
                if (hint != null) ...[
                  const SizedBox(height: 2),
                  Text(hint, style: AppText.captionFaint),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _label(BuildContext context, TournamentRequirement it) {
    final t = context.t.tournaments.eligibility.requirement;

    return switch (it.key) {
      .minGames => t.minGames(atLeast: it.atLeast ?? 0),
      .ratingRange => switch ((it.atLeast, it.atMost)) {
        (final int min, final int max) => t.ratingRange(
          atLeast: min,
          atMost: max,
        ),
        (final int min, null) => t.ratingFrom(atLeast: min),
        (null, final int max) => t.ratingUpTo(atMost: max),
        _ => t.unknown,
      },
      .minReputation => t.minReputation(atLeast: it.atLeast ?? 0),
      .clubMember => t.clubMember,
      .recordingConsent => t.recordingConsent,
      .balance => t.balance,
      .accountNotLocked => t.accountNotLocked,
      .reputationBand => t.reputationBand,
      .unknown => t.unknown,
    };
  }

  static String? _hint(BuildContext context, TournamentRequirement it) {
    final t = context.t.tournaments.eligibility.requirement;

    return switch (it.key) {
      .minGames => t.minGamesFix(
        current: it.current ?? 0,
        atLeast: it.atLeast ?? 0,
        missing: (it.atLeast ?? 0) - (it.current ?? 0),
      ),
      .ratingRange => t.ratingFix(current: it.current ?? 0),
      .minReputation => t.minReputationFix(current: it.current ?? 0),
      .recordingConsent => t.recordingConsentFix,
      .balance => t.balanceFix,
      .accountNotLocked => t.accountNotLockedFix,
      .reputationBand => t.reputationBandFix,
      .clubMember || .unknown => null,
    };
  }
}
