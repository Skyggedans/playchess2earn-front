import 'package:boxicons/boxicons.dart';
import 'package:collection/collection.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart' hide NavigatorDtx;
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/core/widgets/common/pagination_bar.dart';
import 'package:playchess2earn/src/core/widgets/common/popup_menu.dart';
import 'package:playchess2earn/src/core/widgets/common/spacers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

/// Min pane width that fits the dense table (its `minWidth` of 600 plus
/// horizontal margins); below this the lobby falls back to a card list.
const double _tableMinWidth = 640;

class LobbyGrid extends ConsumerWidget {
  const LobbyGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lobbyAsync = ref.watch(lobbyProvider);

    return DefaultTextStyle(
      style: context.bodyMediumTextStyle!.copyWith(color: Colors.white),
      // Measure the lobby's own width once and drive every responsive choice
      // (table vs cards, and the nav bar's density) from it — not the window
      // size, which the bet sidebar can diverge from on wide screens.
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < _tableMinWidth;

          return Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              _NavigationBar(isNarrow: isNarrow),
              lobbyAsync.when(
                data: (lobby) => isNarrow
                    ? _CardList(data: lobby.page.content)
                    : SizedBox(
                        height: 500,
                        child: _Table(data: lobby.page.content),
                      ),
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => const SizedBox.shrink(),
                skipError: true,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CardList extends StatelessWidget {
  const _CardList({required this.data});

  final IList<Game> data;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const SizedBox.shrink();
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(8),
      itemCount: data.length,
      separatorBuilder: (_, _) => const Spacer8(),
      itemBuilder: (context, index) =>
          _GameCard(game: data[index], index: index),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({required this.game, required this.index});

  final Game game;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: index.isEven
          ? context.appColors.evenRowColor
          : context.appColors.oddRowColor,
      borderRadius: const BorderRadius.all(Radius.circular(8)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('/${game.id}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Row(
                children: [
                  Text(
                    '${game.position ?? ''}.',
                    style: context.bodyMediumTextStyle!.copyWith(
                      color: Colors.grey,
                    ),
                  ),
                  const Spacer8(),
                  Expanded(
                    child: Tooltip(
                      message: game.id,
                      child: UserTag(user: game.creator!),
                    ),
                  ),
                  const _Reputation(reputation: 9),
                ],
              ),
              const Spacer8(),
              Row(
                children: [
                  _TypeAndTime(game: game),
                  const Spacer(),
                  _RecordingMode(isEnabled: game.recordable),
                ],
              ),
              const Spacer8(),
              Row(
                children: [
                  _Awaiting(since: game.createdAt ?? DateTime.now()),
                  const Spacer(),
                  _GameAction(game: game),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavigationBar extends ConsumerWidget {
  const _NavigationBar({required this.isNarrow});

  final bool isNarrow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lobbyController = ref.watch(lobbyControllerProvider.notifier);
    final lobbyAsync = ref.watch(lobbyProvider);
    final sorting = ref.watch(lobbySortingSelectionProvider);

    return Container(
      decoration: BoxDecoration(
        color: context.appColors.backgroundSwatch.shade700,
        border: Border.symmetric(
          horizontal: BorderSide(color: context.backgroundColor),
        ),
      ),
      padding: const EdgeInsets.all(6),
      child: Wrap(
        alignment: .spaceBetween,
        crossAxisAlignment: .center,
        runSpacing: 8,
        children: [
          Row(
            mainAxisSize: .min,
            children: [
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.search),
                style: ButtonStyle(
                  backgroundColor: const WidgetStatePropertyAll(
                    Colors.transparent,
                  ),
                  iconColor: WidgetStatePropertyAll(context.colorSchemePrimary),
                  iconSize: const WidgetStatePropertyAll(26),
                ),
              ),
              const SizedBox(width: 20),
              PaginationBar(
                current: lobbyAsync.value?.page.number ?? 0,
                total: lobbyAsync.value?.page.totalPages ?? 0,
                onFirst: () => lobbyController.firstPage(),
                onPrevious: () => lobbyController.prevPage(),
                onNext: () => lobbyController.nextPage(),
                onLast: () => lobbyController.lastPage(),
              ),
            ],
          ),
          Row(
            mainAxisSize: .min,
            children: [
              // Drop the "Sort by" label when the pane is narrow to save
              // horizontal room; the menu's value already conveys the sort.
              if (!isNarrow) Text(context.t.lobby.lobbyGrid.sortBy),
              PopUpMenu(
                rememberSelection: true,
                value: sorting,
                customButton: SizedBox(
                  width: 140,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(
                      children: [
                        Text(
                          sorting != null
                              ? _getLabelForSorting(context, sorting)
                              : '',
                          style: context.bodyMediumTextStyle!.copyWith(
                            color: context.colorSchemePrimary,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Boxicons.bx_chevron_down,
                          size: 24,
                          color: context.colorSchemePrimary,
                        ),
                      ],
                    ),
                  ),
                ),
                items: LobbySorting.values,
                itemBuilder: (context, item) => Text(
                  _getLabelForSorting(context, item),
                  style: const TextStyle(fontSize: 14),
                ),
                onItemSelected: (value) {
                  lobbyController.sortBy(value);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getLabelForSorting(BuildContext context, LobbySorting sorting) =>
      switch (sorting) {
        .creator => context.t.lobby.lobbyGrid.playerColumn,
        .reputation => context.t.lobby.lobbyGrid.reputationColumn,
        .awaiting => context.t.lobby.lobbyGrid.awaitingColumn,
        .type => context.t.lobby.lobbyGrid.modeColumn,
        .recordable => context.t.lobby.lobbyGrid.recordableColumn,
        .bet => context.t.lobby.lobbyGrid.betColumn,
      };
}

class _Table extends StatelessWidget {
  const _Table({
    // ignore: unused_element
    required this.data,
  });

  final IList<Game> data;

  @override
  Widget build(BuildContext context) {
    final rows = data
        .mapIndexed(
          (index, game) => DataRow(
            color: WidgetStatePropertyAll(
              index.isEven
                  ? context.appColors.evenRowColor
                  : context.appColors.oddRowColor,
            ),
            cells: [
              DataCell(
                Text(
                  '${game.position ?? ''}.',
                  style: context.bodyMediumTextStyle!.copyWith(
                    color: Colors.grey,
                  ),
                ),
              ),
              DataCell(
                Tooltip(
                  message: game.id,
                  child: UserTag(user: game.creator!),
                ),
              ),
              const DataCell(_Reputation(reputation: 9)),
              DataCell(_Awaiting(since: game.createdAt ?? DateTime.now())),
              DataCell(_TypeAndTime(game: game)),
              DataCell(_RecordingMode(isEnabled: game.recordable)),
              DataCell(_GameAction(game: game)),
            ],
            onSelectChanged: (value) => context.go('/${game.id}'),
          ),
        )
        .toList();

    return DefaultTextStyle(
      style: context.bodyMediumTextStyle!.copyWith(color: Colors.white),
      child: DataTable2(
        fixedTopRows: 1,
        columnSpacing: 12,
        horizontalMargin: 12,
        minWidth: 600,
        dividerThickness: 0,
        rows: rows,
        showCheckboxColumn: false,
        columns: [
          const DataColumn2(label: SizedBox.shrink(), fixedWidth: 40),
          DataColumn2(
            label: _ColumnTitle(context.t.lobby.lobbyGrid.playerColumn),
            size: .L,
          ),
          DataColumn2(
            label: _ColumnTitle(context.t.lobby.lobbyGrid.reputationColumn),
            size: .S,
          ),
          DataColumn2(
            label: _ColumnTitle(context.t.lobby.lobbyGrid.awaitingColumn),
            size: .S,
          ),
          DataColumn2(
            label: _ColumnTitle(context.t.lobby.lobbyGrid.modeColumn),
            size: .S,
          ),
          DataColumn2(
            label: _ColumnTitle(context.t.lobby.lobbyGrid.recordableColumn),
            size: .S,
          ),
          DataColumn2(
            label: Center(
              child: _ColumnTitle(context.t.lobby.lobbyGrid.actionsColumn),
            ),
            size: .S,
          ),
        ],
      ),
    );
  }
}

class _GameAction extends ConsumerWidget {
  const _GameAction({required this.game});

  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUserAsync = ref.watch(currentUserProvider);

    return authUserAsync.maybeWhen(
      data: (user) {
        if (user == null) {
          return const SizedBox.shrink();
        }

        return game.creatorNickname == user.nickname
            ? const _BoostButton()
            : _BetButton(gameId: game.id, bet: game.bet);
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _BetButton extends ConsumerWidget {
  const _BetButton({
    // ignore: unused_element
    required this.gameId,
    required this.bet,
  });

  final String gameId;
  final Money bet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      height: 30,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(4)),
        gradient: LinearGradient(
          colors: [Color(0xfff13649), Color(0xff7a06bc)],
        ),
      ),
      child: SizedBox(
        child: FilledButton.icon(
          onPressed: () async {
            await ref.read(lobbyControllerProvider.notifier).acceptGame(gameId);

            if (context.mounted) context.go('/$gameId');
          },
          style: const ButtonStyle(
            backgroundColor: WidgetStatePropertyAll(Colors.transparent),
          ),
          icon: const Icon(Boxicons.bx_dollar_circle, size: 20),
          label: Text(
            bet.format(bet.decimalPart == BigInt.zero ? '0' : '0.00'),
            style: context.bodyMediumTextStyle!.copyWith(color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _BoostButton extends StatelessWidget {
  const _BoostButton();

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: context.t.lobby.lobbyGrid.increasePosition,
      child: FilledButton.icon(
        onPressed: () {},
        icon: const Icon(Boxicons.bx_chevrons_up),
        label: Text(context.t.lobby.lobbyGrid.boost),
      ),
    );
  }
}

class _ColumnTitle extends StatelessWidget {
  const _ColumnTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: context.bodyMediumTextStyle!.copyWith(
        color: context.appColors.columnTitleColor,
      ),
    );
  }
}

class _Awaiting extends HookWidget {
  const _Awaiting({
    // ignore: unused_element
    required this.since,
  });

  final DateTime since;

  @override
  Widget build(BuildContext context) {
    final time = useState(DateTime.now().difference(since));

    useInterval(() {
      time.value = DateTime.now().difference(since);
    }, const Duration(seconds: 5));

    return Row(
      children: [
        const Icon(Boxicons.bx_time, color: Colors.grey),
        const Spacer6(),
        Text(
          formatDurationInHhMm(time.value),
          style: context.bodyMediumTextStyle!.copyWith(color: Colors.white),
        ),
      ],
    );
  }
}

class _Reputation extends StatelessWidget {
  const _Reputation({
    // ignore: unused_element
    required this.reputation,
  });

  final int reputation;

  @override
  Widget build(BuildContext context) {
    final color = switch (reputation) {
      >= 0 && <= 1 => context.colorScheme.error,
      >= 2 && <= 5 => context.appColors.warningColor,
      >= 6 && <= 8 => Colors.white,
      _ => context.appColors.okColor,
    };

    return Container(
      decoration: ShapeDecoration(
        color: Colors.white.withAlpha(30),
        shape: const StadiumBorder(),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        '$reputation/10',
        style: context.bodyMediumTextStyle!.copyWith(color: color),
      ),
    );
  }
}

class _TypeAndTime extends StatelessWidget {
  const _TypeAndTime({
    // ignore: unused_element
    required this.game,
  });

  final Game game;

  @override
  Widget build(BuildContext context) {
    return IconTheme(
      data: context.iconTheme.copyWith(color: Colors.white),
      child: Row(
        mainAxisSize: .min,
        children: [
          GameVariantIcon(variant: game.variant, size: 14, color: Colors.white),
          const Spacer6(),
          GameTimeLimitIcon(timeLimit: game.timeLimit),
          if (game.timeLimit == .limited)
            GameTimesShort(time: game.time, timeIncrement: game.timeIncrement),
        ],
      ),
    );
  }
}

class _RecordingMode extends StatelessWidget {
  const _RecordingMode({
    // ignore: unused_element
    required this.isEnabled,
  });

  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: ShapeDecoration(
        color: context.appColors.backgroundSwatch.shade500,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
        ),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        mainAxisSize: .min,
        children: [
          Icon(isEnabled ? Boxicons.bx_camera : Boxicons.bx_camera_off),
          const Spacer6(),
          Text(
            'Rec',
            style: context.labelMediumTextStyle!.copyWith(color: Colors.white),
          ),
        ],
      ),
    );
  }
}
