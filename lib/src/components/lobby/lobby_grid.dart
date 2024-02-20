import 'package:boxicons/boxicons.dart';
import 'package:collection/collection.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/components/icons/icons.dart';
import 'package:playchess2earn/src/components/user/user.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class LobbyGrid extends ConsumerWidget {
  const LobbyGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(lobbyProvider);

    return SizedBox(
      height: 600,
      child: Theme(
        data: context.theme.copyWith(
          iconTheme: context.theme.iconTheme.copyWith(
            size: 14,
            color: Colors.white,
          ),
        ),
        child: DefaultTextStyle(
          style: context.bodyMediumTextStyle!.copyWith(
            color: Colors.white,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _NavigationBar(),
              SizedBox(
                height: 500,
                child: switch (page) {
                  AsyncData(value: final lobby) => _Table(
                      data: lobby.page.content,
                    ),
                  AsyncLoading() => const Center(
                      child: CircularProgressIndicator(),
                    ),
                  _ => const SizedBox.shrink(),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavigationBar extends HookConsumerWidget {
  const _NavigationBar({
    // ignore: unused_element
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lobbyController = ref.watch(lobbyControllerProvider.notifier);
    final lobby = ref.watch(lobbyProvider);
    final sorting = useState<LobbySorting?>(null);

    return Container(
      decoration: BoxDecoration(
        color: context.appColors.backgroundSwatch.shade700,
        border: Border.symmetric(
          horizontal: BorderSide(
            color: context.backgroundColor,
          ),
        ),
      ),
      padding: const EdgeInsets.all(6),
      child: Row(
        children: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.search),
            style: ButtonStyle(
              backgroundColor:
                  const MaterialStatePropertyAll(Colors.transparent),
              iconColor: MaterialStatePropertyAll(context.primaryColor),
              iconSize: const MaterialStatePropertyAll(26),
            ),
          ),
          const SizedBox(
            width: 20,
          ),
          PaginationBar(
            current: lobby.value?.page.number ?? 0,
            total: lobby.value?.page.totalPages ?? 0,
            onFirst: () => lobbyController.firstPage(),
            onPrevious: () => lobbyController.prevPage(),
            onNext: () => lobbyController.nextPage(),
            onLast: () => lobbyController.lastPage(),
          ),
          const Spacer(),
          Text(context.l10n.lobbyGrid_sortBy),
          PopUpMenu(
            rememberSelection: true,
            customButton: SizedBox(
              width: 140,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    Text(
                      sorting.value != null
                          ? _getLabelForSorting(context, sorting.value!)
                          : '',
                      style: context.bodyMediumTextStyle!.copyWith(
                        color: context.primaryColor,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Boxicons.bx_chevron_down,
                      size: 24,
                      color: context.primaryColor,
                    ),
                  ],
                ),
              ),
            ),
            items: LobbySorting.values,
            itemBuilder: (context, item) => Text(
              _getLabelForSorting(context, item),
              style: const TextStyle(
                fontSize: 14,
              ),
            ),
            onItemSelected: (value) {
              sorting.value = value;
              ref.read(lobbyControllerProvider.notifier).sortBy(value);
            },
          ),
        ],
      ),
    );
  }

  String _getLabelForSorting(BuildContext context, LobbySorting sorting) =>
      switch (sorting) {
        LobbySorting.creator => context.l10n.lobbyGrid_playerColumn,
        LobbySorting.reputation => context.l10n.lobbyGrid_reputationColumn,
        LobbySorting.awaiting => context.l10n.lobbyGrid_awaitingColumn,
        LobbySorting.mode => context.l10n.lobbyGrid_modeColumn,
        LobbySorting.recordable => context.l10n.lobbyGrid_recordableColumn,
        LobbySorting.bet => context.l10n.lobbyGrid_betColumn,
      };
}

class _SortingMenu extends HookWidget {
  const _SortingMenu({
    // ignore: unused_element
    super.key,
    required this.onChanged,
  });

  final void Function(LobbySorting? value) onChanged;

  String _getLabelForVariant(BuildContext context, LobbySorting sorting) =>
      switch (sorting) {
        LobbySorting.creator => context.l10n.lobbyGrid_playerColumn,
        LobbySorting.reputation => context.l10n.lobbyGrid_reputationColumn,
        LobbySorting.awaiting => context.l10n.lobbyGrid_awaitingColumn,
        LobbySorting.mode => context.l10n.lobbyGrid_modeColumn,
        LobbySorting.recordable => context.l10n.lobbyGrid_recordableColumn,
        LobbySorting.bet => context.l10n.lobbyGrid_betColumn,
      };

  @override
  Widget build(BuildContext context) {
    final selectedValue = useState<LobbySorting?>(null);

    return DropdownButtonHideUnderline(
      child: DropdownButton2<LobbySorting>(
        isExpanded: true,
        value: selectedValue.value,
        onChanged: (LobbySorting? value) {
          selectedValue.value = value;
          onChanged(value);
        },
        customButton: SizedBox(
          width: 140,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                Text(
                  selectedValue.value != null
                      ? _getLabelForVariant(context, selectedValue.value!)
                      : '',
                  style: context.bodyMediumTextStyle!.copyWith(
                    color: context.primaryColor,
                  ),
                ),
                const Spacer(),
                Icon(
                  Boxicons.bx_chevron_down,
                  size: 24,
                  color: context.primaryColor,
                ),
              ],
            ),
          ),
        ),
        items: LobbySorting.values
            .map(
              (LobbySorting item) => DropdownMenuItem<LobbySorting>(
                value: item,
                child: Text(
                  _getLabelForVariant(context, item),
                  style: const TextStyle(
                    fontSize: 14,
                  ),
                ),
              ),
            )
            .toList(),
        buttonStyleData: const ButtonStyleData(
          padding: EdgeInsets.symmetric(horizontal: 10),
          height: 40,
          width: 140,
        ),
        dropdownStyleData: DropdownStyleData(
          decoration: BoxDecoration(
            color: context.appColors.backgroundSwatch.shade800,
            borderRadius: BorderRadius.circular(4),
          ),
          padding: const EdgeInsets.all(6),
        ),
        iconStyleData: IconStyleData(
          icon: const Icon(Boxicons.bx_chevron_down),
          iconEnabledColor: context.primaryColor,
        ),
        menuItemStyleData: MenuItemStyleData(
          height: 30,
          overlayColor: MaterialStatePropertyAll(context.primaryColor),
          selectedMenuItemBuilder: (context, child) => DefaultTextStyle(
            style: context.bodyMediumTextStyle!.copyWith(
              color: context.primaryColor,
            ),
            child: child,
          ),
        ),
        style: context.bodyMediumTextStyle!.copyWith(
          color: Colors.white,
        ),
      ),
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({
    // ignore: unused_element
    super.key,
    required this.data,
  });

  final IList<Game> data;

  @override
  Widget build(BuildContext context) {
    final rows = data
        .mapIndexed(
          (index, game) => DataRow(
            color: MaterialStatePropertyAll(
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
                  child: _Player(
                    nickName: game.creatorNickname ?? '',
                    rating: 1000,
                  ),
                ),
              ),
              const DataCell(
                _Reputation(
                  reputation: 9,
                ),
              ),
              DataCell(
                _Awaiting(
                  since: game.createdAt ?? DateTime.now(),
                ),
              ),
              DataCell(
                _TypeAndTime(
                  gameVariant: game.variant,
                  gameTime: game.timeLimit,
                ),
              ),
              DataCell(
                _RecordingMode(
                  isEnabled: game.recordable,
                ),
              ),
              DataCell(
                _GameAction(
                  game: game,
                ),
              ),
            ],
            onSelectChanged: (value) {
              context.go('/game/${game.id}');
            },
          ),
        )
        .toList();

    return DefaultTextStyle(
      style: context.bodyMediumTextStyle!.copyWith(
        color: Colors.white,
      ),
      child: DataTable2(
        fixedTopRows: 1,
        columnSpacing: 12,
        horizontalMargin: 12,
        minWidth: 600,
        dividerThickness: 0,
        rows: rows,
        showCheckboxColumn: false,
        columns: [
          const DataColumn2(
            label: SizedBox.shrink(),
            fixedWidth: 40,
          ),
          DataColumn2(
            label: _ColumnTitle(context.l10n.lobbyGrid_playerColumn),
            size: ColumnSize.L,
          ),
          DataColumn2(
            label: _ColumnTitle(context.l10n.lobbyGrid_reputationColumn),
            size: ColumnSize.S,
          ),
          DataColumn2(
            label: _ColumnTitle(context.l10n.lobbyGrid_awaitingColumn),
            size: ColumnSize.S,
          ),
          DataColumn2(
            label: _ColumnTitle(context.l10n.lobbyGrid_modeColumn),
            size: ColumnSize.S,
          ),
          DataColumn2(
            label: _ColumnTitle(context.l10n.lobbyGrid_recordableColumn),
            size: ColumnSize.S,
          ),
          DataColumn2(
            label: Center(
              child: _ColumnTitle(context.l10n.lobbyGrid_actionsColumn),
            ),
            size: ColumnSize.S,
          ),
        ],
      ),
    );
  }
}

