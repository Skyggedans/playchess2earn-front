import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/reputation_band_ui.dart';

/// A player's public reputation, as a tappable pill that opens a card
/// explaining the band.
///
/// The lobby's column used to show a fair-play score. There is no such number
/// to show: the fair-play engine's output is deliberately never public, so what
/// a row can honestly carry is the 0–100 trust score every profile already
/// shows. A null [_reputation] means the row arrived without one (realtime
/// frames from an older backend) and renders as a muted dash rather than
/// inventing a value.
///
/// It lives in the user feature, not the lobby, because the lobby is no longer
/// the only place that shows it — the live cards do too.
class ReputationPill extends HookWidget {
  const ReputationPill({
    super.key,
    required this._reputation,
    this._isDense = false,
  });

  final int? _reputation;
  final bool _isDense;

  @override
  Widget build(BuildContext context) {
    // Hooks first, unconditionally: a row whose reputation arrives late flips
    // this from null to a score, and an early return above them would change
    // the hook count between builds.
    final controller = useMemoized(OverlayPortalController.new);
    final groupId = useMemoized(Object.new);
    final score = _reputation;

    if (score == null) {
      return _PillBody(score: null, color: Palette.inkFaint, isDense: _isDense);
    }

    final band = ReputationBand.of(score);

    return RawFlexDropDown(
      controller: controller,
      targetAnchor: Alignment.bottomLeft,
      offset: const Offset(0, 6),
      buttonBuilder: (context, onTap) => TapRegion(
        groupId: groupId,
        child: GestureDetector(
          onTap: onTap,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: _PillBody(
              score: score,
              color: band.color,
              isDense: _isDense,
            ),
          ),
        ),
      ),
      menuBuilder: (context, _) => TapRegion(
        groupId: groupId,
        onTapOutside: (_) => controller.hide(),
        child: _ReputationCard(score: score, band: band),
      ),
    );
  }
}

/// The pill itself, with no behaviour — shared by the tappable and the
/// unknown-score renders.
class _PillBody extends StatelessWidget {
  const _PillBody({
    required this.score,
    required this.color,
    required this.isDense,
  });

  final int? score;
  final Color color;
  final bool isDense;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isDense ? 7 : 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .16),
        borderRadius: const BorderRadius.all(Radius.circular(999)),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          Icon(Icons.shield_outlined, size: 12, color: color),
          const SizedBox(width: 6),
          Text(
            score == null ? '—' : '$score',
            style: AppText.captionStrong.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// The popover: the score, its band, and what that band means for the account.
class _ReputationCard extends StatelessWidget {
  const _ReputationCard({required this.score, required this.band});

  final int score;
  final ReputationBand band;

  @override
  Widget build(BuildContext context) {
    final rep = context.t.user.reputationPill;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: 280,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Palette.navy2,
          borderRadius: AppRadii.brMd,
          border: Border.all(color: Palette.lineStrong),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: band.color, shape: .circle),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    rep.heading(score: score, band: band.label(context)),
                    style: AppText.bodyStrong,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              band.perks(context),
              style: AppText.caption.copyWith(height: 1.45),
            ),
            const SizedBox(height: 10),
            Text(
              rep.footnote,
              style: AppText.captionFaint.copyWith(height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
