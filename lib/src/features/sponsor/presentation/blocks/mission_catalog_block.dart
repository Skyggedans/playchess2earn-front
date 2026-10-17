import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/mission_labels.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/mission_ban_list.dart';

/// What a brand can buy as a mission, and what it can never buy.
///
/// Read from the server's public list, so a template that ships appears here
/// without a release. The titles and the group names stay in the app: a
/// template or a category this build has no words for is skipped rather than
/// drawn under a raw wire name.
class MissionCatalogBlock extends ConsumerWidget {
  const MissionCatalogBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.catalog;
    final catalog = ref.watch(missionCatalogProvider);

    return Column(
      key: E2eKeys.sponsorCatalog,
      crossAxisAlignment: .stretch,
      children: [
        Text(t.title, style: AppText.h3),
        const SizedBox(height: 8),
        Text(t.subtitle, style: AppText.caption),
        const SizedBox(height: 20),
        const MissionBanList(),
        const SizedBox(height: 20),
        catalog.when(
          loading: () => const PfCardSpinner(),
          error: (_, _) => PfError(
            t.loadFailed,
            onRetry: () => ref.invalidate(missionCatalogProvider),
          ),
          data: (templates) => _Groups(templates: templates),
        ),
      ],
    );
  }
}

class _Groups extends StatelessWidget {
  const _Groups({required this.templates});

  final List<MissionTemplateOption> templates;

  @override
  Widget build(BuildContext context) {
    final groups = [
      for (final group in _CatalogGroup.values)
        (
          group,
          templates
              .where(
                (option) =>
                    option.category == group.category &&
                    option.template != .unknown &&
                    // A reward kind this build predates would read as cash.
                    (option.reward == 'CASH' || option.reward == 'PROMO_CODE'),
              )
              .toList(),
        ),
    ].where((entry) => entry.$2.isNotEmpty).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.isNarrowerThan(Breakpoints.phone)
            ? 1
            : constraints.isNarrowerThan(Breakpoints.desktop)
            ? 2
            : constraints.maxWidth < 1400
            ? 3
            : 5;

        final width = (constraints.maxWidth - _gap * (columns - 1)) / columns;

        return Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final (group, rows) in groups)
              SizedBox(
                key: E2eKeys.sponsorCatalogGroup(group.category),
                width: width,
                child: _GroupCard(group: group, rows: rows),
              ),
          ],
        );
      },
    );
  }

  static const double _gap = 10;
}

/// The five groups, in the order the mockup draws them, with its colours.
enum _CatalogGroup {
  presence('PRESENCE', Palette.green),
  audience('AUDIENCE', Palette.yellow),
  skill('SKILL', Color(0xFF9DB5FF)),
  brand('BRAND', Color(0xFFDDE66A)),
  advocacy('ADVOCACY', Color(0xFFFF9B82));

  const _CatalogGroup(this.category, this.color);

  final String category;
  final Color color;

  String label(BuildContext context) {
    final t = context.t.sponsor.catalog;

    return switch (this) {
      presence => t.presence,
      audience => t.audience,
      skill => t.skill,
      brand => t.brand,
      advocacy => t.advocacy,
    };
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group, required this.rows});

  final _CatalogGroup group;
  final List<MissionTemplateOption> rows;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Palette.navy2,
        border: Border.all(color: Palette.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Align(
              alignment: .centerLeft,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: group.color.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  child: Text(
                    group.label(context),
                    style: AppText.statusLabel.copyWith(
                      color: group.color,
                      fontWeight: .w900,
                      letterSpacing: .7,
                    ),
                  ),
                ),
              ),
            ),
            for (final option in rows) ...[
              const SizedBox(height: 8),
              _Row(option: option),
            ],
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.option});

  final MissionTemplateOption option;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.catalog;

    final reward = option.reward == 'PROMO_CODE' ? t.promoCode : t.cash;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Palette.navy1,
        border: Border.all(color: Palette.line),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Text(
              missionTitle(
                context,
                option.template,
                threshold: option.defaultThreshold,
              ),
              style: AppText.bodyBold,
            ),
            const SizedBox(height: 4),
            Text(
              missionTriggerCode(option.trigger),
              style: AppText.statusLabel.copyWith(
                color: Palette.yellow,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 4),
            Text(
              t.meta(reward: reward, cap: option.capPerPlayer),
              style: AppText.statusLabel,
            ),
          ],
        ),
      ),
    );
  }
}
