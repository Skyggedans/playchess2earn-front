import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The landing's public top bar: brand wordmark, a "watch a live game" link, a
/// ghost "Sign in" and a gold "Start playing".
class PublicNav extends StatelessWidget {
  const PublicNav({
    super.key,
    required this._onStart,
    required this._onSignIn,
    required this._onWatch,
  });

  final VoidCallback _onStart;
  final VoidCallback _onSignIn;
  final VoidCallback _onWatch;

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.nav;
    final isTight = MediaQuery.sizeOf(context).width <= 640;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Palette.navy0,
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            child: Row(
              children: [
                const _Brand(),
                const Spacer(),
                if (!isTight) ...[
                  _WatchLink(label: t.watch, onTap: _onWatch),
                  const SizedBox(width: 18),
                ],
                GhostButton(
                  onPressed: _onSignIn,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Text(t.signin),
                ),
                const SizedBox(width: 10),
                GoldButton(
                  onPressed: _onStart,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Text(t.start),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The "♟ PlayChess2Earn" wordmark, with the gold `2`.
class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      children: [
        const Text('♟', style: AppText.brandMark),
        const SizedBox(width: 8),
        Text.rich(
          const TextSpan(
            children: [
              TextSpan(text: 'PlayChess'),
              TextSpan(
                text: '2',
                style: TextStyle(color: Palette.yellow),
              ),
              TextSpan(text: 'Earn'),
            ],
          ),
          style: AppText.brand,
        ),
      ],
    );
  }
}

class _WatchLink extends StatelessWidget {
  const _WatchLink({required this._label, required this._onTap});

  final String _label;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      behavior: .opaque,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Row(
          mainAxisSize: .min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Palette.green,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(_label, style: AppText.captionStrong),
          ],
        ),
      ),
    );
  }
}
