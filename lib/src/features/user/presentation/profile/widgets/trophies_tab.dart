import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/ring.dart';
import 'package:playchess2earn/src/features/user/application/trophies_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/trophy.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/trophy_catalog.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/trophy_state.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/medal.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_bits.dart';

/// Below this the hero's three columns stack.
const double _heroStackBreakpoint = Breakpoints.tablet;

/// Below this the trophy grid drops to a single column.
const double _gridStackBreakpoint = Breakpoints.phone;

/// The Trophies tab: a level dial and trophy cabinet, category filters and the
/// tiered trophy grid. Unlike the other tabs it has no right rail — the grid
/// wants the full width.
///
/// Falls back to demo data when [userId] is null (a signed-out visitor).
class TrophiesTab extends ConsumerWidget {
  const TrophiesTab({super.key, required this.userId, required this.isOwn});

  final int? userId;
  final bool isOwn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = userId;

    if (id == null) {
      return _TrophiesView(trophies: demoTrophies, isOwn: isOwn);
    }

    return ref
        .watch(trophiesProvider(id))
        .when(
          data: (trophies) => _TrophiesView(trophies: trophies, isOwn: isOwn),
          loading: () => const _Status(child: PfSpinner()),
          error: (_, _) => _Status(
            child: Text(
              context.t.user.profile.trophies.cantLoad,
              style: AppText.bodyBold.copyWith(color: Palette.inkDim),
            ),
          ),
        );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Center(child: child),
    );
  }
}

class _TrophiesView extends HookWidget {
  const _TrophiesView({required this.trophies, required this.isOwn});

  final List<Trophy> trophies;
  final bool isOwn;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.trophies;
    final selected = useState('all');

    final category = trophyCategoryFilters
        .firstWhere((f) => f.key == selected.value)
        .category;

    final shown = category == null
        ? trophies
        : trophies.where((x) => x.category == category).toList();

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          _Hero(trophies: trophies),
          const SizedBox(height: 18),
          _CategoryChips(
            trophies: trophies,
            selected: selected.value,
            onSelect: (key) => selected.value = key,
          ),
          const SizedBox(height: 14),
          _TrophyGrid(trophies: shown),
          if (isOwn) ...[
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                t.explainer,
                style: AppText.bodyDim.copyWith(fontSize: 13, height: 1.55),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---- hero (level dial + cabinet + tallies) ----------------------------------

class _Hero extends StatelessWidget {
  const _Hero({required this.trophies});

  final List<Trophy> trophies;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brXl,
        border: Border.all(color: Palette.line),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isStacked = constraints.maxWidth <= _heroStackBreakpoint;

          if (isStacked) {
            return Column(
              crossAxisAlignment: .stretch,
              children: [
                _LevelBlock(trophies: trophies),
                const SizedBox(height: 18),
                const Divider(color: Palette.line, height: 1),
                const SizedBox(height: 18),
                _Cabinet(trophies: trophies),
                const SizedBox(height: 18),
                const Divider(color: Palette.line, height: 1),
                const SizedBox(height: 18),
                _Tallies(trophies: trophies),
              ],
            );
          }

          return Row(
            children: [
              // Flexible, not a bare child: a Row hands unbounded width to
              // non-flex children, and the level block's text needs a bound to
              // wrap against. Loose fit keeps it at its natural size whenever
              // there is room, which is the mockup's `auto` column.
              Flexible(child: _LevelBlock(trophies: trophies)),
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 18),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: const BoxDecoration(
                    border: Border(
                      left: BorderSide(color: Palette.line),
                      right: BorderSide(color: Palette.line),
                    ),
                  ),
                  child: _Cabinet(trophies: trophies),
                ),
              ),
              _Tallies(trophies: trophies),
            ],
          );
        },
      ),
    );
  }
}

class _LevelBlock extends StatelessWidget {
  const _LevelBlock({required this.trophies});

  final List<Trophy> trophies;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.trophies;
    final totalXp = totalEarnedXp(trophies);
    final level = playerLevel(totalXp);
    final nextKey = level.nextNameKey;

