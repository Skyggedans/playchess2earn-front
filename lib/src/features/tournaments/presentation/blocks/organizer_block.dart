import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

/// What the organizer can still do about their own tournament.
///
/// Only cancellation, and only before it starts. Once the arena is running the
/// field has been paired around it and money may already have moved, so pulling
/// it would take back results players earned — the honest control at that point
/// is none.
class OrganizerBlock extends HookConsumerWidget {
  const OrganizerBlock({super.key, required this._tournament});

  final Tournament _tournament;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.organizer;
    final isBusy = useState(false);

    if (_tournament.status != .scheduled) return const SizedBox.shrink();

    Future<void> cancel() async {
      final isConfirmed = await _confirm(context, _tournament);

      if (!isConfirmed || isBusy.value) return;

      isBusy.value = true;

      try {
        await ref.read(cancelTournamentUseCaseProvider).call(_tournament.id);

        ref.invalidate(tournamentProvider(_tournament.id));
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(t.cancelFailed)));
        }
      } finally {
        isBusy.value = false;
      }
    }

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(t.title, style: AppText.h3),
                const SizedBox(height: 4),
                Text(t.subtitle, style: AppText.captionFaint),
              ],
            ),
          ),
          GhostButton(
            onPressed: isBusy.value ? null : cancel,
            child: Text(t.cancel),
          ),
        ],
      ),
    );
  }

  static Future<bool> _confirm(
    BuildContext context,
    Tournament tournament,
  ) async {
    final t = context.t.tournaments.organizer;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Palette.overlayScrim,
      // The builder's own context, not the caller's: `showDialog` puts the
      // route on the root navigator, while the page this block sits on belongs
      // to the shell navigator. Popping the outer context would resolve to the
      // shell and take the page down instead of the dialog.
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Palette.navy1,
        title: Text(t.confirmTitle, style: AppText.h3),
        content: Text(
          tournament.prize.pool > 0
              ? t.confirmBodyPaid(amount: formatMoney(tournament.prize.pool))
              : t.confirmBody,
          style: AppText.bodyDim,
        ),
        actions: [
          GhostButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(t.keep),
          ),
          GoldButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(t.confirmCancel),
          ),
        ],
      ),
    );

    return confirmed ?? false;
  }
}
