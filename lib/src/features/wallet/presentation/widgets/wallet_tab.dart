import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/providers/file_saver.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/deposit_bits.dart';
import 'package:playchess2earn/src/features/wallet/presentation/withdrawal_status_view.dart';

typedef _HistoryRow = ({
  /// The withdrawal's id — null on a deposit. Keys the row for E2E.
  int? withdrawalId,
  DateTime? at,
  bool isDeposit,
  WalletNetwork network,
  WalletToken token,
  double signedAmount,
  String status,
  DepositTone statusTone,
  String? txHash,

  /// Where this chain's transactions can be looked at, with `{tx}` for the
  /// hash. Empty when this deployment has no explorer for it.
  String explorerTxUrl,

  /// Confirmations so far and the count needed, on a deposit still gathering
  /// them. Null once there is nothing left to wait for.
  ({int done, int total})? progress,

  /// Why the money did not move — the server's reason on a refused withdrawal.
  /// Null when there is nothing to explain.
  String? note,
});

/// The Wallet tab: on-chain money movement only — deposit and withdraw actions
/// plus the deposits & withdrawals history. Own-profile only.
class WalletTab extends ConsumerWidget {
  const WalletTab({super.key, required this.userId});

  final int? userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet;

    if (userId == null) {
      return _Status(child: PfMuted(t.walletTab.signIn));
    }

    final depositsAsync = ref.watch(walletDepositsProvider);
    final withdrawalsAsync = ref.watch(walletWithdrawalsProvider);
    final networksAsync = ref.watch(walletNetworksProvider);
    final isLoading =
        depositsAsync.asData == null &&
        withdrawalsAsync.asData == null &&
        (depositsAsync.isLoading || withdrawalsAsync.isLoading);
    final isFailed =
        (depositsAsync.hasError && !depositsAsync.hasValue) ||
        (withdrawalsAsync.hasError && !withdrawalsAsync.hasValue);

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            spacing: 10,
            children: [
              GoldButton(
                onPressed: () => const WalletDepositRoute().push<void>(context),
                child: Text(t.walletTab.addFunds),
              ),
              GhostButton(
                onPressed: () =>
                    const WalletWithdrawRoute().push<void>(context),
                child: Text(t.walletTab.withdraw),
              ),
            ],
          ),
          const SizedBox(height: 18),
          // A half of the history that failed to load is not an empty half: the
          // whole card says so rather than show the other half as complete
          // (EG-712).
          if (isFailed)
            PfError(
              t.walletTab.loadFailed,
              onRetry: () => ref
                ..invalidate(walletDepositsProvider)
                ..invalidate(walletWithdrawalsProvider),
            )
          else
            _HistoryCard(
              deposits: depositsAsync.asData?.value ?? const [],
              withdrawals: withdrawalsAsync.asData?.value ?? const [],
              networks: networksAsync.asData?.value ?? const [],
              isLoading: isLoading,
            ),
          const SizedBox(height: 18),
          Text(
            t.walletTab.disclaimer,
            style: AppText.caption.copyWith(
              color: Palette.inkFaint,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Center(child: child),
    );
  }
}

enum _HistoryFilter { all, deposits, withdrawals }

/// Below this the five columns would squeeze each other, so the card keeps
/// its tiles.
const _tableMinWidth = 600.0;

Key? _rowKey(_HistoryRow row) => row.withdrawalId == null
    ? null
    : E2eKeys.walletHistoryWithdrawal(row.withdrawalId!);

String _networkLabel(BuildContext context, WalletNetwork network) {
  final t = context.t.wallet;

  return switch (network) {
    .eth => t.network.eth,
    .trx => t.network.trx,
  };
}

/// "Credited" with its count while a deposit is still gathering confirmations.
String _statusText(_HistoryRow row) => row.progress == null
    ? row.status
    : '${row.status} · ${row.progress!.done}/${row.progress!.total}';

/// The hash, shortened, with the explorer arrow — or a dash when the money has
/// not hit the chain.
class _TxCell extends StatelessWidget {
  const _TxCell({required this.row});

