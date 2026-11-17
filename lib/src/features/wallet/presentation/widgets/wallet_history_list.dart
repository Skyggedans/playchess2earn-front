import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/deposit_bits.dart';
import 'package:playchess2earn/src/features/wallet/presentation/withdrawal_status_view.dart';

/// One deposit or withdrawal as the wallet's money history draws it — the
/// Wallet tab's card and the history modal read the same rows, so the two can
/// never disagree about a status.
typedef WalletHistoryRow = ({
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

/// The All · Deposits · Withdrawals chips above the history.
enum WalletHistoryFilter {
  all,
  deposits,
  withdrawals;

  bool matches(WalletHistoryRow row) => switch (this) {
    .all => true,
    .deposits => row.isDeposit,
    .withdrawals => !row.isDeposit,
  };
}

/// Deposits and withdrawals merged into one list, newest first. A row without
/// a date sorts last.
List<WalletHistoryRow> walletHistoryRows(
  BuildContext context, {
  required List<WalletDeposit> deposits,
  required List<WalletWithdrawal> withdrawals,
  required List<WalletNetworkInfo> networks,
}) {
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

  return [...depositRows, ...withdrawalRows]..sort((a, b) {
    final aAt = a.at?.millisecondsSinceEpoch ?? 0;
    final bAt = b.at?.millisecondsSinceEpoch ?? 0;

    return bAt.compareTo(aAt);
  });
}

/// "Credited" with its count while a deposit is still gathering confirmations.
String walletHistoryStatusText(WalletHistoryRow row) => row.progress == null
    ? row.status
    : '${row.status} · ${row.progress!.done}/${row.progress!.total}';

/// "Deposit" or "Withdrawal".
String walletHistoryTypeLabel(BuildContext context, WalletHistoryRow row) {
  final t = context.t.wallet.walletTab;

  return row.isDeposit ? t.deposit : t.withdrawal;
}

/// The chips that pick which movements the history shows.
class WalletHistoryFilterChips extends StatelessWidget {
  const WalletHistoryFilterChips({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final WalletHistoryFilter value;
  final ValueChanged<WalletHistoryFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.walletTab;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in WalletHistoryFilter.values)
          _FilterChip(
            label: switch (option) {
              .all => t.filterAll,
              .deposits => t.filterDeposits,
              .withdrawals => t.filterWithdrawals,
            },
            isSelected: option == value,
            onTap: () => onChanged(option),
          ),
      ],
    );
  }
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

/// Below this the six columns would squeeze each other, so the history keeps
/// its tiles.
const _tableMinWidth = 600.0;

/// The rows as a table with a header when there is room for its six columns
/// (Date · Type · Network · Amount · Status · Tx), as tiles when there is not.
class WalletHistoryTable extends StatelessWidget {
  const WalletHistoryTable({super.key, required this.rows});

  final List<WalletHistoryRow> rows;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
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
    );
  }
}

Key? _rowKey(WalletHistoryRow row) => row.withdrawalId == null
    ? null
    : E2eKeys.walletHistoryWithdrawal(row.withdrawalId!);

String _networkLabel(BuildContext context, WalletNetwork network) {
  final t = context.t.wallet;

  return switch (network) {
    .eth => t.network.eth,
    .trx => t.network.trx,
  };
}

/// The hash, shortened, with the explorer arrow — or a dash when the money has
/// not hit the chain.
class _TxCell extends StatelessWidget {
  const _TxCell({required this.row});

  final WalletHistoryRow row;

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

const _dateFlex = 3;
const _typeFlex = 2;
const _networkFlex = 2;
const _amountFlex = 2;
const _statusFlex = 3;
const _txFlex = 3;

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
            (_typeFlex, t.colType),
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

class _HistoryTableRow extends StatelessWidget {
  const _HistoryTableRow({super.key, required this.row});

  final WalletHistoryRow row;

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
            flex: _typeFlex,
            child: Text(
              walletHistoryTypeLabel(context, row),
              style: AppText.captionStrong.copyWith(
                color: row.isDeposit ? Palette.green : Palette.ink,
              ),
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
                  label: walletHistoryStatusText(row),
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

class _HistoryRowTile extends StatelessWidget {
  const _HistoryRowTile({super.key, required this.row});

  final WalletHistoryRow row;

  @override
  Widget build(BuildContext context) {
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
                  walletHistoryTypeLabel(context, row),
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
              DepositStatusPill(
                tone: row.statusTone,
                label: walletHistoryStatusText(row),
              ),
            ],
          ),
        ],
      ),
    );
  }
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