class _GameAction extends ConsumerWidget {
  const _GameAction({
    super.key,
    required this.game,
  });

  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUser = ref.watch(authControllerProvider);

    return switch (authUser) {
      AsyncData(value: final user) => game.creatorNickname == user?.nickname
          ? const _BoostButton()
          : _BetButton(
              gameId: game.id,
              bet: game.bet,
            ),
      _ => const SizedBox.shrink(),
    };
  }
}

class _BetButton extends ConsumerWidget {
  const _BetButton({
    // ignore: unused_element
    super.key,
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
          colors: [
            Color(0xfff13649),
            Color(0xff7a06bc),
          ],
        ),
      ),
      child: SizedBox(
        child: FilledButton.icon(
          onPressed: () async {
            await ref.read(lobbyControllerProvider.notifier).acceptGame(gameId);
          },
          style: const ButtonStyle(
            backgroundColor: MaterialStatePropertyAll(Colors.transparent),
          ),
          icon: const Icon(
            Boxicons.bx_dollar_circle,
            size: 20,
          ),
          label: Text(
            bet.format(bet.decimalPart == BigInt.zero ? '0' : '0.00'),
            style: context.bodyMediumTextStyle!.copyWith(
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _BoostButton extends StatelessWidget {
  const _BoostButton({
    // ignore: unused_element
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: () {},
      icon: const Icon(Boxicons.bx_chevrons_up),
      label: const Text('Boost'),
    );
  }
}

class _Player extends StatelessWidget {
  const _Player({
    // ignore: unused_element
    super.key,
    required this.nickName,
    required this.rating,
  });

  final String nickName;
  final int rating;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const UserAvatar(),
        const Spacer6(),
        Text(
          nickName,
          style: context.bodyMediumTextStyle!.copyWith(
            color: Colors.white,
          ),
        ),
        const Spacer6(),
        Container(
          decoration: ShapeDecoration(
            color: context.primaryColor,
            shape: const StadiumBorder(),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 4,
          ),
          child: Text(
            rating.toString(),
            style: context.labelSmallTextStyle!.copyWith(
              color: context.backgroundColor,
            ),
          ),
        )
      ],
    );
  }
}

class _ColumnTitle extends StatelessWidget {
  const _ColumnTitle(
    this.text, {
    // ignore: unused_element
    super.key,
  });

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
    super.key,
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
        const Icon(
          Boxicons.bx_time,
          color: Colors.grey,
        ),
        const Spacer6(),
        Text(
          formatDurationInHhMm(time.value),
          style: context.bodyMediumTextStyle!.copyWith(
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _Reputation extends StatelessWidget {
  const _Reputation({
    // ignore: unused_element
    super.key,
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
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
      ),
      child: Text(
        '$reputation/10',
        style: context.bodyMediumTextStyle!.copyWith(
          color: color,
        ),
      ),
    );
  }
}

class _TypeAndTime extends StatelessWidget {
  const _TypeAndTime({
    // ignore: unused_element
    super.key,
    required this.gameVariant,
    required this.gameTime,
  });

  final GameTimeLimit gameTime;
  final GameVariant gameVariant;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GameVariantIcon(
          gameVariant: gameVariant,
          size: 14,
          color: Colors.white,
        ),
        const Spacer6(),
        GameTimeIcon(
          gameTime: gameTime,
        ),
      ],
    );
  }
}

class _RecordingMode extends StatelessWidget {
  const _RecordingMode({
    // ignore: unused_element
    super.key,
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
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isEnabled ? Boxicons.bx_camera : Boxicons.bx_camera_off),
          const Spacer6(),
          Text(
            'Rec',
            style: context.labelMediumTextStyle!.copyWith(
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