  final _HistoryRow row;

  @override
  Widget build(BuildContext context) {
    final hash = row.txHash;

    if (hash == null || hash.isEmpty) {
      return Text(
        '—',
        style: AppText.caption.copyWith(color: Palette.inkFaint),
      );
    }

    return Wrap(
      spacing: 6,
      crossAxisAlignment: .center,
      children: [
        Text(
          walletShortHash(hash),
          style: AppText.caption.copyWith(
            fontFamily: 'monospace',
            color: Palette.inkDim,
          ),
        ),
        DepositExplorerLink(
          txHash: hash,
          urlTemplate: row.explorerTxUrl,
          isCompact: true,
        ),
      ],
    );
  }
}

class _HistoryHeader extends StatelessWidget {
  const _HistoryHeader();

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.walletTab;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: Palette.line),
          bottom: BorderSide(color: Palette.line),
        ),
      ),
      child: Row(
        children: [
          for (final (flex, label) in [
            (_dateFlex, t.colDate),
            (_networkFlex, t.colNetwork),
            (_amountFlex, t.colAmount),
            (_statusFlex, t.colStatus),
            (_txFlex, t.colTx),
          ])
            Expanded(
              flex: flex,
              child: Text(
                label,
                style: AppText.captionStrong.copyWith(color: Palette.inkFaint),
              ),
            ),
        ],
      ),
    );
  }
}

const _dateFlex = 3;
const _networkFlex = 2;
const _amountFlex = 2;
const _statusFlex = 3;
const _txFlex = 3;

class _HistoryTableRow extends StatelessWidget {
  const _HistoryTableRow({super.key, required this.row});

  final _HistoryRow row;

