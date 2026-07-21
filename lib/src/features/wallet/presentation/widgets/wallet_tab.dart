import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/dialogs/wallet_deposit_dialog.dart';
import 'package:playchess2earn/src/features/wallet/presentation/dialogs/wallet_withdraw_dialog.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';

typedef _HistoryRow = ({
  DateTime? at,
  bool isDeposit,
  WalletNetwork network,
  double signedAmount,
  String status,
  Color statusColor,
  String? txHash,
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
    final availableUsd =
        ref.watch(walletBalanceProvider).asData?.value.availableUsd ?? 0;

    final isLoading =
        depositsAsync.asData == null &&
        withdrawalsAsync.asData == null &&
        (depositsAsync.isLoading || withdrawalsAsync.isLoading);

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            spacing: 10,
            children: [
              GoldButton(
                onPressed: () => showWalletDepositDialog(context),
                child: Text(t.walletTab.addFunds),
              ),
              GhostButton(
                onPressed: () => showWalletWithdrawDialog(
                  context,
                  availableUsd: availableUsd,
                ),
                child: Text(t.walletTab.withdraw),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _HistoryCard(
            deposits: depositsAsync.asData?.value ?? const [],
            withdrawals: withdrawalsAsync.asData?.value ?? const [],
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

class _HistoryCard extends HookWidget {
  const _HistoryCard({
    required this.deposits,
    required this.withdrawals,
    required this.isLoading,
  });

  final List<WalletDeposit> deposits;
  final List<WalletWithdrawal> withdrawals;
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
      isPadded: false,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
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
            for (final row in rows) _HistoryRowTile(row: row),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  List<_HistoryRow> _rows(BuildContext context) {
    final depositRows = deposits.map(
      (deposit) => (
        at: deposit.createdAt,
        isDeposit: true,
        network: deposit.network,
        signedAmount: deposit.amountUsd,
        status: _depositStatus(context, deposit.status),
        statusColor: _depositColor(deposit.status),
        txHash: deposit.txHash,
      ),
    );

    final withdrawalRows = withdrawals.map(
      (withdrawal) => (
        at: withdrawal.createdAt,
        isDeposit: false,
        network: withdrawal.network,
        signedAmount: -withdrawal.amount,
        status: _withdrawalStatus(context, withdrawal.status),
        statusColor: _withdrawalColor(withdrawal.status),
        txHash: withdrawal.txHash,
      ),
    );

    return [...depositRows, ...withdrawalRows];
  }
}

class _HistoryRowTile extends StatelessWidget {
  const _HistoryRowTile({required this.row});

  final _HistoryRow row;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet;

    final networkLabel = switch (row.network) {
      .eth => t.network.eth,
      .trx => t.network.trx,
    };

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
              Text(
                row.status,
                style: AppText.caption.copyWith(color: row.statusColor),
              ),
            ],
          ),
        ],
      ),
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

Color _depositColor(WalletDepositStatus status) => switch (status) {
  .credited || .swept => Palette.green,
  .failed => Palette.red,
  _ => Palette.yellow,
};

String _withdrawalStatus(BuildContext context, WalletWithdrawalStatus status) {
  final t = context.t.wallet.withdrawalStatus;

  return switch (status) {
    .requested => t.requested,
    .approved => t.approved,
    .processing => t.processing,
    .completed => t.completed,
    .rejected => t.rejected,
    .failed => t.failed,
  };
}

Color _withdrawalColor(WalletWithdrawalStatus status) => switch (status) {
  .completed => Palette.green,
  .rejected || .failed => Palette.red,
  _ => Palette.yellow,
};
