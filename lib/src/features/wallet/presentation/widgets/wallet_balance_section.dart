import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/csv.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/user/integration/providers.dart';
import 'package:playchess2earn/src/features/wallet/application/bonus_provider.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/refunded_stakes.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/analysis_credits_section.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/bonus_section.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/csv_export_button.dart';

/// The money half of the Wallet tab (EG-813, once the Balance tab): the
/// available balance and escrow with both money actions, the winnings / losses
/// / refunds / referral figures, the AI analysis credits, a 30-day curve and
/// the full transaction ledger. Own-profile only — `WalletTab` decides that.
class WalletBalanceSection extends ConsumerWidget {
  const WalletBalanceSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet;

    return ref
        .watch(walletBalanceProvider)
        .when(
          data: (balance) => _BalanceView(balance: balance),
          loading: () => const _Status(child: PfSpinner()),
          error: (_, _) => _Status(child: PfMuted(t.balanceTab.cantLoad)),
        );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(child: child),
    );
  }
}

class _BalanceView extends ConsumerWidget {
  const _BalanceView({required this.balance});

  final WalletBalance balance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(walletTransactionsProvider);
    final transactions = history.asData?.value ?? const [];
    final curve = _thirtyDayCurve(transactions, DateTime.now());

    // A load that failed is not an empty ledger: sums over nothing are not
    // zeros, so neither the totals nor the chart are drawn (EG-712).
    if (history.hasError && !history.hasValue) {
      return Column(
        crossAxisAlignment: .stretch,
        children: [
          _BalanceHero(balance: balance),
          const SizedBox(height: 18),
          const AnalysisCreditsSection(),
          const SizedBox(height: 18),
          PfError(
            context.t.wallet.balanceTab.loadFailed,
            onRetry: () => ref.invalidate(walletTransactionsProvider),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _BalanceHero(balance: balance),
        const SizedBox(height: 18),
        _BreakdownGrid(transactions: transactions),
        const _BonusSlot(),
        const SizedBox(height: 18),
        const AnalysisCreditsSection(),
        if (curve.length >= 2) ...[
          const SizedBox(height: 18),
          _BalanceChartCard(series: curve),
        ],
        const SizedBox(height: 18),
        _TransactionsCard(
          transactions: transactions,
          isLoaded: history.hasValue,
        ),
      ],
    );
  }
}

class _BalanceHero extends StatelessWidget {
  const _BalanceHero({required this.balance});

