import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The global "not found" screen — shown for unknown routes and when a page's
/// underlying resource 404s (e.g. a game opened with a non-existent id). Renders
/// inside [MainScaffold], so it inherits the app bar and background gradient.
class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.shell.notFound;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.page),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: .min,
            children: [
              Text(
                l10n.code,
                style: AppText.display.copyWith(
                  fontSize: 96,
                  color: Palette.yellow,
                  height: 1,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.title,
                textAlign: .center,
                style: AppText.display.copyWith(fontSize: 28),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.message,
                textAlign: .center,
                style: AppText.caption.copyWith(
                  color: Palette.inkDim,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 26),
              GoldButton(
                onPressed: () => context.go('/'),
                child: Row(
                  mainAxisSize: .min,
                  spacing: 8,
                  children: [
                    const Icon(Icons.home_outlined, size: 18),
                    Text(l10n.backHome),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
