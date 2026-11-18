import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/features/create_game/integration/widgets.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_time_limit.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/shared/domain/time_control_presets.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/integration/providers.dart';
import 'package:playchess2earn/src/features/sponsor/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_create_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/invite_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/prize_podium.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/speed_glyph.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/wizard/wizard_atoms.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/wizard/wizard_brand_register.dart';
import 'package:url_launcher/link.dart';

export 'package:playchess2earn/src/features/tournaments/presentation/widgets/wizard/wizard_atoms.dart';

/// Step 1 — name, who can join, and what is actually being played.
class WizardFormatStep extends ConsumerWidget {
  const WizardFormatStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.wizard.format;
    final draft = ref.watch(tournamentCreateControllerProvider);
    final controller = ref.read(tournamentCreateControllerProvider.notifier);

    return WizardStepFrame(
      title: t.title,
      subtitle: t.subtitle,
      children: [
        WizardField(
          label: t.name,
          child: TextFormField(
            initialValue: draft.name,
            onChanged: controller.setName,
            decoration: InputDecoration(hintText: t.namePlaceholder),
          ),
        ),
        WizardField(
          label: t.whoCanJoin,
          child: Row(
            children: [
              Expanded(
                child: WizardOption(
                  title: t.public,
                  description: t.publicDesc,
                  icon: Icons.public_rounded,
                  isSelected: draft.visibility == .public,
                  onTap: () => controller.setVisibility(.public),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: WizardOption(
                  title: t.private,
                  description: t.privateDesc,
                  icon: Icons.lock_rounded,
                  isSelected: draft.visibility == .private,
                  onTap: () => controller.setVisibility(.private),
                ),
              ),
            ],
          ),
        ),
        WizardField(
          label: t.gameType,
          hint: t.gameTypeHint,
          child: GameVariantSelect(
            variant: draft.variant,
            onSelect: controller.setVariant,
          ),
        ),
        WizardField(
          label: t.timeControl,
          child: _TimeControlEditor(
            timeLimit: draft.timeLimit,
            baseMs: draft.timeBaseMs,
            incrementMs: draft.timeIncrementMs,
            onChanged: controller.setTimeControl,
            onLimitChanged: controller.setTimeLimit,
          ),
        ),
      ],
    );
  }
}

class _TimeControlEditor extends StatelessWidget {
  const _TimeControlEditor({
    required this.timeLimit,
    required this.baseMs,
    required this.incrementMs,
    required this.onChanged,
    required this.onLimitChanged,
  });

  final GameTimeLimit timeLimit;
  final int baseMs;
  final int incrementMs;
  final void Function({
    required int baseMs,
    required int incrementMs,
    GameTimeLimit? timeLimit,
  })
  onChanged;
  final ValueChanged<GameTimeLimit> onLimitChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.wizard.format;

    final isTimed = timeLimit == .limited;
    final speed = GameSpeedClass.fromTimeControl(
      baseMs ~/ 60000,
      incrementMs ~/ 1000,
    );

