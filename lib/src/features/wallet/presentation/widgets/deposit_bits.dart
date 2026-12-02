import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_navigation.dart';
import 'package:url_launcher/url_launcher.dart';

/// The card every deposit step is drawn on — one width, one padding, so the
/// steps do not jump as the flow advances.
class DepositCard extends StatelessWidget {
  const DepositCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          // Material, not a plain Container: this card is the deposit modal's
          // surface, and the flow's fields and buttons need a Material ancestor
          // that the DialogRoute around it does not provide.
          child: Material(
            color: Palette.navy2,
            shape: const RoundedRectangleBorder(
              borderRadius: AppRadii.brXl,
              side: BorderSide(color: Palette.line),
            ),
            child: Stack(
              children: [
                Padding(padding: const EdgeInsets.all(24), child: child),
                // The mockup's `.dep-x`, on every step: leaving never depends
                // on finding the backdrop.
                const Positioned(top: 16, right: 16, child: _CloseCross()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// `.dep-x` — a 30-pixel square cross in the card's corner.
class _CloseCross extends StatelessWidget {
  const _CloseCross();

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 30,
      child: IconButton(
        onPressed: () => closeWalletRoute(context),
        padding: EdgeInsets.zero,
        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
        style: IconButton.styleFrom(
          backgroundColor: Palette.navy3,
          shape: const RoundedRectangleBorder(borderRadius: AppRadii.brSm),
        ),
        icon: const Icon(Icons.close, color: Palette.inkDim, size: 16),
      ),
    );
  }
}

class DepositHeading extends StatelessWidget {
  const DepositHeading({super.key, required this.title, this.subtitle});

  final String title;
  final Widget? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(title, style: AppText.h2),
        if (subtitle != null) ...[const SizedBox(height: 6), subtitle!],
      ],
    );
  }
}

class DepositSubtitle extends StatelessWidget {
  const DepositSubtitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: AppText.bodyDim.copyWith(fontSize: 13));
  }
}

enum DepositTone { pending, good, bad, neutral }

/// A dot and a line of text saying where the deposit stands.
class DepositStatusPill extends StatelessWidget {
  const DepositStatusPill({super.key, required this.tone, required this.label});

  final DepositTone tone;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      .pending => Palette.yellow,
      .good => Palette.green,
      .bad => Palette.red,
      .neutral => Palette.inkFaint,
    };

    return Row(
      mainAxisSize: .min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: .circle),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            style: AppText.captionStrong.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

/// A monospace value with a copy button — the address, and the exact amount.
class DepositCopyField extends StatelessWidget {
  const DepositCopyField({
    super.key,
    required this.value,
    required this.copyLabel,
    this.leading,
  });

  final String value;
  final String copyLabel;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 10)],
          Expanded(
            child: SelectableText(
              value,
              style: AppText.body.copyWith(
                fontFamily: 'monospace',
                fontSize: 12.5,
              ),
              maxLines: 1,
            ),
          ),
          DepositCopyButton(value: value, label: copyLabel),
        ],
      ),
    );
  }
}

/// A text button that puts [value] on the clipboard and says so.
class DepositCopyButton extends StatelessWidget {
  const DepositCopyButton({
    super.key,
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () {
        Clipboard.setData(ClipboardData(text: value));
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(context.t.wallet.deposit.copied)),
          );
      },
      style: TextButton.styleFrom(
        tapTargetSize: .shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        minimumSize: Size.zero,
      ),
      child: Text(
        label,
        style: AppText.captionStrong.copyWith(color: Palette.yellow),
      ),
    );
  }
}

/// Links a transaction to whatever explorer this deployment is pointed at.
/// Renders nothing when there is none — a dead link is worse than no link.
class DepositExplorerLink extends StatelessWidget {
  const DepositExplorerLink({
    super.key,
    required this.txHash,
    required this.urlTemplate,
    this.isCompact = false,
  });

  final String txHash;
  final String urlTemplate;

  /// Just the arrow — for a table cell that already shows the short hash.
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    if (urlTemplate.isEmpty) return const SizedBox.shrink();

    final url = urlTemplate.replaceFirst('{tx}', txHash);

    return TextButton(
      onPressed: () => launchUrl(Uri.parse(url), mode: .externalApplication),
      style: TextButton.styleFrom(
        tapTargetSize: .shrinkWrap,
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
      ),
      child: Text(
        isCompact ? '↗' : '${context.t.wallet.deposit.explorer} ↗',
        style: AppText.captionStrong.copyWith(color: Palette.yellow),
      ),
    );
  }
}

/// The two-column "expected vs received" panel the partial and overpaid
/// screens both need.
class DepositAmountPair extends StatelessWidget {
  const DepositAmountPair({
    super.key,
    required this.leftLabel,
    required this.leftValue,
    required this.rightLabel,
    required this.rightValue,
    required this.isRightGood,
  });

  final String leftLabel;
  final String leftValue;
  final String rightLabel;
  final String rightValue;
  final bool isRightGood;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 10,
      children: [
        Expanded(
          child: _AmountCell(
            label: leftLabel,
            value: leftValue,
            color: Palette.ink,
          ),
        ),
        Expanded(
          child: _AmountCell(
            label: rightLabel,
            value: rightValue,
            color: isRightGood ? Palette.green : Palette.ink,
          ),
        ),
      ],
    );
  }
}

class _AmountCell extends StatelessWidget {
  const _AmountCell({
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(
            label,
            style: AppText.caption.copyWith(color: Palette.inkFaint),
            overflow: .ellipsis,
          ),
          const SizedBox(height: 4),
          Text(value, style: AppText.h3.copyWith(color: color)),
        ],
      ),
    );
  }
}

/// Names a transfer that arrived without matching the open request — wrong
/// token, or after the window closed. It was credited all the same, and saying
/// so is the difference between "we missed it" and "it is already yours".
class DepositStrayNotice extends StatelessWidget {
  const DepositStrayNotice({super.key, required this.deposits});

  final List<WalletDeposit> deposits;

  @override
  Widget build(BuildContext context) {
    if (deposits.isEmpty) return const SizedBox.shrink();

    final t = context.t.wallet.deposit;
    final total = deposits.fold<double>(0, (sum, d) => sum + d.amountUsd);

    final networkLabel = switch (deposits.first.network) {
      .eth => context.t.wallet.network.eth,
      .trx => context.t.wallet.network.trx,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(t.strayTitle, style: AppText.captionStrong),
          const SizedBox(height: 4),
          Text(
            t.strayNote(
              amount: '\$${total.toStringAsFixed(2)}',
              network: networkLabel,
            ),
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
        ],
      ),
    );
  }
}
