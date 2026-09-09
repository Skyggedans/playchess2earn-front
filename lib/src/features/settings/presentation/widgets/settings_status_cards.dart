import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The card-shaped placeholder shown while the settings are loading.
class SettingsLoadingCard extends StatelessWidget {
  const SettingsLoadingCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const _StatusCard(
      child: SizedBox(
        width: 28,
        height: 28,
        child: CircularProgressIndicator(
          strokeWidth: 2.4,
          color: Palette.yellow,
        ),
      ),
    );
  }
}

/// The card-shaped placeholder shown when the settings failed to load.
///
/// [onRetry] is optional only because not every caller has something to
/// invalidate; where there is one, the card must offer it — a dead end that
/// only a page reload escapes is not a state, it is a wall.
class SettingsErrorCard extends StatelessWidget {
  const SettingsErrorCard({super.key, this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return _StatusCard(
      child: Column(
        mainAxisSize: .min,
        children: [
          Text(
            context.t.settings.loadFailed,
            style: AppText.bodyBold.copyWith(color: Palette.inkDim),
          ),
          if (onRetry case final retry?) ...[
            const SizedBox(height: 12),
            GhostButton(
              onPressed: retry,
              child: Text(context.t.user.profile.recentGames.retry),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      alignment: .center,
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brXl,
        border: Border.all(color: Palette.line),
      ),
      child: child,
    );
  }
}
