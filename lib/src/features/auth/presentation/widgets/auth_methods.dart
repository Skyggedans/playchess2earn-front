import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The 2×2 grid of social sign-in buttons (mockup `SocialRow`). Google is wired
/// to [onGoogle]; the rest are stubbed to [onStub] until they have a backend.
class SocialRow extends StatelessWidget {
  const SocialRow({super.key, required this.onGoogle, required this.onStub});

  final VoidCallback onGoogle;
  final VoidCallback onStub;

  @override
  Widget build(BuildContext context) {
    final t = context.t.auth.methods;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _SocialButton(
                asset: 'assets/svg/google.svg',
                label: t.google,
                onPressed: onGoogle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SocialButton(
                asset: 'assets/svg/apple.svg',
                label: t.apple,
                onPressed: onStub,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _SocialButton(
                asset: 'assets/svg/x.svg',
                label: t.x,
                onPressed: onStub,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SocialButton(
                asset: 'assets/svg/meta.svg',
                label: t.meta,
                onPressed: onStub,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.asset,
    required this.label,
    required this.onPressed,
  });

  final String asset;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return _Tappable(
      onPressed: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Palette.navy3,
          borderRadius: AppRadii.brMd,
          border: Border.all(color: Palette.line),
        ),
        child: Row(
          mainAxisAlignment: .center,
          children: [
            SvgPicture.asset(
              asset,
              width: 18,
              height: 18,
              colorFilter: const ColorFilter.mode(Palette.ink, .srcIn),
            ),
            const SizedBox(width: 9),
            Text(label, style: AppText.bodyBold),
          ],
        ),
      ),
    );
  }
}

/// The wide "Sign up/in with wallet" row (mockup `WalletBtn`).
///
/// A null [onPressed] dims the row and swaps the subtitle for [subtitle] — used
/// when no browser wallet is installed. A button that looks live and then only
/// explains itself after a tap wastes the tap.
class WalletButton extends StatelessWidget {
  const WalletButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.subtitle,
    this.isBusy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final String? subtitle;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.45 : 1,
      child: _Tappable(
        onPressed: onPressed ?? () {},
        child: Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: Palette.navy3,
            borderRadius: AppRadii.brMd,
            border: Border.all(color: Palette.line),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: .center,
                decoration: BoxDecoration(
                  color: Palette.yellowFill12,
                  borderRadius: AppRadii.brSm,
                ),
                child: SvgPicture.asset(
                  'assets/svg/wallet.svg',
                  width: 18,
                  height: 18,
                  colorFilter: const ColorFilter.mode(Palette.yellow, .srcIn),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisSize: .min,
                  children: [
                    Text(label, style: AppText.bodyBold),
                    const SizedBox(height: 2),
                    Text(
                      subtitle ?? context.t.auth.methods.walletSubtitle,
                      style: AppText.captionFaint.copyWith(fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              if (isBusy)
                const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Palette.yellow,
                  ),
                )
              else
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: Palette.inkFaint,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The "or with email" divider between the social methods and the form.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        children: [
          const Expanded(child: Divider(color: Palette.line, height: 1)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              context.t.auth.methods.orWithEmail.toUpperCase(),
              style: AppText.label.copyWith(
                fontSize: 10.5,
                letterSpacing: 1.2,
                color: Palette.inkFaint,
              ),
            ),
          ),
          const Expanded(child: Divider(color: Palette.line, height: 1)),
        ],
      ),
    );
  }
}

/// A tap wrapper giving the mockup's subtle press feedback + hover cursor,
/// shared by the social and wallet buttons.
class _Tappable extends StatelessWidget {
  const _Tappable({required this.onPressed, required this.child});

  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: onPressed, child: child),
    );
  }
}
