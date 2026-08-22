import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';

/// The brand's offer to players.
///
/// The code is shown in plain text and copied on tap. Nothing here claims a
/// redemption count: redeeming happens at the merchant and the platform cannot
/// see it. What a brand gets told about is copies.
class BrandPerkBlock extends HookWidget {
  const BrandPerkBlock({
    super.key,
    required this.perk,
    required this.accent,
    required this.onCopied,
  });

  final SponsorPerk perk;
  final String? accent;
  final VoidCallback onCopied;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.perk;
    final hasCopied = useState(false);
    final tone = accentOf(accent);
    final description = perk.description;
    final validUntil = perk.validUntil;

    Future<void> copy() async {
      await Clipboard.setData(ClipboardData(text: perk.code));

      hasCopied.value = true;
      onCopied();
    }

    return SurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              Expanded(child: Text(t.title, style: AppText.h2)),
              Pill(child: Text(t.tag)),
            ],
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: copy,
            child: DottedCodeChip(code: perk.code, tone: tone),
          ),
          const SizedBox(height: 8),
          Text(
            hasCopied.value ? t.copied : t.copy,
            style: AppText.captionFaint.copyWith(
              color: hasCopied.value ? Palette.green : Palette.inkFaint,
            ),
          ),
          if (description != null) ...[
            const SizedBox(height: 10),
            Text(description, style: AppText.caption),
          ],
          if (validUntil != null) ...[
            const SizedBox(height: 6),
            Text(
              t.validUntil(date: formatEventDate(validUntil, DateTime.now())),
              style: AppText.captionFaint,
            ),
          ],
        ],
      ),
    );
  }
}

/// The promo code, drawn as the design's dashed chip.
class DottedCodeChip extends StatelessWidget {
  const DottedCodeChip({super.key, required this.code, required this.tone});

  final String code;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.10),
        borderRadius: AppRadii.brSm,
        border: Border.all(color: tone.withValues(alpha: 0.55)),
      ),
      child: Text(
        code,
        textAlign: .center,
        style: AppText.bodyBold.copyWith(color: tone, letterSpacing: 1.5),
      ),
    );
  }
}
