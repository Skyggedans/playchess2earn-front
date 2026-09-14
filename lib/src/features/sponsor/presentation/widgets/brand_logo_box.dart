import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/brand_logo_picker.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_logo.dart';

/// `spf-logobox` — the brand's logo where the wizard attaches the brand, and
/// the way to give it one when the kit has none yet.
///
/// A brand with a logo shows it, as the lobby and the header will. A brand
/// without one shows the storyboard's dashed box with a ✦: tapping it picks a
/// file, writes it to the kit — the one logo, the same everywhere — and hands
/// the new url back so the draft's preview repaints at once. An organizer who
/// may not edit the kit sees the brand's initial and no box; the affordance
/// would promise something the role cannot do.
class BrandLogoBox extends HookConsumerWidget {
  const BrandLogoBox({
    super.key,
    required this.name,
    required this.logoUrl,
    required this.accent,
    required this.slug,
    required this.isEditable,
    required this.onUploaded,
    required this.onError,
    this.size = 40,
  });

  final String name;
  final String? logoUrl;

  /// The kit's `#rrggbb`, or null for the house gold.
  final String? accent;

  /// The brand's slug to write the kit through; null when the brand is not
  /// known yet, which also means nothing can be uploaded.
  final String? slug;
  final bool isEditable;

  /// The kit's new logo url once the upload landed.
  final ValueChanged<String?> onUploaded;

  /// What went wrong, in words the caller can show beside the box — or null
  /// once a new attempt starts.
  final ValueChanged<String?> onError;
  final double size;

  /// The tap target, for a test to find without enabling semantics.
  static const Key uploadKey = ValueKey('brand-logo-upload');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.kit;
    final isBusy = useState(false);
    final slug = this.slug;
    final isUploadable = isEditable && slug != null;

    Future<void> upload() async {
      if (isBusy.value || slug == null) return;

      final picked = await pickBrandLogo();
      final BrandLogoFile file;

      switch (picked) {
        case BrandLogoCancelled():
          return;
        case BrandLogoTooBig():
          onError(t.logoTooBig);

          return;
        case BrandLogoWrongType():
          onError(t.logoWrongType);

          return;
        case BrandLogoFile():
          file = picked;
      }

      isBusy.value = true;
      onError(null);

      try {
        final brand = await ref.read(uploadBrandLogoUseCaseProvider)(
          slug,
          file.bytes,
          filename: file.filename,
          contentType: file.contentType,
        );

        // The kit changed under every reader: the brand's own page, the
        // public one, and the wizard's brand list — which is `keepAlive`.
        ref.invalidate(brandProvider(slug));
        ref.invalidate(sponsorPageProvider(slug));
        ref.invalidate(myBrandsProvider);

        onUploaded(brand.logoUrl);
      } catch (_) {
        onError(t.logoFailed);
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    final Widget box;

    if (isBusy.value) {
      box = SizedBox(
        width: size,
        height: size,
        child: const Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    } else if (logoUrl != null || !isUploadable) {
      box = BrandLogo(name: name, logoUrl: logoUrl, accent: accent, size: size);
    } else {
      box = _DashedBox(tone: accentOf(accent), size: size);
    }

    if (!isUploadable) return box;

    return Tooltip(
      message: t.uploadLogo,
      child: InkWell(
        key: uploadKey,
        borderRadius: AppRadii.brSm,
        onTap: upload,
        child: Semantics(button: true, label: t.uploadLogo, child: box),
      ),
    );
  }
}

/// The storyboard's dashed square with a ✦ in the brand's accent.
class _DashedBox extends StatelessWidget {
  const _DashedBox({required this.tone, required this.size});

  final Color tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(color: tone.withValues(alpha: 0.6)),
      child: SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Text(
            '✦',
            style: AppText.bodyBold.copyWith(color: tone, fontSize: 16),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color});

  final Color color;

  static const double _dash = 4;
  static const double _gap = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = .stroke
      ..strokeWidth = 1.5;

    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          AppRadii.brSm.topLeft,
        ).deflate(0.75),
      );

    for (final metric in outline.computeMetrics()) {
      var start = 0.0;

      while (start < metric.length) {
        final end = (start + _dash).clamp(0.0, metric.length);

        canvas.drawPath(metric.extractPath(start, end), paint);
        start = end + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}