    return Row(
      mainAxisSize: .min,
      children: [
        Ring(
          pct: level.progress,
          size: 92,
          stroke: 9,
          color: Palette.yellow,
          label: t.levelLabel(level: level.level),
        ),
        const SizedBox(width: 16),
        Flexible(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              Text(
                t.levels[level.nameKey]!,
                style: AppText.h3.copyWith(fontSize: 22),
              ),
              const SizedBox(height: 4),
              Text(
                // At the top of the ladder there is no next level to count
                // toward, so this would otherwise read "2,020 / 600 XP to
                // Grandmaster" — reachable, since the live trophies are worth
                // more than the ladder costs.
                nextKey == null
                    ? t.maxLevel
                    : t.xpToNext(
                        into: _thousands(level.intoLevel),
                        per: _thousands(level.perLevel),
                        next: t.levels[nextKey]!,
                      ),
                style: AppText.caption.copyWith(fontSize: 12.5),
              ),
              const SizedBox(height: 2),
              Text(
                t.totalXp(total: _thousands(totalXp)),
                style: AppText.caption.copyWith(fontSize: 12.5),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The top four unlocked trophies by XP earned — the mockup's cabinet.
class _Cabinet extends StatelessWidget {
  const _Cabinet({required this.trophies});

  final List<Trophy> trophies;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.trophies;

    final earned =
        trophies
            .where((x) => x.lock == null && trophyStateOf(x).earnedXp > 0)
            .toList()
          ..sort(
            (a, b) =>
                trophyStateOf(b).earnedXp.compareTo(trophyStateOf(a).earnedXp),
          );

    if (earned.isEmpty) {
      return EmptyState.line(t.showcaseEmpty, padding: EdgeInsets.zero);
    }

    return Row(
      mainAxisAlignment: .center,
      mainAxisSize: .min,
      children: earned
          .take(4)
          .map((trophy) => _CabinetSlot(trophy: trophy))
          .toList(),
    );
  }
}

class _CabinetSlot extends StatelessWidget {
  const _CabinetSlot({required this.trophy});

  final Trophy trophy;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.trophies;
    final state = trophyStateOf(trophy);
    final name = t.names[trophy.key.name]!;

    return Tooltip(
      message: name,
      child: SizedBox(
        width: 72,
        child: Column(
          mainAxisSize: .min,
          children: [
            Medal(
              emblem: emblemFor(trophy.key),
              color: rarityColors[trophy.rarity]!,
              tier: state.tier,
              rarity: trophy.rarity,
              isDone: state.isDone,
              size: 44,
            ),
            const SizedBox(height: 6),
            Text(
              name,
              style: AppText.label.copyWith(
                fontSize: 10.5,
                color: Palette.inkDim,
              ),
              textAlign: .center,
              maxLines: 1,
              overflow: .ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _Tallies extends StatelessWidget {
  const _Tallies({required this.trophies});

  final List<Trophy> trophies;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.trophies;
    final states = trophies.map(trophyStateOf).toList();

    // Tiers, not trophies: a player three tiers into one trophy has earned
    // three. Single trophies offer one tier each, so the total is 53, not 57.
    final tiersEarned = states.fold(0, (sum, s) => sum + s.tiersEarned);
    final tiersTotal = trophies.fold(0, (sum, x) => sum + tiersOfferedBy(x));

    final maxed = states.where((s) => s.isDone).length;

    final legendary = trophies.where((x) => x.rarity == .legendary).length;

    // A Wrap, not a Row: stacked under a narrow viewport the three tallies do
    // not fit on one line, and wrapping beats clipping them.
    return Wrap(
      spacing: 18,
      runSpacing: 10,
      alignment: .center,
      children: [
        _Tally(
          value: '$tiersEarned/$tiersTotal',
          label: t.tallyTiers,
          isHighlighted: true,
        ),
        _Tally(value: '$maxed', label: t.tallyMaxed),
        _Tally(value: '$legendary', label: t.tallyLegendary),
      ],
    );
  }
}

class _Tally extends StatelessWidget {
  const _Tally({
    required this.value,
    required this.label,
    this.isHighlighted = false,
  });

  final String value;
  final String label;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .center,
      children: [
        Text(
          value,
          style: AppText.h3.copyWith(
            fontSize: 22,
            color: isHighlighted ? Palette.yellow : Palette.ink,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppText.label.copyWith(
            fontSize: 10.5,
            color: Palette.inkDim,
            letterSpacing: 0.4,
          ),
        ),
      ],
    );
  }
}

// ---- category filter chips --------------------------------------------------

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({
    required this.trophies,
    required this.selected,
    required this.onSelect,
  });

  final List<Trophy> trophies;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: trophyCategoryFilters.map((filter) {
        final count = filter.category == null
            ? trophies.length
            : trophies.where((x) => x.category == filter.category).length;

        return _CategoryChip(
          filterKey: filter.key,
          count: count,
          isSelected: filter.key == selected,
          onTap: () => onSelect(filter.key),
        );
      }).toList(),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.filterKey,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  final String filterKey;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.trophies;

    final label = switch (filterKey) {
      'mastery' => t.catMastery,
      'grind' => t.catGrind,
      'earnings' => t.catEarnings,
      'tournaments' => t.catTournaments,
      'social' => t.catSocial,
      'fairplay' => t.catFairplay,
      _ => t.catAll,
    };

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? Palette.yellowFill14 : Palette.navy2,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: isSelected ? Palette.lineStrong : Palette.line,
          ),
        ),
        child: Row(
          mainAxisSize: .min,
          children: [
            Text(
              label,
              style: AppText.captionStrong.copyWith(
                color: isSelected ? Palette.yellow : Palette.inkDim,
              ),
            ),
            const SizedBox(width: 7),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(
                color: Palette.navy1,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: AppText.label.copyWith(
                  fontSize: 11,
                  color: isSelected ? Palette.yellow : Palette.inkDim,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---- the grid ---------------------------------------------------------------

class _TrophyGrid extends StatelessWidget {
  const _TrophyGrid({required this.trophies});

  final List<Trophy> trophies;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth <= _gridStackBreakpoint ? 1 : 2;
        const gap = 14.0;

        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: trophies
              .map(
                (t) => SizedBox(
                  width: width,
                  child: _TrophyCard(trophy: t),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _TrophyCard extends StatelessWidget {
  const _TrophyCard({required this.trophy});

  final Trophy trophy;

  @override
  Widget build(BuildContext context) {
    final state = trophyStateOf(trophy);
    final rarityColor = rarityColors[trophy.rarity]!;
    final isLocked = trophy.lock != null;

    return Opacity(
      opacity: isLocked ? 0.62 : 1,
      child: Container(
        decoration: BoxDecoration(
          color: Palette.navy2,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: state.isDone
                ? rarityColor.withValues(alpha: 0.4)
                : Palette.line,
          ),
        ),
        clipBehavior: .antiAlias,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(19, 16, 16, 16),
              child: Column(
                crossAxisAlignment: .stretch,
                mainAxisSize: .min,
                children: [
                  _CardHeader(trophy: trophy, state: state),
                  const SizedBox(height: 12),
                  _CardDescription(trophy: trophy),
                  const SizedBox(height: 12),
                  if (isLocked)
                    _LockRow(lock: trophy.lock!)
                  else if (trophy.single)
                    _SingleRow(isEarned: state.tier != null)
                  else ...[
                    _ProgressBar(
                      trophy: trophy,
                      state: state,
                      color: rarityColor,
                    ),
                    const SizedBox(height: 9),
                    _ProgressLabels(trophy: trophy, state: state),
                  ],
                ],
              ),
            ),
            // The mockup's 3px rarity stripe (its `::before`). Positioned
            // against the card's own height rather than sized by an
            // IntrinsicHeight, which cannot measure the LayoutBuilder that
            // places the progress bar's ticks. A non-uniform Border would not
            // do either — Flutter requires a uniform one to round the corners.
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 3,
              child: ColoredBox(color: rarityColor.withValues(alpha: 0.8)),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardHeader extends StatelessWidget {
  const _CardHeader({required this.trophy, required this.state});

  final Trophy trophy;
  final TrophyState state;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.trophies;
    final tier = state.tier;

    return Row(
      crossAxisAlignment: .start,
      children: [
        Medal(
          emblem: emblemFor(trophy.key),
          color: rarityColors[trophy.rarity]!,
          tier: tier,
          rarity: trophy.rarity,
          isLocked: trophy.lock != null,
          isDone: state.isDone,
          size: 52,
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      t.names[trophy.key.name]!,
                      style: AppText.bodyStrong.copyWith(fontSize: 15),
                      maxLines: 1,
                      overflow: .ellipsis,
                    ),
                  ),
                  if (tier != null) ...[
                    const SizedBox(width: 7),
                    Text(
                      _tierLabel(context, tier).toUpperCase(),
                      style: AppText.label.copyWith(
                        fontSize: 11,
                        color: tierLabelColors[tier],
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(
                _rarityLabel(context, trophy.rarity),
                style: AppText.label.copyWith(
                  fontSize: 11.5,
                  color: rarityColors[trophy.rarity],
                ),
              ),
            ],
          ),
        ),
        if (trophy.lock == null && state.earnedXp > 0) ...[
          const SizedBox(width: 8),
          Text(
            t.xpBadge(xp: '${state.earnedXp}'),
            style: AppText.captionStrong.copyWith(color: Palette.yellow),
          ),
        ],
      ],
    );
  }
}

class _CardDescription extends StatelessWidget {
  const _CardDescription({required this.trophy});

  final Trophy trophy;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.trophies;
    final rival = trophy.rival;

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: t.descs[trophy.key.name]!),
          if (rival != null)
            TextSpan(
              text: t.vsRival(rival: rival),
              style: AppText.bodyStrong.copyWith(fontSize: 13),
            ),
        ],
      ),
      style: AppText.bodyDim.copyWith(fontSize: 13),
    );
  }
}

class _LockRow extends StatelessWidget {
  const _LockRow({required this.lock});

  final TrophyLock lock;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.trophies;

    final label = switch (lock) {
      .comingSoon => t.lockComingSoon,
      .moderatorOnly => t.lockModeratorOnly,
    };

    return Row(
      children: [
        const Icon(Icons.shield_outlined, size: 12, color: Palette.inkFaint),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: AppText.captionMedium.copyWith(
              fontSize: 12.5,
              color: Palette.inkFaint,
            ),
          ),
        ),
      ],
    );
  }
}

class _SingleRow extends StatelessWidget {
  const _SingleRow({required this.isEarned});

  final bool isEarned;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.trophies;

    return Text(
      isEarned ? t.unlocked : t.notEarned,
      style: AppText.captionMedium.copyWith(
        fontSize: 12.5,
        color: isEarned ? Palette.green : Palette.inkFaint,
      ),
    );
  }
}

/// The tier bar. It fills toward the *next* tier, not gold — so a passed tier
/// shows as a tick behind the fill and the current target sits at the far end.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    required this.trophy,
    required this.state,
    required this.color,
  });

  final Trophy trophy;
  final TrophyState state;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final fraction = (trophy.have / state.nextTarget).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        return SizedBox(
          height: 8,
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Palette.navy1,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              FractionallySizedBox(
                widthFactor: fraction,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color.withValues(alpha: 0.6), color],
                    ),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              // A tick per tier that falls short of the current target; the
              // target itself sits at the bar's end and needs no mark.
              ...trophy.tiers
                  .where((target) => target < state.nextTarget)
                  .map(
                    (target) => Positioned(
                      left: (target / state.nextTarget) * width - 1,
                      top: -2,
                      child: Container(
                        width: 2,
                        height: 12,
                        color: trophy.have >= target
                            ? Colors.white.withValues(alpha: 0.5)
                            : Palette.navy2,
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _ProgressLabels extends StatelessWidget {
  const _ProgressLabels({required this.trophy, required this.state});

  final Trophy trophy;
  final TrophyState state;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.trophies;
    final nextTier = state.nextTier;

    return Row(
      mainAxisAlignment: .spaceBetween,
      children: [
        Flexible(
          child: Text(
            t.progress(
              have: _money(trophy, trophy.have),
              target: _money(trophy, state.nextTarget),
              unit: t.units[trophy.key.name]!,
            ),
            style: AppText.captionMedium.copyWith(fontSize: 13),
            maxLines: 1,
            overflow: .ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        if (state.isDone || nextTier == null)
          Text(
            t.maxed,
            style: AppText.captionStrong.copyWith(color: Palette.green),
          )
        else
          Text(
            t.nextTier(tier: _tierLabel(context, nextTier)),
            style: AppText.caption.copyWith(fontSize: 13),
          ),
      ],
    );
  }
}

// ---- shared bits ------------------------------------------------------------

String _tierLabel(BuildContext context, TrophyTier tier) {
  final t = context.t.user.profile.trophies;

  return switch (tier) {
    .bronze => t.tierBronze,
    .silver => t.tierSilver,
    .gold => t.tierGold,
  };
}

String _rarityLabel(BuildContext context, TrophyRarity rarity) {
  final t = context.t.user.profile.trophies;

  return switch (rarity) {
    .common => t.rarityCommon,
    .rare => t.rarityRare,
    .epic => t.rarityEpic,
    .legendary => t.rarityLegendary,
  };
}

/// Prefixes a currency symbol for the money trophies. Driven by an explicit set
/// rather than sniffing the unit string, which stops working once translated.
String _money(Trophy trophy, int value) => currencyTrophies.contains(trophy.key)
    ? '\$${_thousands(value)}'
    : _thousands(value);

String _thousands(int value) => NumberFormat.decimalPattern('en').format(value);