  @override
  Widget build(BuildContext context) {
    final note = row.note;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Expanded(
            flex: _dateFlex,
            child: Text(
              walletDate(row.at, withTime: true),
              style: AppText.caption.copyWith(color: Palette.inkDim),
            ),
          ),
          Expanded(
            flex: _networkFlex,
            child: Text(
              _networkLabel(context, row.network),
              style: AppText.caption.copyWith(color: Palette.inkDim),
            ),
          ),
          Expanded(
            flex: _amountFlex,
            child: Text(
              walletSignedAmount(row.signedAmount),
              style: AppText.bodyStrong.copyWith(
                color: row.signedAmount < 0 ? Palette.red : Palette.green,
              ),
            ),
          ),
          Expanded(
            flex: _statusFlex,
            child: Column(
              crossAxisAlignment: .start,
              children: [
                DepositStatusPill(
                  tone: row.statusTone,
                  label: _statusText(row),
                ),
                // A refusal without its reason reads as money vanishing.
                if (note != null && note.isNotEmpty)
                  Text(
                    note,
                    style: AppText.caption.copyWith(color: Palette.red),
                  ),
              ],
            ),
          ),
          Expanded(
            flex: _txFlex,
            child: _TxCell(row: row),
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends HookWidget {
  const _HistoryCard({
    required this.deposits,
    required this.withdrawals,
    required this.networks,
    required this.isLoading,
  });

  final List<WalletDeposit> deposits;
  final List<WalletWithdrawal> withdrawals;

  /// Chain facts the rows need — how many confirmations count as done, and
  /// where a transaction can be looked at.
  final List<WalletNetworkInfo> networks;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet;
    final filter = useState(_HistoryFilter.all);

    final rows =
        _rows(
            context,
          ).where((row) => _matches(filter.value, row.isDeposit)).toList()
          ..sort((a, b) {
            final aAt = a.at?.millisecondsSinceEpoch ?? 0;
            final bAt = b.at?.millisecondsSinceEpoch ?? 0;

            return bAt.compareTo(aAt);
          });

    return PfCard(
      title: t.walletTab.historyTitle,
      action: _ExportCsvButton(rows: isLoading ? const [] : rows),
      isPadded: false,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              t.walletTab.historySubtitle,
              style: AppText.caption.copyWith(color: Palette.inkFaint),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Wrap(
              spacing: 8,
              children: [
                for (final option in _HistoryFilter.values)
                  _FilterChip(
                    label: _filterLabel(context, option),
                    isSelected: option == filter.value,
                    onTap: () => filter.value = option,
                  ),
              ],
            ),
          ),
          if (isLoading)
            const PfCardSpinner()
          else if (rows.isEmpty)
            PfMuted(t.walletTab.empty)
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= _tableMinWidth;

                return Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    if (isWide) const _HistoryHeader(),
                    for (final row in rows)
                      isWide
                          ? _HistoryTableRow(key: _rowKey(row), row: row)
                          : _HistoryRowTile(key: _rowKey(row), row: row),
                  ],
                );
              },
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  List<_HistoryRow> _rows(BuildContext context) {
    WalletNetworkInfo? infoOf(WalletNetwork network) =>
        networks.where((n) => n.network == network).firstOrNull;

    final depositRows = deposits.map((deposit) {
      final info = infoOf(deposit.network);

      return (
        withdrawalId: null,
        at: deposit.createdAt,
        isDeposit: true,
        network: deposit.network,
        token: deposit.token,
        signedAmount: deposit.amountUsd,
        status: _depositStatus(context, deposit.status),
        statusTone: _depositTone(deposit.status),
        txHash: deposit.txHash,
        explorerTxUrl: info?.explorerTxUrl ?? '',
        // Only a deposit still gathering confirmations has anything to count.
        progress: deposit.status == .detected && info != null
            ? (done: deposit.confirmations, total: info.confirmationsRequired)
            : null,
        note: null,
      );
    });

    final withdrawalRows = withdrawals.map((withdrawal) {
      final view = withdrawalStatusView(context, withdrawal);

      return (
        withdrawalId: withdrawal.id,
        at: withdrawal.createdAt,
        isDeposit: false,
        network: withdrawal.network,
        token: withdrawal.token,
        signedAmount: -withdrawal.amount,
        status: view.label,
        statusTone: view.tone,
        txHash: withdrawal.txHash,
        explorerTxUrl: infoOf(withdrawal.network)?.explorerTxUrl ?? '',
        progress: null,
        note: withdrawal.rejectionReason,
      );
    });

    return [...depositRows, ...withdrawalRows];
  }
}

class _HistoryRowTile extends StatelessWidget {
  const _HistoryRowTile({super.key, required this.row});

  final _HistoryRow row;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet;

    final networkLabel = _networkLabel(context, row.network);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      child: Row(
        children: [
          Icon(
            row.isDeposit ? Icons.south_east : Icons.north_east,
            size: 18,
            color: row.isDeposit ? Palette.green : Palette.red,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(
                  row.isDeposit ? t.walletTab.deposit : t.walletTab.withdrawal,
                  style: AppText.bodyStrong.copyWith(fontSize: 13),
                ),
                Text(
                  '$networkLabel · ${walletDate(row.at, withTime: true)}',
                  style: AppText.caption.copyWith(color: Palette.inkFaint),
                ),
                // A refusal without its reason reads as money vanishing; the
                // server sends one, so it goes right under the row.
                if (row.note != null && row.note!.isNotEmpty)
                  Text(
                    row.note!,
                    style: AppText.caption.copyWith(color: Palette.red),
                  ),
                _TxCell(row: row),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: .end,
            children: [
              Text(
                walletSignedAmount(row.signedAmount),
                style: AppText.bodyStrong.copyWith(
                  color: row.signedAmount < 0 ? Palette.red : Palette.green,
                ),
              ),
              const SizedBox(height: 2),
              DepositStatusPill(tone: row.statusTone, label: _statusText(row)),
            ],
          ),
        ],
      ),
    );
  }
}

/// The file the export is saved under.
const _csvFilename = 'wallet-history.csv';