    return Column(
      crossAxisAlignment: .start,
      children: [
        // A Wrap, not a Row: the box, the two fields and the badge run to
        // about 460px, and a phone hands the step under 300 — the badge
        // drops to a second line there instead of running off the edge.
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: .center,
          children: [
            // The same ∞ box the create-game form draws, so an unlimited
            // tournament is proposed the same way an unlimited game is.
            SizedBox(
              height: 64,
              child: NoLimitBox(
                isSelected: !isTimed,
                onTap: () => onLimitChanged(.unlimited),
              ),
            ),
            Opacity(
              opacity: isTimed ? 1 : .5,
              child: Row(
                mainAxisSize: .min,
                children: [
                  SizedBox(
                    width: 110,
                    child: WizardNumberInput(
                      value: baseMs ~/ 60000,
                      suffix: t.minutes,
                      min: 1,
                      max: 180,
                      onChanged: (minutes) => onChanged(
                        baseMs: minutes * 60000,
                        incrementMs: incrementMs,
                        timeLimit: .limited,
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Text('+', style: AppText.bodyBold),
                  ),
                  SizedBox(
                    width: 110,
                    child: WizardNumberInput(
                      value: incrementMs ~/ 1000,
                      suffix: t.seconds,
                      min: 0,
                      max: 60,
                      onChanged: (seconds) => onChanged(
                        baseMs: baseMs,
                        incrementMs: seconds * 1000,
                        timeLimit: .limited,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SpeedBadge(speed: speed, isTimed: isTimed, tone: speedTone(speed)),
          ],
        ),
        const SizedBox(height: 14),
        // The presets the create-game form offers, grouped the way the design
        // frame groups them — bullet to classical, a heading per bucket — so
        // an organizer who knows their speed goes straight to its chips
        // instead of scanning one flat row for theirs.
        Column(
          crossAxisAlignment: .start,
          spacing: 12,
          children: [
            for (final speed in GameSpeedClass.values)
              _SpeedGroup(
                key: ValueKey(speed),
                speed: speed,
                isTimed: isTimed,
                baseMs: baseMs,
                incrementMs: incrementMs,
                onPick: (minutes, seconds) => onChanged(
                  baseMs: minutes * 60000,
                  incrementMs: seconds * 1000,
                  timeLimit: .limited,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// One speed bucket of the preset list: its glyph and name in the schedule's
/// tone — the same tone the lobby paints that bucket's rows in — over the
/// presets that land in it.
class _SpeedGroup extends StatelessWidget {
  const _SpeedGroup({
    super.key,
    required this._speed,
    required this._isTimed,
    required this._baseMs,
    required this._incrementMs,
    required this._onPick,
  });

  final GameSpeedClass _speed;
  final bool _isTimed;
  final int _baseMs;
  final int _incrementMs;
  final void Function(int minutes, int seconds) _onPick;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      spacing: 6,
      children: [
        Row(
          spacing: 5,
          children: [
            SpeedGlyph(speed: _speed, size: 14),
            Text(
              _speed.label(context),
              style: AppText.captionStrong.copyWith(color: speedTone(_speed)),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (minutes, seconds) in popularTimeControlsOf(_speed))
              AppFilterChip(
                label: '$minutes+$seconds',
                selected:
                    _isTimed &&
                    _baseMs == minutes * 60000 &&
                    _incrementMs == seconds * 1000,
                onTap: () => _onPick(minutes, seconds),
              ),
          ],
        ),
      ],
    );
  }
}

/// Only until `GET /tournaments/config` answers. It matches the server's
/// default, but it is a fallback for one frame, not a second source of truth —
/// which is what the hard-coded constant here used to be.
const _fallbackRakeBps = 1200;

/// Step 2 — how the prize pool is funded.
class WizardPrizesStep extends ConsumerWidget {
  const WizardPrizesStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.wizard.prizes;
    final draft = ref.watch(tournamentCreateControllerProvider);
    final controller = ref.read(tournamentCreateControllerProvider.notifier);
    final config = ref.watch(tournamentConfigProvider).value;

    // Two switches, one meaning. The server's says money tournaments are off
    // here; the geo flag says they are off for this visitor. Either way the
    // organizer must not be offered a prize fund that is about to be discarded
    // — which is exactly what the wizard did before it could ask.
    final isMoneyOff =
        (config != null && !config.isPaidEnabled) ||
        !ref.watch(isRealMoneyAllowedProvider);

    final rakeBps = config?.rakeBps ?? _fallbackRakeBps;

    return WizardStepFrame(
      title: t.title,
      subtitle: t.subtitle,
      children: [
        if (isMoneyOff)
          WizardField(
            label: '',
            child: WizardNote(title: t.disabled, description: ''),
          ),
        WizardField(
          label: '',
          child: Column(
            children: [
              if (!isMoneyOff) ...[
                WizardOption(
                  title: t.fund,
                  description: t.fundDesc,
                  icon: Icons.emoji_events_rounded,
                  isSelected: draft.prizeModel == .funded,
                  onTap: () => controller.setPrizeModel(.funded),
                ),
                const SizedBox(height: 10),
                WizardOption(
                  title: t.paid,
                  description: t.paidDesc,
                  icon: Icons.confirmation_number_rounded,
                  isSelected: draft.prizeModel == .paidEntry,
                  onTap: () => controller.setPrizeModel(.paidEntry),
                ),
                const SizedBox(height: 10),
              ],
              WizardOption(
                title: t.free,
                description: t.freeDesc,
                icon: Icons.bolt_rounded,
                isSelected: draft.prizeModel == .free,
                onTap: () => controller.setPrizeModel(.free),
              ),
            ],
          ),
        ),
        if (draft.prizeModel == .funded && !isMoneyOff)
          WizardField(
            label: t.fundLabel,
            hint: t.fundHint,
            child: Column(
              children: [
                Row(
                  children: List.generate(3, (index) {
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: index == 2 ? 0 : 10),
                        child: MoneyInput(
                          label: formatPlace(context, index + 1),
                          value: draft.prizeFund.length > index
                              ? draft.prizeFund[index]
                              : 0,
                          onChanged: (amount) =>
                              controller.setPrizeFundPlace(index, amount),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 14),
                WizardTotalRow(
                  title: t.totalDeposit,
                  description: t.totalDepositDesc,
                  amount: draft.deposit,
                ),
                if (config case final config?
                    when draft.deposit > config.maxPrizeFund) ...[
                  const SizedBox(height: 8),
                  Text(
                    t.fundOverCap(max: formatMoney(config.maxPrizeFund)),
                    style: AppText.caption.copyWith(color: Palette.red),
                  ),
                ],
              ],
            ),
          ),
        if (draft.prizeModel == .paidEntry && !isMoneyOff)
          WizardField(
            label: t.entryFee,
            child: Column(
              crossAxisAlignment: .start,
              children: [
                SizedBox(
                  width: 200,
                  child: MoneyInput(
                    label: t.perPlayer,
                    value: draft.entryFee,
                    onChanged: controller.setEntryFee,
                  ),
                ),
                const SizedBox(height: 6),
                // The server's own floor and ceiling for a fee, said before
                // the fee is typed rather than refused after.
                Text(
                  t.entryFeeRange(
                    min: formatMoney(config?.minEntryFee ?? 1),
                    max: formatMoney(config?.maxEntryFee ?? 500),
                  ),
                  style: AppText.captionFaint,
                ),
                const SizedBox(height: 14),
                WizardTotalRow(
                  title: t.projected(count: draft.maxPlayers),
                  description: t.projectedSub(
                    count: draft.maxPlayers,
                    fee: formatMoney(draft.entryFee),
                    rake: formatMoney(rakeBps / 100),
                  ),
                  amount: draft.projectedPool(rakeBps),
                ),
                const SizedBox(height: 10),
                _PoolBar(
                  // What survives the rake — the bar is the pool, not the take.
                  filled: draft.entryFee > 0 ? 1 - rakeBps / 10000 : 0,
                  caption: config == null
                      ? ''
                      : t.split(split: config.splitPercents.join(' / ')),
                ),
              ],
            ),
          ),
        if (draft.prizeModel == .free)
          WizardField(
            label: '',
            child: WizardNote(title: t.noMoney, description: t.noMoneyDesc),
          ),
      ],
    );
  }
}

/// The mockup's `pool-bar`: how much of the entries survives the rake, and how
/// what survives is divided.
class _PoolBar extends StatelessWidget {
  const _PoolBar({required this._filled, required this._caption});

  final double _filled;
  final String _caption;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(999)),
          child: LinearProgressIndicator(
            value: _filled.clamp(0, 1),
            minHeight: 9,
            backgroundColor: Palette.navy1,
            valueColor: const AlwaysStoppedAnimation(Palette.yellow),
          ),
        ),
        if (_caption.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(_caption, style: AppText.captionFaint),
        ],
      ],
    );
  }
}

/// Step 3 — an optional brand on top of any prize model.
///
/// The free-text field this replaced could name any brand and any sum, and the
/// money came off the organizer's own balance. A brand is now something the
/// organizer actually acts for: the kit is the brand's, and the contribution is
/// escrowed against the brand's billing member.
///
/// Free text does not disappear, though — an organizer thanking a brand with no
/// account here is a real thing to want, and it is the path every tournament
/// created before this took. It just cannot carry money.
class WizardSponsorStep extends HookConsumerWidget {
  const WizardSponsorStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.wizard.sponsor;
    final draft = ref.watch(tournamentCreateControllerProvider);
    final controller = ref.read(tournamentCreateControllerProvider.notifier);
    final brands = ref.watch(myBrandsProvider).value ?? const <BrandSummary>[];
    final hasSponsor = draft.sponsorName != null;
    final isCreditOnly = useState(false);

    // A brand the organizer just registered that cannot fund yet, and a seed
    // that re-creates the credit field when its name is set from outside.
    final unverified = useState<BrandSummary?>(null);
    final creditSeed = useState(0);

    /// Registers a brand from right here. A verified one (unlikely, but the
    /// server decides) is picked like any other; one still in review is kept
    /// aside, because it cannot fund and the organizer has to be told so.
    Future<void> registerBrand() async {
      final slug = await ref.read(wizardBrandRegisterProvider)(context);

      if (slug == null || !context.mounted) return;

      ref.invalidate(myBrandsProvider);

      final fresh = await ref.read(myBrandsProvider.future);
      final made = fresh.where((brand) => brand.slug == slug).firstOrNull;

      if (made == null || !context.mounted) return;

      if (made.canSpend) {
        unverified.value = null;
        isCreditOnly.value = false;
        _select(controller, made);

        return;
      }

      unverified.value = made;
    }

    /// Runs the unverified brand credit-only: its name and colour go on the
    /// event through the free-text path, and no money moves.
    void useCreditOnly(BrandSummary made) {
      isCreditOnly.value = true;
      creditSeed.value++;
      unverified.value = null;
      controller.setSponsorCredit(made.name);
      controller.setSponsorAccent(made.accent);
    }

    void enable() {
      final first = brands.where((brand) => brand.canSpend).firstOrNull;

      if (first == null) {
        isCreditOnly.value = true;
        controller.setSponsorCredit('');

        return;
      }

      isCreditOnly.value = false;
      _select(controller, first);
    }

    // The same id looked up in the list, for what the draft does not carry:
    // the brand's slug to write its kit through, and whether this organizer
    // may. Null while the list has not caught up with a seeded draft.
    final brand = brands
        .where((brand) => brand.id == draft.sponsorId)
        .firstOrNull;

    // On the draft's id, not on the picker's list: the launch flow seeds the
    // brand before the wizard opens, while the list may still be loading, and
    // the preview is of what will be created either way.
    final preview = draft.sponsorId == null
        ? null
        : _SponsorPreview(
            name: draft.sponsorName ?? '',
            logoUrl: draft.sponsorLogoUrl,
            accent: draft.sponsorAccent,
            amount: draft.sponsorAmount,
            slug: brand?.slug,
            isKitEditable: brand?.myRole.canEditBrand ?? false,
            onLogoUploaded: (url) => ref
                .read(tournamentCreateControllerProvider.notifier)
                .setSponsorLogoUrl(url),
          );

    final accent = _AccentField(draft: draft, brand: brand);

    return WizardStepFrame(
      title: t.title,
      subtitle: t.subtitle,
      children: [
        WizardField(
          label: '',
          child: WizardToggleRow(
            title: t.toggle,
            description: t.toggleDesc,
            value: hasSponsor,
            onChanged: (isOn) {
              unverified.value = null;

              if (isOn) {
                enable();
              } else {
                controller.clearSponsor();
              }
            },
          ),
        ),
        if (hasSponsor) ...[
          if (brands.isEmpty || isCreditOnly.value) ...[
            _CreditOnly(
              name: draft.sponsorName ?? '',
              hasBrands: brands.isNotEmpty,
              // The name, not the whole credit: this fires per keystroke, and
              // an accent picked below must survive the next letter.
              seed: creditSeed.value,
              onChanged: controller.setSponsorCreditName,
              onUseBrand: brands.isEmpty
                  ? null
                  : () {
                      unverified.value = null;
                      isCreditOnly.value = false;
                      _select(controller, brands.first);
                    },
            ),
            // A brand seeded before its list arrived has no chips to sit
            // under; its preview stands on its own.
            ?preview,
            accent,
          ] else
            _BrandPicker(
              brands: brands,
              selectedId: draft.sponsorId,
              preview: preview,
              accent: accent,
              onSelect: (brand) {
                unverified.value = null;
                _select(controller, brand);
              },
              onCreditInstead: () {
                unverified.value = null;
                isCreditOnly.value = true;
                controller.setSponsorCredit('');
              },
            ),
          if (unverified.value case final made?)
            _UnverifiedBrand(
              brand: made,
              onUseCreditOnly: () => useCreditOnly(made),
            ),
          WizardField(
            label: '',
            child: Align(
              alignment: .centerLeft,
              child: GhostButton(
                onPressed: registerBrand,
                child: Text(t.registerBrand),
              ),
            ),
          ),
          if (!isCreditOnly.value && brands.isNotEmpty) ...[
            WizardField(
              label: t.contribution,
              hint: t.contributionHint,
              child: SizedBox(
                width: 200,
                child: MoneyInput(
                  label: '',
                  value: draft.sponsorAmount,
                  onChanged: controller.setSponsorAmount,
                ),
              ),
            ),
            WizardField(
              label: '',
              child: WizardNote(
                title: '',
                description: t.note(brand: draft.sponsorName ?? ''),
              ),
            ),
            // The brand's public page exists already; a new tab, so the
            // draft half-way through the wizard is still here to come back
            // to.
            if (brand case final picked?)
              WizardField(
                label: '',
                child: _SponsorPageLink(slug: picked.slug),
              ),
          ],
        ],
      ],
    );
  }

  /// Locks the kit to the brand's own. A create request may not paint somebody
  /// else's logo onto an event, and the server ignores these fields anyway once
  /// a brand id is present — this only keeps the wizard's preview honest.
  static void _select(
    TournamentCreateController controller,
    BrandSummary brand,
  ) => controller.selectSponsorBrand(
    sponsorId: brand.id,
    name: brand.name,
    logoUrl: brand.logoUrl,
    accent: brand.accent,
  );
}

/// "Preview the sponsor page →", opening the brand's public page.
class _SponsorPageLink extends StatelessWidget {
  const _SponsorPageLink({required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: .centerLeft,
      child: Link(
        uri: Uri.parse(SponsorRoute(slug).location),
        target: LinkTarget.blank,
        builder: (context, followLink) => InkWell(
          onTap: followLink,
          child: Text(
            context.t.tournaments.wizard.sponsor.previewPage,
            style: AppText.captionStrong.copyWith(color: Palette.yellow),
          ),
        ),
      ),
    );
  }
}

class _BrandPicker extends StatelessWidget {
  const _BrandPicker({
    required this.brands,
    required this.selectedId,
    required this.preview,
    required this.accent,
    required this.onSelect,
    required this.onCreditInstead,
  });

  final List<BrandSummary> brands;

  /// The draft's brand id. By id and not by name: an organizer who acts for a
  /// group and its regional entity may well see two brands with one name, and
  /// the picker lit both.
  final int? selectedId;

  /// The picked brand as the event will wear it, drawn right under the chips
  /// as the design frame stacks it — before the kit caption and the
  /// credit-instead action, not after them.
  final Widget? preview;

  /// The accent swatches, right under the preview as the design frame stacks
  /// them. They carry the kit caption too, so it is said once, under the one
  /// thing here the organizer can change.
  final Widget accent;

  final void Function(BrandSummary brand) onSelect;
  final VoidCallback onCreditInstead;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.wizard.sponsor;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        WizardField(
          label: t.pickBrand,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final brand in brands)
                _BrandChip(
                  key: ValueKey(brand.id),
                  brand: brand,
                  isSelected: brand.id == selectedId,
                  // A brand that cannot spend is shown and refused rather than
                  // hidden: "waiting on review" is a more useful answer than a
                  // brand that silently is not in the list.
                  onTap: brand.canSpend ? () => onSelect(brand) : null,
                ),
            ],
          ),
        ),
        ?preview,
        accent,
        WizardField(
          label: '',
          child: Align(
            alignment: .centerLeft,
            child: GhostButton(
              onPressed: onCreditInstead,
              child: Text(t.creditOnly),
            ),
          ),
        ),
      ],
    );
  }
}

/// One brand to pick: its logo box and its name.
///
/// The logo rather than a coloured dot, as the design frame draws it — the
/// organizer is choosing whose mark goes on the event, and a dot in the accent
/// says nothing a logo does not say better.
class _BrandChip extends StatelessWidget {
  const _BrandChip({
    super.key,
    required this.brand,
    required this.isSelected,
    required this.onTap,
  });

