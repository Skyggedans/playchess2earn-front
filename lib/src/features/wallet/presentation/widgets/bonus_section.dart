import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/wallet/application/bonus_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/bonus.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';

/// The bonus balance (EG-815): each promotion cash prize the player holds,
/// how much of its wagering they have staked, when it expires and where it
/// stands. Drawn only when there is a grant to show — a player who never won
/// a cash prize, or a server without `/bonuses` yet, sees nothing at all.
class BonusSection extends ConsumerWidget {
  const BonusSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(bonusBalanceProvider).value;

    if (balance == null || balance.grants.isEmpty) {
      return const SizedBox.shrink();
    }

    final t = context.t.wallet.bonuses;

    return PfCard(
      key: E2eKeys.walletBonuses,
      title: t.title,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          Text(
            t.held(amount: walletAmount(balance.heldUsd)),
            style: AppText.h3,
          ),
          Text(
            t.explainer,
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
          for (final grant in balance.grants) _GrantRow(grant: grant),
        ],
      ),
    );
  }
}

class _GrantRow extends StatelessWidget {
  const _GrantRow({required this._grant});

  final BonusGrant _grant;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.bonuses;
    final date = DateFormat.yMMMd(appDateLocale);

    final (label, color) = switch (_grant.status) {
      .active => (t.status.active, Palette.yellow),
      .converted => (t.status.converted, Palette.green),
      .expired => (t.status.expired, Palette.inkFaint),
      .unknown => (t.status.unknown, Palette.inkDim),
    };

    final expiresAt = _grant.expiresAt;
    final convertedAt = _grant.convertedAt;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(
                  walletAmount(_grant.amountUsd),
                  style: AppText.bodyBold,
                ),
              ),
              Text(label, style: AppText.captionStrong.copyWith(color: color)),
            ],
          ),
          LinearProgressIndicator(
            value: _grant.wageringProgress,
            minHeight: 6,
            borderRadius: AppRadii.brMd,
            backgroundColor: Palette.navy2,
            color: color,
          ),
          Text(
            t.wagered(
              done: walletAmount(_grant.wageredUsd),
              target: walletAmount(_grant.wageringRequiredUsd),
            ),
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
          if (_grant.status == .active && expiresAt != null)
            Text(
              t.expires(date: date.format(expiresAt.toLocal())),
              style: AppText.caption.copyWith(color: Palette.inkDim),
            ),
          if (_grant.status == .converted && convertedAt != null)
            Text(
              t.converted(date: date.format(convertedAt.toLocal())),
              style: AppText.caption.copyWith(color: Palette.inkDim),
            ),
        ],
      ),
    );
  }
}

/// The balance card's line for a held bonus — beside the available balance,
/// because it is money the player has been given but cannot withdraw yet.
class BonusHeldLine extends ConsumerWidget {
  const BonusHeldLine({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final held = ref.watch(bonusBalanceProvider).value?.heldUsd ?? 0;

    if (held <= 0) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        context.t.wallet.bonuses.heldInCard(amount: walletAmount(held)),
        style: AppText.caption.copyWith(color: Palette.onPrimary),
      ),
    );
  }
}
