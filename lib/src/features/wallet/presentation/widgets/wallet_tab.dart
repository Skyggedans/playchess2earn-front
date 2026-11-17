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
import 'package:playchess2earn/src/features/wallet/presentation/widgets/wallet_history_list.dart';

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
          const _NoKycLimitRow(),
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

/// The withdrawal limit of a player who has not verified their identity, as
/// the mockup's Wallet tab states it under the history: how much may leave
/// without a check, how much of it has, what is left, and the way to lift it.
///
/// Draws nothing until the quote says an allowance is in force — a verified
/// player, a deployment that does not enforce one and a read still on its way
/// all look the same, and none of them has a limit to state.
class _NoKycLimitRow extends ConsumerWidget {
  const _NoKycLimitRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet.walletTab;

    final limits = ref.watch(walletWithdrawalLimitsProvider).asData?.value;
    final allowance = limits?.unverifiedAllowanceUsd;

    if (limits == null || allowance == null || !limits.areWithdrawalsEnabled) {
      return const SizedBox.shrink();
    }

    final used = limits.unverifiedUsedUsd ?? 0;
    final left = limits.unverifiedRemainingUsd ?? (allowance - used);
    final isInReview = limits.verificationStatus == .inReview;
    final style = AppText.caption.copyWith(
      color: Palette.inkFaint,
      height: 1.5,
    );

    final strong = style.copyWith(color: Palette.ink, fontWeight: .w700);

    TextSpan amount(double value) =>
        TextSpan(text: walletAmount(value, isCompact: true), style: strong);

    return Padding(
      key: E2eKeys.walletNoKycLimit,
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(
        spacing: 8,
        crossAxisAlignment: .center,
        children: [
          Text.rich(
            t.noKycLimit(
              cap: amount(allowance),
              used: amount(used),
              left: amount(left < 0 ? 0 : left),
            ),
            style: style,
          ),
          if (isInReview)
            Text(t.noKycInReview, style: style)
          else
            TextButton(
              key: E2eKeys.walletNoKycVerify,
              onPressed: () => const VerificationRoute().go(context),
              style: TextButton.styleFrom(
                tapTargetSize: .shrinkWrap,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: Size.zero,
              ),
              child: Text(
                t.noKycVerify,
                style: AppText.captionStrong.copyWith(color: Palette.yellow),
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
    final filter = useState(WalletHistoryFilter.all);

    final rows = walletHistoryRows(
      context,
      deposits: deposits,
      withdrawals: withdrawals,
      networks: networks,
    ).where(filter.value.matches).toList();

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
            child: WalletHistoryFilterChips(
              value: filter.value,
              onChanged: (option) => filter.value = option,
            ),
          ),
          if (isLoading)
            const PfCardSpinner()
          else if (rows.isEmpty)
            PfMuted(t.walletTab.empty)
          else
            WalletHistoryTable(rows: rows),
          const SizedBox(height: 8),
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

  final List<WalletHistoryRow> rows;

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
String _historyCsv(BuildContext context, List<WalletHistoryRow> rows) {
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
      walletHistoryTypeLabel(context, row),
      switch (row.network) {
        .eth => t.networkName.eth,
        .trx => t.networkName.trx,
      },
      row.token == .usdt ? t.token.usdt : t.token.usdc,
      row.signedAmount.toStringAsFixed(2),
      walletHistoryStatusText(row),
      row.txHash ?? '',
      row.note ?? '',
    ].map(field).join(','),
  );

  return [header.join(','), ...lines].map((line) => '$line\r\n').join();
}
