import 'package:flutter/material.dart';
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
class SettingsErrorCard extends StatelessWidget {
  const SettingsErrorCard({super.key});

  @override
  Widget build(BuildContext context) {
    return _StatusCard(
      child: Text(
        context.t.settings.loadFailed,
        style: AppText.bodyBold.copyWith(color: Palette.inkDim),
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