  final BrandSummary brand;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.wizard.sponsor;
    final accent = sponsorAccent(brand.accent);

    return Tooltip(
      message: brand.canSpend ? '' : t.brandCannotSpend(brand: brand.name),
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? accent.withValues(alpha: 0.14) : Palette.navy2,
            borderRadius: AppRadii.brSm,
            border: Border.all(
              color: isSelected ? accent : Palette.line,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: .min,
            children: [
              BrandLogo(
                name: brand.name,
                logoUrl: brand.logoUrl,
                accent: brand.accent,
                size: 28,
              ),
              const SizedBox(width: 9),
              Text(
                brand.name,
                style: AppText.bodyBold.copyWith(
                  color: brand.canSpend ? Palette.ink : Palette.inkFaint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The brand as the event will wear it: the logo box, the wordmark in the
/// brand's accent, and — once the contribution is more than nothing — what it
/// adds to the pool, as the design's "+◎500 to pool" chip.
///
/// Drawn from the draft rather than from the picked [BrandSummary], so it is
/// the same preview whether the brand came from the picker or was seeded by
/// the launch flow, and so an accent chosen in the wizard repaints it at once.
class _SponsorPreview extends HookWidget {
  const _SponsorPreview({
    required this.name,
    required this.logoUrl,
    required this.accent,
    required this.amount,
    required this.slug,
    required this.isKitEditable,
    required this.onLogoUploaded,
  });

  final String name;
  final String? logoUrl;

  /// The kit's `#rrggbb`, or null for the house gold.
  final String? accent;
  final double amount;

  /// The brand's slug to write its kit through; null until the list has it.
  final String? slug;

  /// Whether this organizer's role may change the kit — the logo box offers
  /// an upload only then.
  final bool isKitEditable;

  /// The kit's new logo url, for the draft to carry on the event.
  final ValueChanged<String?> onLogoUploaded;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.wizard.sponsor;
    final tone = sponsorAccent(accent);
    final logoError = useState<String?>(null);

    // The step sits on the dialog's navy, and a brand may well pick a navy of
    // its own: the wash keeps the brand, the wordmark and the chip's text
    // take the ink that reads there — as the lobby tag and the band do.
    final ink = accentInkOn(tone, Palette.navy1);

    return WizardField(
      label: '',
      child: Row(
        children: [
          BrandLogoBox(
            name: name,
            logoUrl: logoUrl,
            accent: accent,
            slug: slug,
            isEditable: isKitEditable,
            onUploaded: onLogoUploaded,
            onError: (message) => logoError.value = message,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(
                  name.toUpperCase(),
                  style: AppText.brand.copyWith(
                    fontSize: 14,
                    letterSpacing: 1.6,
                    color: ink,
                  ),
                  overflow: .ellipsis,
                ),
                if (logoError.value case final message?) ...[
                  const SizedBox(height: 4),
                  Text(
                    message,
                    style: AppText.caption.copyWith(color: Palette.red),
                  ),
                ],
                if (amount > 0) ...[
                  const SizedBox(height: 6),
                  Pill(
                    background: tone.withValues(alpha: 0.14),
                    foreground: ink,
                    child: Row(
                      mainAxisSize: .min,
                      children: [
                        const Text('+'),
                        const SizedBox(width: 1),
                        // The mark is the coin, never a glyph in the template.
                        Coin(size: 11, color: ink),
                        const SizedBox(width: 2),
                        Text(t.addsToPool(amount: formatMoney(amount))),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The design's four accent swatches, and where a pick lands.
///
/// A registered brand's accent is its kit's — the server snapshots the kit
/// onto the event and ignores whatever the draft says — so a pick here writes
/// the kit, once, for every event the brand will fund, and only for a role
/// that may edit it. The draft follows at once so the rail and the preview
/// repaint without waiting for the brand list to come back.
///
/// A credited name has no kit. Its accent is the draft's alone, and the server
/// honours it because there is no brand to overrule it.
///
/// A brand the list does not know yet (seeded by the launch flow before the
/// list arrived) has nothing to write against: the row is inert until the
/// list catches up, and enables itself when it does.
class _AccentField extends HookConsumerWidget {
  const _AccentField({required this.draft, required this.brand});

  final TournamentDraft draft;

  /// The draft's brand as the organizer's list knows it, or null.
  final BrandSummary? brand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.wizard.sponsor;
    final isBusy = useState(false);
    final error = useState<String?>(null);
    final picked = brand;
    final isCredit = draft.sponsorId == null;
    final isEditable = picked != null && picked.myRole.canEditBrand;

    Future<void> pick(String hex) async {
      if (isCredit) {
        ref
            .read(tournamentCreateControllerProvider.notifier)
            .setSponsorAccent(hex);

        return;
      }

      if (picked == null || isBusy.value) return;

      isBusy.value = true;
      error.value = null;

      try {
        await ref.read(updateBrandUseCaseProvider)(
          picked.slug,
          BrandEdit(accent: hex),
        );

        if (!context.mounted) return;

        // The list is `keepAlive`; left alone it would offer the old accent
        // on the next event. The notifier is read here, not captured above:
        // it is autoDispose, and the wizard may have closed meanwhile.
        ref.invalidate(myBrandsProvider);
        ref
            .read(tournamentCreateControllerProvider.notifier)
            .setSponsorAccent(hex);
      } catch (_) {
        if (context.mounted) error.value = t.accentFailed;
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    final caption = switch ((isCredit, isEditable)) {
      (true, _) => null,
      (false, true) => t.accentSaves(brand: picked!.name),
      (false, false) => t.brandLocked(brand: draft.sponsorName ?? ''),
    };

    final message = error.value;

    return WizardField(
      label: t.accent,
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          AccentSwatchRow(
            selected: draft.sponsorAccent,
            isEnabled: isCredit || (isEditable && !isBusy.value),
            onPick: pick,
          ),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(message, style: AppText.caption.copyWith(color: Palette.red)),
          ] else if (caption != null) ...[
            const SizedBox(height: 8),
            Text(caption, style: AppText.captionFaint),
          ],
        ],
      ),
    );
  }
}

/// A brand with no account here: a thank-you, never a payer.
class _CreditOnly extends StatelessWidget {
  const _CreditOnly({
    required this.name,
    required this.seed,
    required this.hasBrands,
    required this.onChanged,
    required this.onUseBrand,
  });

  final String name;

  /// Changes when the name is set from outside the field, so the field is
  /// built again with it: a text field takes its initial value only once.
  final int seed;
  final bool hasBrands;
  final ValueChanged<String> onChanged;
  final VoidCallback? onUseBrand;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.wizard.sponsor;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (!hasBrands)
          WizardField(
            label: '',
            child: WizardNote(title: t.noBrands, description: t.noBrandsHint),
          ),
        WizardField(
          label: t.creditOnlyBrand,
          child: TextFormField(
            key: ValueKey(seed),
            initialValue: name,
            onChanged: onChanged,
            decoration: InputDecoration(hintText: t.brandPlaceholder),
          ),
        ),
        WizardField(
          label: '',
          child: Text(t.creditOnlyNote, style: AppText.captionFaint),
        ),
        if (onUseBrand != null)
          WizardField(
            label: '',
            child: Align(
              alignment: .centerLeft,
              child: GhostButton(
                onPressed: onUseBrand,
                child: Text(t.pickBrand),
              ),
            ),
          ),
      ],
    );
  }
}

/// A brand just registered that cannot fund yet: who it is, where it stands
/// and the one way forward — run it credit-only.
class _UnverifiedBrand extends StatelessWidget {
  const _UnverifiedBrand({required this.brand, required this.onUseCreditOnly});

  final BrandSummary brand;
  final VoidCallback onUseCreditOnly;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.wizard.sponsor;

    return WizardField(
      label: '',
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Palette.navy2,
          borderRadius: AppRadii.brMd,
          border: Border.all(color: Palette.line),
        ),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Row(
              children: [
                BrandLogo(
                  name: brand.name,
                  logoUrl: brand.logoUrl,
                  accent: brand.accent,
                  size: 28,
                ),
                const SizedBox(width: 9),
                Flexible(
                  child: Text(
                    brand.name,
                    style: AppText.bodyBold,
                    overflow: .ellipsis,
                  ),
                ),
                const SizedBox(width: 9),
                Pill(
                  child: Text(
                    brand.status == .draft ? t.statusDraft : t.statusPending,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(t.unverified(brand: brand.name), style: AppText.captionFaint),
            const SizedBox(height: 10),
            GhostButton(
              onPressed: onUseCreditOnly,
              child: Text(t.useCreditOnly),
            ),
          ],
        ),
      ),
    );
  }
}

/// Step 4 — the schedule, the size, and who is allowed in.
class WizardRulesStep extends ConsumerWidget {
  const WizardRulesStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.wizard.rules;
    final draft = ref.watch(tournamentCreateControllerProvider);
    final controller = ref.read(tournamentCreateControllerProvider.notifier);

    // The bounds are the server's, not the form's: the same numbers `create`
    // refuses outside of, so the organizer cannot type a duration or a gate
    // the server will send straight back.
    final config =
        ref.watch(tournamentConfigProvider).value ?? TournamentConfig.fallback;

    return WizardStepFrame(
      title: t.title,
      subtitle: t.subtitle,
      children: [
        WizardField(
          label: t.starts,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              _StartsChips(
                startsAt: draft.startsAt,
                onChanged: controller.setStartsAt,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: WizardNumberInput(
                      value: draft.durationMins,
                      suffix: t.duration,
                      min: config.minDurationMins,
                      max: config.maxDurationMins,
                      onChanged: controller.setDuration,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: WizardNumberInput(
                      value: draft.maxPlayers,
                      suffix: t.maxPlayers,
                      min: config.minPlayers,
                      max: config.maxPlayers,
                      onChanged: controller.setMaxPlayers,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _LateJoin(
                minutes: draft.lateJoinMins,
                durationMins: draft.durationMins,
                onChanged: controller.setLateJoinMins,
              ),
            ],
          ),
        ),
        WizardField(
          label: t.requirements,
          hint: t.requirementsHint,
          child: Column(
            crossAxisAlignment: .start,
            children: [
              // Two halves while both have room for what they hold, stacked
              // below that: the bands need about 240px to stay readable, and
              // the pair squeezed into a narrow dialog used to push them off
              // the step instead of giving each its own line (EG-406).
              AdaptiveColumns(
                minItemWidth: 240,
                spacing: 12,
                runSpacing: 12,
                isStretched: true,
                children: [
                  WizardNumberInput(
                    value: draft.minGamesPlayed,
                    suffix: t.minGames,
                    min: 0,
                    max: 10000,
                    onChanged: controller.setMinGamesPlayed,
                  ),
                  _ReputationBands(
                    levels: config.reputationLevels,
                    selected: draft.minReputation,
                    onChanged: controller.setMinReputation,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _RatingRange(
                min: draft.ratingMin,
                max: draft.ratingMax,
                floor: config.ratingMin,
                ceiling: config.ratingMax,
                onChanged: controller.setRatingRange,
              ),
              const SizedBox(height: 10),
              WizardToggleRow(
                title: t.clubOnly,
                description: t.clubOnlyDesc,
                value: draft.isClubOnly,
                onChanged: (isOn) => controller.setClubOnly(isClubOnly: isOn),
              ),
            ],
          ),
        ),
        WizardField(
          label: t.duringGames,
          child: WizardToggleRow(
            title: t.voice,
            description: t.voiceDesc,
            value: draft.allowsVoice,
            onChanged: (isOn) => controller.setVoice(allowsVoice: isOn),
          ),
        ),
        WizardField(
          label: t.audience,
          child: WizardToggleRow(
            key: E2eKeys.wizardYouthSwitch,
            title: t.youth,
            description: t.youthDesc,
            value: draft.isYouth,
            onChanged: (isOn) => controller.setYouth(isYouth: isOn),
          ),
        ),
        WizardField(
          label: t.recording,
          hint: t.recordingHint,
          child: Row(
            children: [
              Expanded(
                child: WizardOption(
                  icon: Icons.videocam_off_rounded,
                  title: t.recOff,
                  description: t.recOffSub,
                  isSelected: draft.recordingMode == .off,
                  onTap: () => controller.setRecordingMode(.off),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: WizardOption(
                  icon: Icons.mic_none_rounded,
                  title: t.recOptional,
                  description: t.recOptionalSub,
                  isSelected: draft.recordingMode == .optional,
                  onTap: () => controller.setRecordingMode(.optional),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: WizardOption(
                  icon: Icons.videocam_rounded,
                  title: t.recFull,
                  // The mockup names what "Full" actually turns on; the code
                  // left the line blank, so the strictest option was the one
                  // that explained itself least.
                  description: t.recFullSub,
                  isSelected: draft.recordingMode == .full,
                  onTap: () => controller.setRecordingMode(.full),
                ),
              ),
            ],
          ),
        ),
        if (draft.recordingMode != .off)
          WizardField(
            label: '',
            child: WizardNote(
              title: '',
              description:
                  '${draft.recordingMode == .full ? t.recNoteFull : t.recNoteOptional} '
                  '${t.recNoteTail}',
              linkLabel: t.recHowItWorks,
              // The wizard is a dialog over the page and the explanation is a
              // page of its own, so the dialog closes on the way there.
              onLink: () {
                const FairPlayRoute().go(context);
                Navigator.of(context).maybePop();
              },
            ),
          ),
      ],
    );
  }
}

/// The fair-play bands, drawn as the mockup draws them: chips that share the
/// row in equal parts (`flex: 1`), not three chips of their own width with a
/// gap left over at the end.
class _ReputationBands extends StatelessWidget {
  const _ReputationBands({
    required this._levels,
    required this._selected,
    required this._onChanged,
  });

  final List<int> _levels;
  final int _selected;
  final ValueChanged<int> _onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.wizard.rules;

    return Row(
      children: [
        for (final (index, level) in _levels.indexed) ...[
          if (index > 0) const SizedBox(width: 8),
          Expanded(
            child: AppFilterChip(
              icon: const Icon(
                Icons.shield_outlined,
                size: 15,
                color: Palette.yellow,
              ),
              // The mockup's scale is 0-10 and the server's is 0-100, so the
              // numbers differ from the drawing while the three bands do not.
              label: level == 0 ? t.repAny : '$level+',
              selected: _selected == level,
              onTap: () => _onChanged(level),
            ),
          ),
        ],
      ],
    );
  }
}

/// When the tournament starts: the mockup's three chips, and the moment they
/// resolve to.
///
/// Until now the wizard had no start control at all — `setStartsAt` existed and
/// nothing called it, so every tournament was created exactly an hour out,
/// whatever the organizer intended. The chips write an absolute instant, which
/// is what the server takes.
class _StartsChips extends StatelessWidget {
  const _StartsChips({required this._startsAt, required this._onChanged});

  final DateTime _startsAt;
  final ValueChanged<DateTime> _onChanged;

  /// Tonight at eight, or tomorrow at eight once tonight has gone.
  static DateTime _tonight(DateTime now) {
    final today = DateTime(now.year, now.month, now.day, 20);

    return today.isAfter(now) ? today : today.add(const Duration(days: 1));
  }

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: _startsAt.isAfter(now) ? _startsAt : now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );

    if (date == null || !context.mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_startsAt),
    );

    if (time == null) return;

    _onChanged(
      DateTime(date.year, date.month, date.day, time.hour, time.minute),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.wizard.rules;
    final now = DateTime.now();
    final inAnHour = now.add(const Duration(hours: 1));
    final tonight = _tonight(now);

    // Chips are compared to the minute: the presets move with the clock, so an
    // exact match would stop matching a second after it was chosen.
    bool isSame(DateTime other) =>
        _startsAt.difference(other).inMinutes.abs() < 1;

    return Column(
      crossAxisAlignment: .start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AppFilterChip(
              label: t.startIn1h,
              selected: isSame(inAnHour),
              onTap: () =>
                  _onChanged(DateTime.now().add(const Duration(hours: 1))),
            ),
            AppFilterChip(
              label: t.startTonight,
              selected: isSame(tonight),
              onTap: () => _onChanged(_tonight(DateTime.now())),
            ),
            AppFilterChip(
              label: t.startCustom,
              selected: !isSame(inAnHour) && !isSame(tonight),
              onTap: () => _pick(context),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          formatStartsAt(_startsAt),
          style: AppText.captionStrong.copyWith(color: Palette.yellow),
        ),
      ],
    );
  }
}

/// How long after the start someone may still enter.
///
/// `setLateJoinMins` was the third dead setter: the field reached the mapper and
/// the server, and nothing ever set it. Null means the whole event, which is
/// what the server reads a missing value as.
class _LateJoin extends StatelessWidget {
  const _LateJoin({
    required this._minutes,
    required this._durationMins,
    required this._onChanged,
  });

  final int? _minutes;
  final int _durationMins;
  final ValueChanged<int?> _onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.wizard.rules;
    final minutes = _minutes;

    return Row(
      children: [
        Expanded(
          child: minutes == null
              ? Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${t.lateJoin} — ${t.lateJoinWhole}',
                    style: AppText.caption,
                  ),
                )
              : WizardNumberInput(
                  value: minutes,
                  suffix: t.lateJoin,
                  min: 1,
                  max: _durationMins,
                  onChanged: _onChanged,
                ),
        ),
        const SizedBox(width: 12),
        AppFilterChip(
          label: t.lateJoinWhole,
          selected: minutes == null,
          onTap: () => _onChanged(minutes == null ? _durationMins ~/ 2 : null),
        ),
      ],
    );
  }
}

class _RatingRange extends ConsumerWidget {
  const _RatingRange({
    required this.min,
    required this.max,
    required this.floor,
    required this.ceiling,
    required this.onChanged,
  });

  final int? min;
  final int? max;

  /// The window the config publishes — the ends of the track.
  final int floor;
  final int ceiling;
  final void Function({int? min, int? max}) onChanged;

  /// The gradations under the track: every 600 from the floor, and the
  /// ceiling — the mockup's 600 · 1200 · 1800 · 2400 · 2800 for the default
  /// window, and the same rhythm for any other.
  List<int> get ticks => [
    ...Iterable<int>.generate(
      math.max(0, (ceiling - floor - 1) ~/ 600 + 1),
      (index) => floor + index * 600,
    ),
    ceiling,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.wizard.rules;
    final low = (min ?? floor).toDouble().clamp(floor, ceiling).toDouble();
    final high = (max ?? ceiling).toDouble().clamp(floor, ceiling).toDouble();

    // Where the organizer's own rating falls in the window they are drawing.
    // Setting a floor above yourself is a real mistake to make, and the mockup
    // marks the spot so it is visible while you drag.
    final mine = ref.watch(currentUserProvider).value?.rating;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(
          '${t.ratingAllowed} · ${low.round()}–${high.round()}',
          style: AppText.caption,
        ),
        RangeSlider(
          values: RangeValues(low, high),
          min: floor.toDouble(),
          max: ceiling.toDouble(),
          // A stop every 25 points, whatever the window.
          divisions: math.max(1, (ceiling - floor) ~/ 25),
          labels: RangeLabels('${low.round()}', '${high.round()}'),
          onChanged: (values) =>
              onChanged(min: values.start.round(), max: values.end.round()),
        ),
        _RatingScale(
          mine: mine,
          youLabel: t.ratingYou,
          floor: floor,
          ceiling: ceiling,
          ticks: ticks,
        ),
      ],
    );
  }
}

/// The tick labels under the slider, and the organizer's own place on it.
class _RatingScale extends StatelessWidget {
  const _RatingScale({
    required this._mine,
    required this._youLabel,
    required this._floor,
    required this._ceiling,
    required this._ticks,
  });

  final int? _mine;
  final String _youLabel;
  final int _floor;
  final int _ceiling;
  final List<int> _ticks;

  @override
  Widget build(BuildContext context) {
    final mine = _mine;

    return LayoutBuilder(
      builder: (context, constraints) {
        // The slider insets its track by half a thumb at each end; 12 is that
        // half for the Material default, so the marker lands on the value.
        const inset = 12.0;
        final span = (constraints.maxWidth - inset * 2).clamp(1.0, 4000.0);

        double xFor(int rating) =>
            inset +
            span * ((rating - _floor) / (_ceiling - _floor)).clamp(0.0, 1.0);

        return SizedBox(
          height: mine == null ? 16 : 32,
          child: Stack(
            children: [
              for (final tick in _ticks)
                Positioned(
                  left: xFor(tick) - 18,
                  width: 36,
                  top: 0,
                  child: Text(
                    '$tick',
                    textAlign: .center,
                    style: AppText.captionFaint.copyWith(fontSize: 10),
                  ),
                ),
              if (mine != null)
                Positioned(
                  left: xFor(mine) - 24,
                  width: 48,
                  top: 16,
                  child: Text(
                    '▲ $_youLabel',
                    textAlign: .center,
                    style: AppText.captionStrong.copyWith(
                      fontSize: 10,
                      color: Palette.yellow,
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

/// Step 5 — everything decided, in one place, before money moves.
class WizardReviewStep extends ConsumerWidget {
  const WizardReviewStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.wizard.review;
    final draft = ref.watch(tournamentCreateControllerProvider);

    final speed = GameSpeedClass.fromTimeControl(
      draft.timeBaseMs ~/ 60000,
      draft.timeIncrementMs ~/ 1000,
    );

    final rakeBps =
        ref.watch(tournamentConfigProvider).value?.rakeBps ?? _fallbackRakeBps;

    return WizardStepFrame(
      title: t.title,
      subtitle: t.subtitle,
      children: [
        // The money, as a shape rather than a row — this is the last screen
        // before it moves.
        if (draft.prizeFund.any((amount) => amount > 0)) ...[
          PrizePodium(prizes: draft.prizeFund),
          const SizedBox(height: 20),
        ],
        WizardReviewRow(
          label: t.tournament,
          value:
              '${draft.visibility == .private ? '🔒 ' : ''}'
              '${draft.name.trim()}',
        ),
        WizardReviewRow(
          label: t.format,
          value:
              '${formatTimeControl(draft.timeBaseMs, draft.timeIncrementMs)}'
              ' · ${speed.label(context)} · ${draft.variant.label(context)}',
        ),
        WizardReviewRow(
          label: t.schedule,
          value:
              '${formatStartsAt(draft.startsAt)} · '
              '${formatDuration(Duration(minutes: draft.durationMins))}',
        ),
        WizardReviewRow(
          label: t.field,
          value: [
            t.upTo(count: draft.maxPlayers),
            ?formatRatingWindow(context, draft.ratingMin, draft.ratingMax),
            if (draft.minReputation > 0) 'rep ${draft.minReputation}+',
            if (draft.minGamesPlayed > 0) '${draft.minGamesPlayed}+ games',
            if (draft.isClubOnly) t.clubOnly,
          ].join(' · '),
        ),
        WizardReviewRow(
          label: t.duringGames,
          value: [
            draft.allowsVoice ? t.callsOn : t.callsOff,
            switch (draft.recordingMode) {
              .full => t.recFull,
              .optional => t.recOptional,
              .off || .unknown => t.recOff,
            },
          ].join(' · '),
        ),
        WizardReviewRow(label: t.youth, value: draft.isYouth ? t.yes : t.no),
        WizardReviewRow(
          label: t.sponsor,
          // A credited brand adds nothing to the pool, and the review must not
          // say it does — that line is the last thing an organizer reads
          // before the money moves.
          value: switch (draft) {
            _ when draft.sponsorName == null || draft.sponsorName!.isEmpty =>
              t.noSponsor,
            _ when draft.sponsorId == null => t.sponsorCredit(
              brand: draft.sponsorName!,
            ),
            _ => t.sponsorAdds(
              brand: draft.sponsorName!,
              amount: formatMoney(draft.sponsorAmount),
            ),
          },
        ),
        WizardReviewRow(
          label: t.prizeModel,
          value: switch (draft.prizeModel) {
            .funded => '${t.guaranteed} · ${formatMoney(draft.deposit)}',
            .paidEntry => t.paidEntry(
              fee: formatMoney(draft.entryFee),
              pool: formatMoney(draft.projectedPool(rakeBps)),
            ),
            .free || .unknown => t.freeRated,
          },
          isEmphasised: true,
        ),
      ],
    );
  }
}

/// The confirmation, and the way through to the event itself.
class WizardCreatedStep extends StatelessWidget {
  const WizardCreatedStep({
    super.key,
    required this._tournament,
    required this._onOpen,
  });

  final Tournament _tournament;
  final VoidCallback _onOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.wizard.created;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          const GlyphBadge(
            icon: Icons.emoji_events_rounded,
            boxSize: 62,
            iconSize: 30,
          ),
          const SizedBox(height: 18),
          Text(t.title, style: AppText.h2),
          const SizedBox(height: 10),
          Text(
            _tournament.visibility.isPrivate
                ? t.privateBody(name: _tournament.name)
                : t.publicBody(name: _tournament.name),
            style: AppText.bodyDim,
            textAlign: .center,
          ),
          if (_tournament.visibility.isPrivate) ...[
            const SizedBox(height: 20),
            // The link is the whole protection of a private event, and this is
            // the one moment the organizer is guaranteed to be looking. The
            // block already exists — it just lived only on the tournament page.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: InviteBlock(slug: _tournament.slug),
            ),
          ],
          const SizedBox(height: 22),
          GoldButton(onPressed: _onOpen, child: Text(t.open)),
        ],
      ),
    );
  }
}

/// Digits only — the money and count inputs never take letters.
final List<TextInputFormatter> wizardDigitsOnly = [
  FilteringTextInputFormatter.digitsOnly,
];
