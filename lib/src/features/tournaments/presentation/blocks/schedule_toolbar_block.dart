import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_schedule_controller.dart';

/// Day / Week / Month, the date stepper, and list ↔ timeline.
class ScheduleToolbarBlock extends ConsumerWidget {
  const ScheduleToolbarBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments;
    final state = ref.watch(tournamentScheduleControllerProvider);
    final controller = ref.read(tournamentScheduleControllerProvider.notifier);

    final view = _Segmented(
      options: [
        (TournamentScheduleView.day, t.view.day),
        (TournamentScheduleView.week, t.view.week),
        (TournamentScheduleView.month, t.view.month),
      ],
      selected: state.view,
      onSelected: controller.setView,
    );

    final dates = _DateStepper(
      label: _windowLabel(context, state),
      onPrevious: () => controller.step(-1),
      onNext: () => controller.step(1),
      onToday: controller.today,
    );

    // A month is a calendar; there is no list form of it, so the layout switch
    // is simply absent rather than present and inert.
    final layout = state.view == .month
        ? null
        : _Segmented(
            options: [
              (TournamentScheduleLayout.list, t.layout.list),
              (TournamentScheduleLayout.timeline, t.layout.timeline),
            ],
            selected: state.layout,
            onSelected: controller.setLayout,
          );

    return AdaptiveArea(
      at: Breakpoints.phone,
      // The mockup gives the date navigation its own full-width row on a phone,
      // with the arrows pushed to the edges — wrapped in among the segments it
      // lands wherever there happens to be room.
      narrow: (_) => Column(
        crossAxisAlignment: .stretch,
        children: [
          // A Wrap, not a Row: the two switches do not fit one line of a
          // 390 px phone, and a row pushed "Timeline" off the right edge of
          // the page (EG-721). Side by side where there is room, the second
          // under the first where there is not.
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: .spaceBetween,
            children: [view, ?layout],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: .spaceBetween,
            children: [Flexible(child: dates)],
          ),
        ],
      ),
      wide: (_) => Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: .center,
        children: [view, dates, ?layout],
      ),
    );
  }

  static String _windowLabel(
    BuildContext context,
    TournamentScheduleState state,
  ) {
    final from = state.from;

    return switch (state.view) {
      .day => _day(from),
      .week =>
        '${_day(from)} – ${_day(state.to.subtract(const Duration(days: 1)))}',
      .month => '${_month(from.month)} ${from.year}',
    };
  }

  static String _day(DateTime at) => '${at.day} ${_month(at.month)}';

  static String _month(int month) => const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ][month - 1];
}

class _Segmented<T> extends StatelessWidget {
  const _Segmented({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brSm,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        mainAxisSize: .min,
        children: options
            .map(
              (option) => GestureDetector(
                onTap: () => onSelected(option.$1),
                behavior: .opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: option.$1 == selected ? Palette.navy4 : null,
                    borderRadius: AppRadii.brSm,
                  ),
                  child: Text(
                    option.$2,
                    style: AppText.captionStrong.copyWith(
                      color: option.$1 == selected
                          ? Palette.ink
                          : Palette.inkDim,
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _DateStepper extends StatelessWidget {
  const _DateStepper({
    required this.label,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final String label;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      children: [
        IconButton(
          onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left_rounded),
          color: Palette.inkDim,
          tooltip: MaterialLocalizations.of(context).previousPageTooltip,
        ),
        GestureDetector(
          onTap: onToday,
          behavior: .opaque,
          child: Row(
            mainAxisSize: .min,
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 15,
                color: Palette.yellow,
              ),
              const SizedBox(width: 8),
              Text(label, style: AppText.bodyBold),
            ],
          ),
        ),
        IconButton(
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right_rounded),
          color: Palette.inkDim,
          tooltip: MaterialLocalizations.of(context).nextPageTooltip,
        ),
      ],
    );
  }
}