/// Hands the rows the card shows — its filter applied — to the platform as a
/// CSV file: a download on the web, the share sheet elsewhere, through the
/// same saver the sponsor statement uses. Nothing is fetched: the file is the
/// history already loaded, so it can never disagree with the screen.
class _ExportCsvButton extends HookConsumerWidget {
  const _ExportCsvButton({required this.rows});

  final List<_HistoryRow> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet.walletTab;

    final isSaving = useState(false);

    Future<void> export() async {
      // Taken before the await: the tab may be left while the file is saved.
      final save = ref.read(fileSaverProvider);
      final messenger = ScaffoldMessenger.of(context);
      final text = _historyCsv(context, rows);

      isSaving.value = true;

      try {
        await save(filename: _csvFilename, text: text, mimeType: 'text/csv');
      } on Object {
        messenger.showSnackBar(SnackBar(content: Text(t.exportFailed)));
      } finally {
        if (context.mounted) isSaving.value = false;
      }
    }

    return TextButton.icon(
      onPressed: rows.isEmpty || isSaving.value ? null : export,
      style: TextButton.styleFrom(
        tapTargetSize: .shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        minimumSize: Size.zero,
      ),
      icon: const Icon(Icons.download_rounded, size: 16),
      label: Text(t.exportCsv, style: AppText.captionStrong),
    );
  }
}

/// RFC 4180: comma-separated, CRLF line ends, a field quoted when it holds a
/// comma, a quote or a line break, and its quotes doubled.
String _historyCsv(BuildContext context, List<_HistoryRow> rows) {
  final t = context.t.wallet;

  String field(String value) => value.contains(RegExp('[",\r\n]'))
      ? '"${value.replaceAll('"', '""')}"'
      : value;

  final header = [
    'Date',
    'Type',
    'Network',
    'Token',
    'Amount (USD)',
    'Status',
    'Tx hash',
    'Note',
  ];

  final lines = rows.map(
    (row) => [
      row.at?.toUtc().toIso8601String() ?? '',
      row.isDeposit ? t.walletTab.deposit : t.walletTab.withdrawal,
      switch (row.network) {
        .eth => t.networkName.eth,
        .trx => t.networkName.trx,
      },
      row.token == .usdt ? t.token.usdt : t.token.usdc,
      row.signedAmount.toStringAsFixed(2),
      _statusText(row),
      row.txHash ?? '',
      row.note ?? '',
    ].map(field).join(','),
  );

  return [header.join(','), ...lines].map((line) => '$line\r\n').join();
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? Palette.yellowFill12 : Palette.navy3,
          borderRadius: AppRadii.brSm,
          border: Border.all(
            color: isSelected ? Palette.lineStrong : Palette.line,
          ),
        ),
        child: Text(
          label,
          style: AppText.caption.copyWith(
            color: isSelected ? Palette.yellow : Palette.inkDim,
            fontWeight: .w700,
          ),
        ),
      ),
    );
  }
}

bool _matches(_HistoryFilter filter, bool isDeposit) => switch (filter) {
  _HistoryFilter.all => true,
  _HistoryFilter.deposits => isDeposit,
  _HistoryFilter.withdrawals => !isDeposit,
};

String _filterLabel(BuildContext context, _HistoryFilter filter) {
  final t = context.t.wallet;

  return switch (filter) {
    _HistoryFilter.all => t.walletTab.filterAll,
    _HistoryFilter.deposits => t.walletTab.filterDeposits,
    _HistoryFilter.withdrawals => t.walletTab.filterWithdrawals,
  };
}

String _depositStatus(BuildContext context, WalletDepositStatus status) {
  final t = context.t.wallet.depositStatus;

  return switch (status) {
    .detected => t.detected,
    .confirmed => t.confirmed,
    .credited => t.credited,
    .sweeping => t.sweeping,
    .swept => t.swept,
    .failed => t.failed,
  };
}

DepositTone _depositTone(WalletDepositStatus status) => switch (status) {
  .credited || .swept => .good,
  .failed => .bad,
  _ => .pending,
};
