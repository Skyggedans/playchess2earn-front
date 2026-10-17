import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/tournaments/integration/providers.dart';
import 'package:playchess2earn/src/features/tournaments/integration/tournaments_adapter.dart';

/// The brand's running arena, featured above the list.
///
/// Only the first live row is featured; the page drops it from the list so a
/// tournament is never named twice, and any other live row stays where it was.
/// Joining reads the arena itself (`tournamentProvider`) rather than the brand
/// page's row, because only the arena knows whether this viewer is already in
/// it and whether late entry is still open.
class FeaturedLiveBlock extends HookConsumerWidget {
  const FeaturedLiveBlock({
    super.key,
    required this.live,
    required this.slug,
    required this.accent,
  });

  final List<SponsorEvent> live;

  /// The brand's slug, so a guest's sign-in comes back to this page.
  final String slug;
  final String? accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (live.isEmpty) return const SizedBox.shrink();

    final t = context.t.sponsor.featured;
    final event = live.first;
    final tone = accentOf(accent);
    final ink = onAccent(tone);
    final isWide = MediaQuery.sizeOf(context).width > Breakpoints.phone;
    final isBusy = useState(false);
    final tournament = ref.watch(tournamentProvider(event.id)).value;
    final canJoin =
        tournament != null && !tournament.isJoined && tournament.isLateJoinOpen;

    Future<void> join() async {
      if (isBusy.value) return;

      if (ref.read(currentUserProvider).value == null) {
        SignInRoute(from: SponsorRoute(slug).location).go(context);

        return;
      }

      isBusy.value = true;

      try {
        final isConfirmed = await showTournamentJoinDialog(
          context,
          tournament: tournament!,
        );

        if (!context.mounted) return;

        if (isConfirmed) await joinTournamentFromWidget(ref, event.id);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.t.tournaments.errors.join)),
          );
        }
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    final info = _Info(event: event, ink: ink);

    final pool = CoinAmount(
      amount: formatSponsorMoney(event.pool),
      size: 22,
      style: AppText.h2.copyWith(color: isWide ? Palette.yellow : ink),
    );

    final buttons = Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        GhostButton(
          key: E2eKeys.sponsorFeaturedWatch,
          onPressed: () => TournamentRoute(event.id).go(context),
          child: Text(t.watch),
        ),
        if (canJoin)
          GoldButton(
            key: E2eKeys.sponsorFeaturedJoin,
            onPressed: join,
            child: Text(t.joinNow),
          ),
      ],
    );

    return Container(
      key: E2eKeys.sponsorFeaturedLive,
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      decoration: BoxDecoration(
        gradient: brandBandGradient(tone, isSplit: isWide),
        borderRadius: AppRadii.brLg,
      ),
      child: isWide
          ? Row(
              children: [
                Expanded(child: info),
                const SizedBox(width: 22),
                Column(
                  crossAxisAlignment: .end,
                  mainAxisSize: .min,
                  children: [pool, const SizedBox(height: 10), buttons],
                ),
              ],
            )
          : Column(
              crossAxisAlignment: .start,
              children: [
                info,
                const SizedBox(height: 14),
                pool,
                const SizedBox(height: 14),
                buttons,
              ],
            ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.event, required this.ink});

  final SponsorEvent event;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.featured;
    final endsAt = event.endsAt;
    final timeControl = formatTimeControl(
      event.timeBaseMs,
      event.timeIncrementMs,
    );

    final count = formatSponsorCount(event.players);
    final left = endsAt == null ? null : formatTimeLeft(endsAt, DateTime.now());

    final facts = switch ((endsAt, left)) {
      (null, _) => t.factsNoEnd(timeControl: timeControl, count: count),
      (_, null) => t.factsEndingNow(timeControl: timeControl, count: count),
      (_, final time?) => t.facts(
        timeControl: timeControl,
        time: time,
        count: count,
      ),
    };

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        _LivePill(label: t.liveNow),
        const SizedBox(height: 9),
        Text(event.name, style: AppText.h2.copyWith(color: ink)),
        const SizedBox(height: 4),
        Text(facts, style: AppText.captionStrong.copyWith(color: ink)),
      ],
    );
  }
}

/// `LIVE NOW` on navy, with a dot that pulses unless the viewer asked the
/// system for less motion.
class _LivePill extends HookWidget {
  const _LivePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final isStill = MediaQuery.disableAnimationsOf(context);
    final pulse = useAnimationController(
      duration: const Duration(milliseconds: 900),
    );

    useEffect(() {
      if (isStill) {
        pulse.stop();
      } else {
        pulse.repeat(reverse: true);
      }

      return null;
    }, [isStill]);

    const dot = DecoratedBox(
      decoration: BoxDecoration(color: Palette.red, shape: .circle),
      child: SizedBox.square(dimension: 7),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Palette.navy0,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
        child: Row(
          mainAxisSize: .min,
          children: [
            isStill
                ? dot
                : FadeTransition(
                    opacity: Tween<double>(begin: 0.3, end: 1).animate(pulse),
                    child: dot,
                  ),
            const SizedBox(width: 7),
            Text(label, style: AppText.badge.copyWith(color: Palette.ink)),
          ],
        ),
      ),
    );
  }
}
