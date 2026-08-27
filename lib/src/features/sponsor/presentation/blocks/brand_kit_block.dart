import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/shared/domain/image_kind.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_logo.dart';

/// The logo, the accent and the player perk — everything the brand's own
/// chrome is drawn from.
///
/// The size and type checks are mirrored from the server so a bad file is
/// refused before it is uploaded rather than after. The server is still the
/// authority: it also sniffs the magic bytes, which a client cannot be trusted
/// to do.
class BrandKitBlock extends HookConsumerWidget {
  const BrandKitBlock({super.key, required this.brand});

  final Brand brand;

  /// 512 KiB, matching `SponsorProperties.logoMaxBytes`.
  static const int _maxBytes = 524288;

  // No WebP: the server has no reader for it, so one was sniffed as genuine
  // and then refused as unreadable.
  static const List<String> _extensions = ['png', 'jpg', 'jpeg'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.kit;
    final isBusy = useState(false);
    final error = useState<String?>(null);

    Future<void> pickLogo() async {
      if (isBusy.value) return;

      final picked = await FilePicker.platform.pickFiles(
        type: .custom,
        allowedExtensions: _extensions,
        withData: true,
      );

      final file = picked?.files.singleOrNull;
      final bytes = file?.bytes;

      if (bytes == null) return;

      if (bytes.length > _maxBytes) {
        error.value = t.logoTooBig;

        return;
      }

      final contentType = sniffImageContentType(bytes);

      if (contentType == null || contentType == 'image/webp') {
        error.value = t.logoWrongType;

        return;
      }

      isBusy.value = true;
      error.value = null;

      try {
        await ref.read(uploadBrandLogoUseCaseProvider)(
          brand.slug,
          bytes,
          filename: file?.name ?? 'logo',
          contentType: contentType,
        );

        ref.invalidate(brandProvider(brand.slug));
        ref.invalidate(sponsorPageProvider(brand.slug));
      } catch (_) {
        error.value = t.logoFailed;
      } finally {
        isBusy.value = false;
      }
    }

    final message = error.value;

    return SurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(t.title, style: AppText.h2),
          const SizedBox(height: 14),
          Row(
            children: [
              BrandLogo(
                name: brand.name,
                logoUrl: brand.logoUrl,
                accent: brand.accent,
                size: 64,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisSize: .min,
                  children: [
                    GhostButton(
                      onPressed: brand.myRole.canEditBrand && !isBusy.value
                          ? pickLogo
                          : null,
                      child: Text(t.uploadLogo),
                    ),
                    const SizedBox(height: 6),
                    Text(t.logoHint, style: AppText.captionFaint),
                  ],
                ),
              ),
            ],
          ),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(message, style: AppText.caption.copyWith(color: Palette.red)),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Text(t.accent, style: AppText.caption),
              const SizedBox(width: 10),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: accentOf(brand.accent),
                  borderRadius: AppRadii.brSm,
                  border: Border.all(color: Palette.line),
                ),
              ),
              const SizedBox(width: 10),
              Text(brand.accent ?? '—', style: AppText.captionStrong),
            ],
          ),
          if (brand.perkCode != null) ...[
            const SizedBox(height: 16),
            Text(t.perkCode, style: AppText.caption),
            const SizedBox(height: 4),
            Text(brand.perkCode!, style: AppText.bodyBold),
            if (brand.perkDescription != null) ...[
              const SizedBox(height: 6),
              Text(brand.perkDescription!, style: AppText.captionFaint),
            ],
          ],
        ],
      ),
    );
  }
}
