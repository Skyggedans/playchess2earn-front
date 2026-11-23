import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/wallet/application/analysis_credits_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/analysis_credits.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';

/// The wallet's AI analysis credits (EG-807): what the player holds, and the
/// packs on sale with their prices, bought from the balance after a confirm.
/// A balance short of the price offers a deposit instead.
class AnalysisCreditsSection extends ConsumerWidget {
  const AnalysisCreditsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet.analysisCredits;
    final credits = ref.watch(analysisCreditsProvider);

    return PfCard(
      key: E2eKeys.analysisCredits,
      title: t.title,
      child: switch (credits) {
        AsyncData(:final value) => _CreditsBody(credits: value),
        AsyncError() => PfError(
          t.loadFailed,
          onRetry: () => ref.invalidate(analysisCreditsProvider),
        ),
        _ => const Center(child: PfSpinner()),
      },
    );
  }
}

class _CreditsBody extends ConsumerWidget {
  const _CreditsBody({required this._credits});

  final AnalysisCredits _credits;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet.analysisCredits;
    final purchase = ref.watch(analysisCreditPurchaseControllerProvider);

    Future<void> buy(AnalysisCreditPack pack) async {
      final isConfirmed = await showDialog<bool>(
        context: context,
        builder: (_) => _ConfirmPurchaseDialog(pack: pack),
      );

      if (!(isConfirmed ?? false)) return;

      await ref
          .read(analysisCreditPurchaseControllerProvider.notifier)
          .buy(pack);
    }

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        Text(
          t.balance(n: _credits.balance),
          key: const ValueKey('analysis-credits-balance'),
          style: AppText.h3,
        ),
        Text(
          t.explainer(n: _credits.questionsPerCredit),
          style: AppText.caption.copyWith(color: Palette.inkDim),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final pack in _credits.packs)
              _PackTile(
                pack: pack,
                isBuying: purchase.buyingPackId == pack.id,
                onBuy: purchase.isBuying ? null : () => buy(pack),
              ),
          ],
        ),
        if (purchase.refusal case final refusal?)
          _Refusal(refusal: refusal)
        else if (purchase.bought case final bought?)
          Text(
            t.bought(
              credits: t.packCredits(n: bought.credits),
              balance: t.balance(n: bought.balance),
            ),
            key: const ValueKey('analysis-credits-bought'),
            style: AppText.caption.copyWith(color: Palette.green),
          ),
      ],
    );
  }
}

/// One pack: its credits, its price and the buy button.
class _PackTile extends StatelessWidget {
  const _PackTile({
    required this._pack,
    required this._isBuying,
    required this._onBuy,
  });

  final AnalysisCreditPack _pack;
  final bool _isBuying;
  final VoidCallback? _onBuy;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.analysisCredits;

    return Container(
      constraints: const BoxConstraints(minWidth: 150),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        spacing: 8,
        children: [
          Text(t.packCredits(n: _pack.credits), style: AppText.bodyBold),
          Text(
            walletAmount(_pack.priceUsd),
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
          GoldButton(
            key: E2eKeys.analysisCreditPackBuy(_pack.id),
            onPressed: _onBuy,
            isBusy: _isBuying,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
            child: Text(t.buy),
          ),
        ],
      ),
    );
  }
}

/// Why the last purchase did not go through, and the way out where there is
/// one: a deposit, for a balance short of the price.
class _Refusal extends StatelessWidget {
  const _Refusal({required this._refusal});

  final AnalysisCreditPurchaseRefusal _refusal;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.analysisCredits;

    final text = switch (_refusal) {
      .insufficientFunds => t.insufficientFunds,
      .paused => t.paused,
      .accountLocked => t.accountLocked,
      .packUnavailable => t.packUnavailable,
      .failed => t.failed,
    };

    return Column(
      crossAxisAlignment: .start,
      spacing: 8,
      children: [
        Text(
          text,
          key: const ValueKey('analysis-credits-refusal'),
          style: AppText.caption.copyWith(color: Palette.caution),
        ),
        if (_refusal == .insufficientFunds)
          GhostButton(
            key: const ValueKey('analysis-credits-add-funds'),
            onPressed: () => const WalletDepositRoute().push<void>(context),
            child: Text(t.addFunds),
          ),
      ],
    );
  }
}

class _ConfirmPurchaseDialog extends StatelessWidget {
  const _ConfirmPurchaseDialog({required this._pack});

  final AnalysisCreditPack _pack;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.analysisCredits;
    final price = walletAmount(_pack.priceUsd);

    return AlertDialog(
      title: Text(t.confirmTitle(credits: t.packCredits(n: _pack.credits))),
      content: Text(t.confirmBody(price: price)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(t.cancel),
        ),
        GoldButton(
          key: E2eKeys.analysisCreditPurchaseConfirm,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(t.confirm(price: price)),
        ),
      ],
    );
  }
}
