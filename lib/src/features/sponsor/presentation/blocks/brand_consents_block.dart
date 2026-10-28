import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/network/api/refusal.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_labels.dart';

/// Who currently agrees to be named by the brand, grouped by what they agreed
/// to.
///
/// The server drops a withdrawn row rather than marking it, so what is listed
/// is exactly who may be named today. A purpose this build cannot name is left
/// out instead of being listed under a heading that would be a guess. A role
/// the server does not show the list to sees no block, not an error box on a
/// page whose other parts are fine — but a backend that is *down* is a
/// different thing and says so (EG-629): hiding the section left the brand
/// unable to tell a failure from "nobody has agreed yet".
class BrandConsentsBlock extends ConsumerWidget {
  const BrandConsentsBlock({super.key, required this._slug});

  final String _slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.consents;
    final read = ref.watch(brandConsentsProvider(_slug));
    final consents = read.value;

    // A refusal is this viewer's answer and the block goes away; anything
    // else is a fault worth a line. Still loading is neither.
    if (consents == null) {
      final isRefused = read.error == null || isRefusalError(read.error);

      if (isRefused) return const SizedBox.shrink();

      return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: SurfaceCard(
          key: E2eKeys.brandConsents,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              Text(t.title, style: AppText.h3),
              const SizedBox(height: 12),
              Text(t.loadFailed, style: AppText.caption),
            ],
          ),
        ),
      );
    }

    final groups = SponsorConsentPurpose.values
        .where((purpose) => purpose != .unknown)
        .map((purpose) => (purpose, _of(consents, purpose)))
        .toList();

    final isEmpty = groups.every((group) => group.$2.isEmpty);

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: SurfaceCard(
        key: E2eKeys.brandConsents,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            Text(t.title, style: AppText.h3),
            const SizedBox(height: 12),
            if (isEmpty) Text(t.empty, style: AppText.caption),
            for (final (purpose, rows) in groups)
              if (rows.isNotEmpty) _Group(purpose: purpose, rows: rows),
          ],
        ),
      ),
    );
  }

  List<SponsorConsent> _of(
    List<SponsorConsent> consents,
    SponsorConsentPurpose purpose,
  ) => consents
      .where((row) => SponsorConsentPurpose.fromWire(row.purpose) == purpose)
      .toList();
}

class _Group extends StatelessWidget {
  const _Group({required this._purpose, required this._rows});

  final SponsorConsentPurpose _purpose;
  final List<SponsorConsent> _rows;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.consents;
    final now = DateTime.now();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(
            consentPurposeLabel(context, _purpose) ?? '',
            style: AppText.captionStrong,
          ),
          const SizedBox(height: 4),
          ..._rows.map((row) {
            final at = row.grantedAt;

            return Text(
              t.person(
                nickname: row.nickname ?? '—',
                date: at == null ? '—' : formatEventDate(at, now),
              ),
              style: AppText.caption,
            );
          }),
        ],
      ),
    );
  }
}
