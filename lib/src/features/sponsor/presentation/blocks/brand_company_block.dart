import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:url_launcher/url_launcher.dart';

/// The company facts.
///
/// "Verified by PlayInChess" is worded that way on purpose. A person read
/// the application and said yes; there is no KYB provider behind it, and
/// borrowing that word would claim an assurance nobody performed.
class BrandCompanyBlock extends StatelessWidget {
  const BrandCompanyBlock({super.key, required this.company, this.onWebsite});

  final SponsorCompany company;

  /// Called as the viewer leaves for the brand's site — the sponsor page's
  /// click (EG-785).
  final VoidCallback? onWebsite;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.company;
    final website = company.website;

    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(t.title, style: AppText.h2),
          const SizedBox(height: 12),
          if (company.legalName != null)
            _Row(
              label: t.legalName,
              value: Text(company.legalName!, style: AppText.captionStrong),
            ),
          _Row(
            label: t.industry,
            value: Text(company.industry, style: AppText.captionStrong),
          ),
          if (company.headquarters != null)
            _Row(
              label: t.headquarters,
              value: Text(company.headquarters!, style: AppText.captionStrong),
            ),
          if (website != null)
            _Row(
              label: t.website,
              value: InkWell(
                onTap: () {
                  onWebsite?.call();
                  launchUrl(Uri.parse(website));
                },
                child: Text(
                  '${_host(website)} ↗',
                  style: AppText.captionStrong.copyWith(
                    color: Palette.blueBright,
                  ),
                ),
              ),
            ),
          if (company.isVerified)
            _Row(
              label: t.status,
              value: Text(
                '${t.verifiedValue} ✓',
                style: AppText.captionStrong.copyWith(color: Palette.green),
              ),
            ),
        ],
      ),
    );
  }

  String _host(String website) {
    final uri = Uri.tryParse(website);

    if (uri == null || uri.host.isEmpty) return website;

    return uri.host;
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Expanded(child: Text(label, style: AppText.caption)),
          const SizedBox(width: 12),
          Flexible(
            child: Align(alignment: .centerRight, child: value),
          ),
        ],
      ),
    );
  }
}
