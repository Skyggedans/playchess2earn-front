import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_navigation.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/deposit_bits.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/wallet_history_list.dart';

/// How far back the modal looks — the mockup's "last 30 days". Anything older
/// is the Wallet tab's, which keeps the whole record.
const _window = Duration(days: 30);

/// The wallet history modal (`/wallet/history`): deposits and withdrawals of
/// the last 30 days in one table, the All · Deposits · Withdrawals chips, and
/// both money actions — `wallet-modals.jsx`'s WalletHistoryCard.
///
/// It reads the same two lists, and builds the same rows, as the Wallet tab,
/// so a status can never read one way here and another there.
class WalletHistoryDialog extends HookConsumerWidget {
  const WalletHistoryDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet;

    final filter = useState(WalletHistoryFilter.all);
    final depositsAsync = ref.watch(walletDepositsProvider);
    final withdrawalsAsync = ref.watch(walletWithdrawalsProvider);
    final networks = ref.watch(walletNetworksProvider).asData?.value;

    final deposits = depositsAsync.asData?.value;
    final withdrawals = withdrawalsAsync.asData?.value;

    // Half a history is not an empty half: either list failing fails the
    // whole card rather than drawing the other as complete (EG-712).
    final isFailed =
        (depositsAsync.hasError && deposits == null) ||
        (withdrawalsAsync.hasError && withdrawals == null);

    final Widget body;

    if (isFailed) {
      body = PfError(
        t.walletTab.loadFailed,
        onRetry: () => ref
          ..invalidate(walletDepositsProvider)
          ..invalidate(walletWithdrawalsProvider),
      );
    } else if (deposits == null || withdrawals == null) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: PfSpinner()),
      );
    } else {
      final since = DateTime.now().subtract(_window);
      final rows = walletHistoryRows(
        context,
        deposits: deposits,
        withdrawals: withdrawals,
        networks: networks ?? const [],
      );

      // A row the server sent without a date is kept: dropping it would hide
      // money that moved.
      final recent = rows
          .where((row) => row.at == null || row.at!.isAfter(since))
          .toList();

      body = _HistoryBody(
        rows: recent.where(filter.value.matches).toList(),
        hasOlder: recent.length < rows.length,
      );
    }

    return _WideCard(
      child: Column(
        key: E2eKeys.walletHistoryDialog,
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          const _Header(),
          const SizedBox(height: 16),
          WalletHistoryFilterChips(
            value: filter.value,
            onChanged: (option) => filter.value = option,
          ),
          const SizedBox(height: 12),
          body,
        ],
      ),
    );
  }
}

/// The deposit card at the mockup's `.dep-card.wide` width: six columns do
/// not fit the 460 the deposit and withdraw steps are drawn at.
class _WideCard extends StatelessWidget {
  const _WideCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          // Material for the chips, links and buttons, which the DialogRoute
          // around the card does not provide.
          child: Material(
            color: Palette.navy2,
            shape: const RoundedRectangleBorder(
              borderRadius: AppRadii.brXl,
              side: BorderSide(color: Palette.line),
            ),
            child: Padding(padding: const EdgeInsets.all(24), child: child),
          ),
        ),
      ),
    );
  }
}

/// The title, and the two money actions. Each action swaps this modal for its
/// own over the same page, as the mockup's hash routing does, rather than
/// stacking one modal on another.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.historyModal;

    return Row(
      crossAxisAlignment: .start,
      children: [
        Expanded(
          child: Wrap(
            spacing: 14,
            runSpacing: 12,
            alignment: .spaceBetween,
            crossAxisAlignment: .center,
            children: [
              DepositHeading(
                title: t.title,
                subtitle: DepositSubtitle(t.subtitle),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  GhostButton(
                    onPressed: () =>
                        const WalletWithdrawRoute().pushReplacement(context),
                    child: Text(t.withdraw),
                  ),
                  GoldButton(
                    onPressed: () =>
                        const WalletDepositRoute().pushReplacement(context),
                    child: Text(t.addFunds),
                  ),
                ],
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => closeWalletRoute(context),
          icon: const Icon(Icons.close, color: Palette.inkDim, size: 20),
        ),
      ],
    );
  }
}

class _HistoryBody extends StatelessWidget {
  const _HistoryBody({required this.rows, required this.hasOlder});

  final List<WalletHistoryRow> rows;

  /// Whether the window left movements out — the modal then says where they
  /// are rather than letting the table pass for the whole record.
  final bool hasOlder;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.historyModal;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: PfMuted(t.empty),
          )
        else
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: Palette.line),
              borderRadius: AppRadii.brMd,
            ),
            child: ClipRRect(
              borderRadius: AppRadii.brMd,
              child: WalletHistoryTable(rows: rows),
            ),
          ),
        if (hasOlder)
          Align(
            alignment: .centerLeft,
            child: TextButton(
              onPressed: () => const MyProfileTabRoute('wallet').go(context),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 10),
                tapTargetSize: .shrinkWrap,
              ),
              child: Text(
                '${t.older} ↗',
                style: AppText.caption.copyWith(color: Palette.inkFaint),
              ),
            ),
          ),
      ],
    );
  }
}
