import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/brand_register_dialog.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_labels.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_logo.dart';

/// The brands the viewer acts for.
///
/// Authenticated and never indexed — `/brand` is disallowed in robots, and the
/// public half of a brand lives at `/sponsor/{slug}`.
class BrandsPage extends ConsumerWidget {
  const BrandsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brands;
    final brands = ref.watch(myBrandsProvider);

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppLayout.contentSidePadding,
                28,
                AppLayout.contentSidePadding,
                AppLayout.contentBottomPadding,
              ),
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  Text(t.title, style: AppText.h3),
                  const SizedBox(height: 8),
                  Text(t.subtitle, style: AppText.caption),
                  const SizedBox(height: 20),
                  brands.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, _) => Text(t.empty, style: AppText.caption),
                    data: (rows) => rows.isEmpty
                        ? _Empty(onRegister: () => _register(context, ref))
                        : _Brands(brands: rows),
                  ),
                  const SizedBox(height: 24),
                  if (brands.value?.isNotEmpty ?? false)
                    Align(
                      alignment: .centerLeft,
                      child: GhostButton(
                        onPressed: () => _register(context, ref),
                        child: Text(t.register),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _register(BuildContext context, WidgetRef ref) async {
    final slug = await showBrandRegisterDialog(context);

    if (slug == null || !context.mounted) return;

    ref.invalidate(myBrandsProvider);

    BrandRoute(slug).go(context);
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onRegister});

  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brands;

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: EmptyState(
        title: t.empty,
        subtitle: t.emptyHint,
        alignment: .start,
        // The card brings its own padding; the empty state must not add a
        // second helping of it inside.
        padding: EdgeInsets.zero,
        action: GoldButton(onPressed: onRegister, child: Text(t.register)),
      ),
    );
  }
}

class _Brands extends StatelessWidget {
  const _Brands({required this.brands});

  final List<BrandSummary> brands;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        for (final brand in brands)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: () => BrandRoute(brand.slug).go(context),
              child: SurfaceCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    BrandLogo(
                      name: brand.name,
                      logoUrl: brand.logoUrl,
                      accent: brand.accent,
                      size: 44,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: .start,
                        mainAxisSize: .min,
                        children: [
                          Text(brand.name, style: AppText.bodyBold),
                          const SizedBox(height: 2),
                          Text(
                            roleLabel(context, brand.myRole),
                            style: AppText.captionFaint,
                          ),
                        ],
                      ),
                    ),
                    Pill(
                      foreground: statusTone(brand.status),
                      child: Text(statusLabel(context, brand.status)),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