  final WalletBalance balance;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: .topLeft,
          end: .bottomRight,
          colors: [Palette.yellowSoft, Palette.yellowBright],
        ),
        borderRadius: AppRadii.brXl,
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            t.balanceTab.eyebrow.toUpperCase(),
            style: AppText.caption.copyWith(
              color: Palette.onPrimary,
              letterSpacing: 1.2,
              fontWeight: .w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            walletAmount(balance.availableUsd),
            style: AppText.display.copyWith(
              color: Palette.onPrimary,
              fontSize: 34,
            ),
          ),
          // Held money, told apart: "frozen — active stake" was being printed
          // over a total that also included a filed withdrawal, which is not a
          // stake and is not coming back.
          if (balance.escrowUsd > 0) ...[
            const SizedBox(height: 6),
            Text(
              t.balanceTab.frozen(amount: walletAmount(balance.escrowUsd)),
              style: AppText.caption.copyWith(color: Palette.onPrimary),
            ),
          ],
          if (balance.pendingWithdrawalUsd > 0) ...[
            const SizedBox(height: 4),
            Text(
              t.balanceTab.withdrawing(
                amount: walletAmount(balance.pendingWithdrawalUsd),
              ),
              style: AppText.caption.copyWith(color: Palette.onPrimary),
            ),
          ],
          // A promotion's cash prize, held until wagered (EG-815): given, and
          // not part of the figure above.
          const BonusHeldLine(),
          const SizedBox(height: 16),
          // A wrap, so on a narrow phone the second action takes a line of its
          // own rather than running off the card.
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              GhostButton(
                onPressed: () =>
                    const WalletWithdrawRoute().push<void>(context),
                child: Text(t.balanceTab.withdraw),
              ),
              GoldButton(
                onPressed: () => const WalletDepositRoute().push<void>(context),
                child: Text(t.balanceTab.addFunds),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Winnings, losses, refunds and the referral balance — the mockup's four
/// cells, in its order (design/profile-balance.jsx:58-63).
///
/// The referral balance is the referral summary's credited rewards, the figure
/// the Referrals tab leads with. A summary still on its way or refused is a
/// dash: a zero there would assert the player has earned nothing.
class _BreakdownGrid extends ConsumerWidget {
  const _BreakdownGrid({required this.transactions});

  final List<WalletTransaction> transactions;

  double _sum(WalletTxType type) => transactions
      .where((tx) => tx.type == type)
      .fold(0, (total, tx) => total + tx.amount);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet;

    final referral = ref.watch(referralSummaryProvider).value;

    final cells = [
      (
        label: t.balanceTab.winnings,
        value: walletSignedAmount(_sum(.gameWin)),
        color: Palette.green,
      ),
      (
        label: t.balanceTab.losses,
        value: walletSignedAmount(_sum(.gameLoss)),
        color: Palette.red,
      ),
      (
        label: t.balanceTab.refunded,
        value: walletSignedAmount(refundedStakes(transactions)),
        color: Palette.ink,
      ),
      (
        label: t.balanceTab.referral,
        value: referral == null ? '—' : walletAmount(referral.available),
        color: Palette.yellow,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.isNarrowerThan(Breakpoints.phone) ? 2 : 4;

        // Rows of cells as tall as their tallest, rather than a grid of a
        // fixed aspect ratio: on a phone a label that wraps to two lines
        // pushed the figure out of a cell whose height was set by its width.
        final rows = List.generate(
          (cells.length / columns).ceil(),
          (row) => cells.skip(row * columns).take(columns).toList(),
        );

        return Column(
          crossAxisAlignment: .stretch,
          spacing: 10,
          children: [
            for (final row in rows)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: .stretch,
                  spacing: 10,
                  children: [
                    for (final cell in row)
                      Expanded(
                        child: _BreakdownCell(
                          label: cell.label,
                          value: cell.value,
                          color: cell.color,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _BreakdownCell extends StatelessWidget {
  const _BreakdownCell({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 76),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        mainAxisAlignment: .center,
        crossAxisAlignment: .start,
        children: [
          Text(
            label.toUpperCase(),
            style: AppText.caption.copyWith(
              color: Palette.inkDim,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 4),
          Text(value, style: AppText.h3.copyWith(color: color, fontSize: 20)),
        ],
      ),
    );
  }
}

/// The balance over the last 30 days, oldest first, so the curve reads left to
/// right: the balance the window opened on — what the newest movement before
/// it left — and then the balance after each movement inside it.
///
/// The card's title promises 30 days, and its net is read off this same list,
/// so the line and the figure over it can never describe different spans.
List<double> _thirtyDayCurve(
  List<WalletTransaction> transactions,
  DateTime now,
) {
  final since = now.subtract(const Duration(days: 30));
  final oldestFirst = transactions.reversed.where((tx) => tx.createdAt != null);

  final opening = oldestFirst
      .where((tx) => tx.createdAt!.isBefore(since))
      .lastOrNull;

  return [
    ?opening?.balanceAfter,
    ...oldestFirst
        .where((tx) => !tx.createdAt!.isBefore(since))
        .map((tx) => tx.balanceAfter),
  ];
}

class _BalanceChartCard extends StatelessWidget {
  const _BalanceChartCard({required this.series});

  /// Oldest first; at least two points.
  final List<double> series;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.balanceTab;
    final net = series.last - series.first;

    return PfCard(
      title: t.chartTitle,
      action: Text(
        t.chartNet(amount: walletSignedAmount(net)),
        style: AppText.captionStrong.copyWith(color: Palette.inkDim),
      ),
      isPadded: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 120,
          child: CustomPaint(
            painter: _SparklinePainter(series),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter(this.series);

  final List<double> series;

  @override
  void paint(Canvas canvas, Size size) {
    if (series.length < 2) return;

    final lowest = series.reduce((a, b) => a < b ? a : b);
    final highest = series.reduce((a, b) => a > b ? a : b);
    final span = (highest - lowest).abs() < 0.01 ? 1.0 : highest - lowest;
    final step = size.width / (series.length - 1);

    double yOf(double value) =>
        size.height - ((value - lowest) / span) * size.height;

    final path = Path()..moveTo(0, yOf(series.first));

    for (final (index, value) in series.indexed.skip(1)) {
      path.lineTo(index * step, yOf(value));
    }

    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..color = Palette.greenFill16
        ..style = .fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Palette.green
        ..style = .stroke
        ..strokeWidth = 2
        ..strokeJoin = .round,
    );
  }

  @override
  bool shouldRepaint(_SparklinePainter oldDelegate) =>
      oldDelegate.series != series;
}

/// The file the transactions export is saved under.
const _csvFilename = 'balance-transactions.csv';

class _TransactionsCard extends HookWidget {
  const _TransactionsCard({required this.transactions, required this.isLoaded});

  final List<WalletTransaction> transactions;

  /// Whether the ledger has answered — an export of a ledger on its way would
  /// be an empty file passed off as the history.
  final bool isLoaded;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet;
    final filter = useState(_TxFilter.all);

    final rows = transactions
        .where((tx) => _matches(filter.value, tx.type))
        .toList();

    return PfCard(
      title: t.balanceTab.transactionsTitle,
      // The whole ledger is one response (`GET /wallet/transactions` is not
      // paged), so the rows the card holds — its filter applied — are every
      // row there is to export.
      action: CsvExportButton(
        label: t.balanceTab.exportCsv,
        failedLabel: t.balanceTab.exportFailed,
        filename: _csvFilename,
        csv: () => _transactionsCsv(context, rows),
        isEnabled: isLoaded && rows.isNotEmpty,
      ),
      isPadded: false,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in _TxFilter.values)
                  _FilterChip(
                    label: _filterLabel(context, option),
                    isSelected: option == filter.value,
                    onTap: () => filter.value = option,
                  ),
              ],
            ),
          ),
          if (rows.isEmpty)
            PfMuted(t.balanceTab.empty)
          else
            for (final tx in rows) _TransactionRow(tx: tx),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.tx});

  final WalletTransaction tx;

  @override
  Widget build(BuildContext context) {
    final amountColor = tx.type == .gameReserve
        ? Palette.inkDim
        : (tx.amount < 0 ? Palette.red : Palette.green);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: .center,
            decoration: BoxDecoration(
              color: Palette.navy3,
              borderRadius: AppRadii.brMd,
            ),
            child: Icon(_txIcon(tx.type), size: 16, color: Palette.inkDim),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(
                  _txLabel(context, tx.type),
                  style: AppText.bodyStrong.copyWith(fontSize: 13),
                ),
                if (tx.createdAt != null)
                  Text(
                    walletDate(tx.createdAt),
                    style: AppText.caption.copyWith(color: Palette.inkFaint),
                  ),
              ],
            ),
          ),
          Text(
            walletSignedAmount(tx.amount),
            style: AppText.bodyStrong.copyWith(color: amountColor),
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

/// The rows as a CSV file: when, what, how much, the balance it left and the
/// record it belongs to.
String _transactionsCsv(BuildContext context, List<WalletTransaction> rows) =>
    csvOf([
      ['Date', 'Type', 'Amount (USD)', 'Balance after (USD)', 'Reference'],
      for (final tx in rows)
        [
          tx.createdAt?.toUtc().toIso8601String() ?? '',
          _txLabel(context, tx.type),
          tx.amount.toStringAsFixed(2),
          tx.balanceAfter.toStringAsFixed(2),
          [tx.referenceType, tx.referenceId].nonNulls.join(' '),
        ],
    ]);

enum _TxFilter { all, games, movements, bonuses }

bool _matches(_TxFilter filter, WalletTxType type) => switch (filter) {
  _TxFilter.all => true,
  _TxFilter.games =>
    type == .gameWin ||
        type == .gameLoss ||
        type == .gameReserve ||
        type == .gameReserveRelease ||
        type == .commission ||
        type == .cancelPenalty,
  _TxFilter.movements =>
    type == .cryptoDeposit ||
        type == .cryptoWithdrawal ||
        type == .fiatDeposit ||
        type == .fiatWithdrawal,
  _TxFilter.bonuses =>
    type == .referralBonus || type == .adjustment || type == .moderatorFee,
};

String _filterLabel(BuildContext context, _TxFilter filter) {
  final t = context.t.wallet;

  return switch (filter) {
    _TxFilter.all => t.balanceTab.filterAll,
    _TxFilter.games => t.balanceTab.filterGames,
    _TxFilter.movements => t.balanceTab.filterMovements,
    _TxFilter.bonuses => t.balanceTab.filterBonuses,
  };
}

String _txLabel(BuildContext context, WalletTxType type) {
  final t = context.t.wallet;

  return switch (type) {
    .gameWin => t.txLabel.gameWin,
    .gameLoss => t.txLabel.gameLoss,
    .gameReserve => t.txLabel.gameReserve,
    .gameReserveRelease => t.txLabel.gameReserveRelease,
    .commission => t.txLabel.commission,
    .cryptoDeposit => t.txLabel.cryptoDeposit,
    .cryptoWithdrawal => t.txLabel.cryptoWithdrawal,
    .fiatDeposit => t.txLabel.fiatDeposit,
    .fiatWithdrawal => t.txLabel.fiatWithdrawal,
    .referralBonus => t.txLabel.referralBonus,
    .adjustment => t.txLabel.adjustment,
    .cancelPenalty => t.txLabel.cancelPenalty,
    .fairPlayClawbackReturn => t.txLabel.fairPlayClawbackReturn,
    .moderatorFee => t.txLabel.moderatorFee,
    .aiAnalysisPurchase => t.txLabel.aiAnalysisPurchase,
    .unknown => t.txLabel.unknown,
  };
}

IconData _txIcon(WalletTxType type) => switch (type) {
  .gameWin => Icons.emoji_events_outlined,
  .gameLoss => Icons.sports_esports_outlined,
  .gameReserve => Icons.lock_outline,
  .gameReserveRelease => Icons.lock_open_outlined,
  .commission => Icons.percent,
  .cryptoDeposit => Icons.south_east,
  .cryptoWithdrawal => Icons.north_east,
  .fiatDeposit => Icons.credit_card,
  .fiatWithdrawal => Icons.credit_card,
  .referralBonus => Icons.card_giftcard,
  .adjustment => Icons.tune,
  .cancelPenalty => Icons.event_busy_outlined,
  .fairPlayClawbackReturn => Icons.settings_backup_restore,
  .moderatorFee => Icons.gavel_outlined,
  .aiAnalysisPurchase => Icons.auto_awesome,
  .unknown => Icons.receipt_long_outlined,
};

/// The bonus card and the gap above it, or nothing at all when the player
/// holds no bonus — so a wallet without one keeps its spacing.
class _BonusSlot extends ConsumerWidget {
  const _BonusSlot();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final grants = ref.watch(bonusBalanceProvider).value?.grants ?? const [];

    if (grants.isEmpty) return const SizedBox.shrink();

    return const Padding(
      padding: EdgeInsets.only(top: 18),
      child: BonusSection(),
    );
  }
}
