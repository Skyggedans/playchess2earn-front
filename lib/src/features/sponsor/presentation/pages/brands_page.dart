import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/brand_register_dialog.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/campaign_edit_dialog.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_labels.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_logo.dart';

/// The brands the viewer acts for.
///
/// Authenticated and never indexed — `/brand` is disallowed in robots, and the
/// public half of a brand lives at `/sponsor/{slug}`.
///
/// With a [package] (`/brand?package=series`, from "Start now" on /sponsors)
/// the page does not wait to be told what comes next: no brand yet, it asks
/// for one and then opens the campaign for it; one brand, it opens the campaign
/// at once; several, it asks which brand and opens the campaign on that one.
class BrandsPage extends HookConsumerWidget {
  const BrandsPage({super.key, this.package});

  /// The package id chosen on /sponsors, if the visitor came from there.
  final String? package;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brands;
    final brands = ref.watch(myBrandsProvider);
    final rows = brands.value;
    final isStarted = useRef(false);

    // Only a package sold self-serve carries into the dialog: a hand-made or
    // stale link would otherwise open a form every save of which is refused.
    // While the list loads there is no package yet, and the effect waits.
    final tier = package == null
        ? null
        : packageById(ref.watch(sponsorPackagesProvider).value, package);
    final chosen = tier != null && tier.isSelfServe ? package : null;

    // Once per visit: the list is invalidated after a registration, and the
    // new row must not open a second dialog behind the first.
    useEffect(() {
      if (chosen == null || rows == null || isStarted.value) return null;

      if (rows.length > 1) return null;

      // A brand the viewer cannot spend for would only refuse every save.
      if (rows.isNotEmpty && !rows.single.myRole.canSpend) return null;

      isStarted.value = true;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;

        if (rows.isEmpty) {
          _register(context, ref, chosen);
        } else {
          _openCampaign(context, rows.single.slug, chosen);
        }
      });

      return null;
    }, [rows, chosen]);

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          top: 28,
          maxWidth: 900,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Text(t.title, style: AppText.h3),
              const SizedBox(height: 8),
              Text(t.subtitle, style: AppText.caption),
              if (chosen != null && (rows?.isNotEmpty ?? false)) ...[
                const SizedBox(height: 8),
                Text(t.pickForPackage, style: AppText.caption),
              ],
              const SizedBox(height: 20),
              brands.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Text(t.empty, style: AppText.caption),
                data: (rows) => rows.isEmpty
                    ? _Empty(onRegister: () => _register(context, ref, chosen))
                    : _Brands(
                        brands: rows,
                        onOpen: (brand) =>
                            chosen == null || !brand.myRole.canSpend
                            ? BrandRoute(brand.slug).go(context)
                            : _openCampaign(context, brand.slug, chosen),
                      ),
              ),
              const SizedBox(height: 24),
              if (rows?.isNotEmpty ?? false)
                Align(
                  alignment: .centerLeft,
                  child: GhostButton(
                    onPressed: () => _register(context, ref, chosen),
                    child: Text(t.register),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Registers a brand. With a package in hand the campaign for it follows;
  /// without one, or if that dialog is dismissed, the new brand's page opens.
  Future<void> _register(
    BuildContext context,
    WidgetRef ref,
    String? chosen,
  ) async {
    final slug = await showBrandRegisterDialog(context);

    if (slug == null || !context.mounted) return;

    ref.invalidate(myBrandsProvider);

    if (chosen != null && await _openCampaign(context, slug, chosen)) return;

    if (!context.mounted) return;

    BrandRoute(slug).go(context);
  }

  /// Opens the new-campaign dialog for the package, and the campaign once it
  /// is saved. False when the dialog was dismissed.
  Future<bool> _openCampaign(
    BuildContext context,
    String slug,
    String chosen,
  ) async {
    final campaign = await showCampaignEditDialog(
      context,
      slug: slug,
      package: chosen,
    );

    if (campaign == null || !context.mounted) return false;

    BrandCampaignRoute(slug, '${campaign.id}').go(context);

    return true;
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
  const _Brands({required this.brands, required this.onOpen});

  final List<BrandSummary> brands;
  final void Function(BrandSummary brand) onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        for (final brand in brands)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: () => onOpen(brand),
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
