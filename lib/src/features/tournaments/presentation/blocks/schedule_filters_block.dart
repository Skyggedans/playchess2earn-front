import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_schedule_controller.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

/// The lobby's filter row: search, five dropdowns and the all ↔ joined toggle.
///
/// The mockup's four labels map onto stored columns rather than computed
/// predicates — "Game type" is the speed bucket, "Tournament from" is who runs
/// it — and prize model is exposed as a fifth chip, because on a money product
/// "is there anything to win" is the filter people actually reach for.
///
/// Search leads the row, as in the mockup. The mockup draws a bare magnifier
/// that opens nothing; this is the field it implies, and the only new part of
/// the path — the controller, the query parameter and the server's `q` were all
/// already there, with nothing calling them.
class ScheduleFiltersBlock extends ConsumerWidget {
  const ScheduleFiltersBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.filters;
    final state = ref.watch(tournamentScheduleControllerProvider);
    final controller = ref.read(tournamentScheduleControllerProvider.notifier);

    final filters = <Widget>[
      SizedBox(
        width: _searchWidth,
        child: SearchField(
          hintText: t.search,
          value: state.query ?? '',
          onSubmitted: controller.setQuery,
        ),
      ),
      _FilterDropdown<GameVariant>(
        label: t.variant,
        value: state.variant,
        options: GameVariant.values,
        labelOf: (variant) => variant.label(context),
        onChanged: controller.setVariant,
      ),
      _FilterDropdown<GameSpeedClass>(
        label: t.speed,
        value: state.speed,
        options: GameSpeedClass.values,
        labelOf: (speed) => speed.label(context),
        onChanged: controller.setSpeed,
      ),
      _FilterDropdown<TournamentDurationBand>(
        label: t.duration,
        value: state.duration,
        options: TournamentDurationBand.values,
        labelOf: (band) => switch (band) {
          .short => t.durationShort,
          .medium => t.durationMedium,
          .long => t.durationLong,
          .marathon => t.durationMarathon,
        },
        onChanged: controller.setDuration,
      ),
      _FilterDropdown<TournamentSource>(
        label: t.source,
        value: state.source,
        options: const [
          TournamentSource.platform,
          TournamentSource.community,
          TournamentSource.club,
        ],
        labelOf: (source) => switch (source) {
          .platform => context.t.tournaments.source.platform,
          .community => context.t.tournaments.source.community,
          .club => context.t.tournaments.source.club,
          .unknown => t.all,
        },
        onChanged: controller.setSource,
      ),
      _FilterDropdown<TournamentPrizeModel>(
        label: t.prizeModel,
        value: state.prizeModel,
        options: const [
          TournamentPrizeModel.free,
          TournamentPrizeModel.funded,
          TournamentPrizeModel.paidEntry,
        ],
        labelOf: (model) => switch (model) {
          .free => context.t.tournaments.prizeModel.free,
          .funded => context.t.tournaments.prizeModel.funded,
          .paidEntry => context.t.tournaments.prizeModel.paidEntry,
          .unknown => t.all,
        },
        onChanged: controller.setPrizeModel,
      ),
      _JoinedToggle(
        isJoinedOnly: state.isJoinedOnly,
        onChanged: (value) => controller.setJoinedOnly(isJoinedOnly: value),
      ),
    ];

    // Six controls wrap into three or four lines on a phone. The mockup makes
    // the row a single edge-to-edge scroller instead, so the schedule stays
    // where it was rather than being pushed down by its own filters.
    return AdaptiveArea(
      at: Breakpoints.phone,
      narrow: (_) => SingleChildScrollView(
        scrollDirection: .horizontal,
        child: Row(spacing: 8, children: filters),
      ),
      wide: (_) => Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: .center,
        children: filters,
      ),
    );
  }
}

/// Wide enough for a tournament name, narrow enough to leave the dropdowns on
/// the same line on a desktop window.
const _searchWidth = 220.0;

class _FilterDropdown<T> extends StatelessWidget {
  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.labelOf,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final List<T> options;
  final String Function(T) labelOf;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final all = context.t.tournaments.filters.all;

    return PopupMenuButton<T?>(
      onSelected: onChanged,
      tooltip: label,
      color: Palette.navy2,
      itemBuilder: (context) => [
        PopupMenuItem<T?>(child: Text(all)),
        ...options.map(
          (option) =>
              PopupMenuItem<T?>(value: option, child: Text(labelOf(option))),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: value == null ? Palette.navy2 : Palette.yellowFill08,
          borderRadius: AppRadii.brSm,
          border: Border.all(
            color: value == null ? Palette.line : Palette.lineStrong,
          ),
        ),
        child: Row(
          mainAxisSize: .min,
          children: [
            Text('$label: ', style: AppText.caption),
            Text(
              value == null ? all : labelOf(value as T),
              style: AppText.captionStrong,
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: Palette.inkFaint,
            ),
          ],
        ),
      ),
    );
  }
}

class _JoinedToggle extends StatelessWidget {
  const _JoinedToggle({required this.isJoinedOnly, required this.onChanged});

  final bool isJoinedOnly;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.filters;

    return Row(
      mainAxisSize: .min,
      children: [
        Text(
          t.showAll,
          style: AppText.caption.copyWith(
            color: isJoinedOnly ? Palette.inkFaint : Palette.ink,
          ),
        ),
        const SizedBox(width: 8),
        MiniSwitch(value: isJoinedOnly, onChanged: onChanged),
        const SizedBox(width: 8),
        Text(
          t.showJoined,
          style: AppText.caption.copyWith(
            color: isJoinedOnly ? Palette.yellow : Palette.inkFaint,
          ),
        ),
      ],
    );
  }
}
