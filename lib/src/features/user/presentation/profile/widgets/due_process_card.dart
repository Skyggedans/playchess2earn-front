import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_card.dart';

/// The numbered "how a case is decided" steps (`.pf-modreq`).
///
/// Shared by the Reputation tab, which passes an [action] linking to the
/// Tribunal, and the fair-play rules dialog, which omits it — inside the lockout
/// takeover every route is replaced, so that link would dead-end.
class DueProcessCard extends StatelessWidget {
  const DueProcessCard({super.key, this.action});

  /// Shown under the steps. Null renders the steps alone.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final rep = context.t.user.profile.reputation;

    final steps = [rep.due1, rep.due2, rep.due3, rep.due4];

    return PfCard(
      title: rep.dueTitle,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          for (final (i, s) in steps.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: .start,
                children: [
                  _StepBadge(number: i + 1),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      s,
                      style: AppText.caption.copyWith(
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (action != null) ...[const SizedBox(height: 4), action!],
        ],
      ),
    );
  }
}

/// A due-process step tick (`.pf-modreq .ck.y`) — a green numbered badge.
class _StepBadge extends StatelessWidget {
  const _StepBadge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Palette.greenFill16,
        shape: .circle,
      ),
      child: Text(
        '$number',
        style: AppText.badge.copyWith(color: Palette.green, fontSize: 11),
      ),
    );
  }
}
