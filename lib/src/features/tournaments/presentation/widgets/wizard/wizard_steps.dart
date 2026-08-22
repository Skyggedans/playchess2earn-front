import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/sponsor/integration/providers.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_create_controller.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/wizard/wizard_atoms.dart';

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
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: GameVariant.values
                .map(
                  (variant) => AppFilterChip(
                    label: variant.label(context),
                    selected: draft.variant == variant,
                    onTap: () => controller.setVariant(variant),
                  ),
                )
                .toList(),
          ),
        ),
        WizardField(
          label: t.timeControl,
          child: _TimeControlEditor(
            baseMs: draft.timeBaseMs,
            incrementMs: draft.timeIncrementMs,
            onChanged: controller.setTimeControl,
          ),
        ),
      ],
    );
  }
}

class _TimeControlEditor extends StatelessWidget {
  const _TimeControlEditor({
    required this.baseMs,
    required this.incrementMs,
    required this.onChanged,
  });

  final int baseMs;
  final int incrementMs;
  final void Function({required int baseMs, required int incrementMs})
  onChanged;

  /// The presets the create-game form offers, so the two speak one vocabulary.
  static const List<(int, int)> _popular = [
    (1, 0),
    (3, 2),
    (5, 0),
    (10, 0),
    (15, 10),
    (30, 0),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.wizard.format;

    return Column(
      crossAxisAlignment: .start,
      children: [
        Row(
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
                onChanged: (seconds) =>
                    onChanged(baseMs: baseMs, incrementMs: seconds * 1000),
              ),
            ),
            const SizedBox(width: 14),
            Pill(
              child: Text(
                GameSpeedClass.fromTimeControl(
                  baseMs ~/ 60000,
                  incrementMs ~/ 1000,
                ).label(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _popular
              .map(
                (preset) => AppFilterChip(
                  label: '${preset.$1}+${preset.$2}',
                  selected:
                      baseMs == preset.$1 * 60000 &&
                      incrementMs == preset.$2 * 1000,
                  onTap: () => onChanged(
                    baseMs: preset.$1 * 60000,
                    incrementMs: preset.$2 * 1000,
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

/// Step 2 — how the prize pool is funded.
class WizardPrizesStep extends ConsumerWidget {
  const WizardPrizesStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.wizard.prizes;
    final draft = ref.watch(tournamentCreateControllerProvider);
    final controller = ref.read(tournamentCreateControllerProvider.notifier);

    return WizardStepFrame(
      title: t.title,
      subtitle: t.subtitle,
      children: [
        WizardField(
          label: '',
          child: Column(
            children: [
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
        if (draft.prizeModel == .funded)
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
                        child: WizardMoneyInput(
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
              ],
            ),
          ),
        if (draft.prizeModel == .paidEntry)
          WizardField(
            label: t.entryFee,
            child: Column(
              crossAxisAlignment: .start,
              children: [
                SizedBox(
                  width: 200,
                  child: WizardMoneyInput(
                    label: t.perPlayer,
                    value: draft.entryFee,
                    onChanged: controller.setEntryFee,
                  ),
                ),
                const SizedBox(height: 14),
                WizardTotalRow(
                  title: t.projected(count: draft.maxPlayers),
                  description: t.projectedSub(
                    count: draft.maxPlayers,
                    fee: formatMoney(draft.entryFee),
                    rake: _defaultRakePercent,
                  ),
                  amount: draft.projectedPool(_defaultRakeBps),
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

  /// The server owns the real rake; this only sizes the estimate the wizard
  /// shows, and the created tournament carries whatever the server decided.
  static const int _defaultRakeBps = 1200;
  static const int _defaultRakePercent = _defaultRakeBps ~/ 100;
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
            onChanged: (isOn) => isOn ? enable() : controller.clearSponsor(),
          ),
        ),
        if (hasSponsor) ...[
          if (brands.isEmpty || isCreditOnly.value)
            _CreditOnly(
              name: draft.sponsorName ?? '',
              hasBrands: brands.isNotEmpty,
              onChanged: controller.setSponsorCredit,
              onUseBrand: brands.isEmpty
                  ? null
                  : () {
                      isCreditOnly.value = false;
                      _select(controller, brands.first);
                    },
            )
          else
            _BrandPicker(
              brands: brands,
              selectedName: draft.sponsorName,
              onSelect: (brand) => _select(controller, brand),
              onCreditInstead: () {
                isCreditOnly.value = true;
                controller.setSponsorCredit('');
              },
            ),
          if (!isCreditOnly.value && brands.isNotEmpty) ...[
            WizardField(
              label: t.contribution,
              hint: t.contributionHint,
              child: SizedBox(
                width: 200,
                child: WizardMoneyInput(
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

class _BrandPicker extends StatelessWidget {
  const _BrandPicker({
    required this.brands,
    required this.selectedName,
    required this.onSelect,
    required this.onCreditInstead,
  });

  final List<BrandSummary> brands;
  final String? selectedName;
  final void Function(BrandSummary brand) onSelect;
  final VoidCallback onCreditInstead;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.wizard.sponsor;
    final selected = brands
        .where((brand) => brand.name == selectedName)
        .firstOrNull;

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
                  brand: brand,
                  isSelected: brand.name == selectedName,
                  // A brand that cannot spend is shown and refused rather than
                  // hidden: "waiting on review" is a more useful answer than a
                  // brand that silently is not in the list.
                  onTap: brand.canSpend ? () => onSelect(brand) : null,
                ),
            ],
          ),
        ),
        if (selected != null)
          WizardField(
            label: '',
            child: Text(
              t.brandLocked(brand: selected.name),
              style: AppText.captionFaint,
            ),
          ),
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

class _BrandChip extends StatelessWidget {
  const _BrandChip({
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
    final accent = _accentOf(brand.accent);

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
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(color: accent, shape: .circle),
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

/// A brand with no account here: a thank-you, never a payer.
class _CreditOnly extends StatelessWidget {
  const _CreditOnly({
    required this.name,
    required this.hasBrands,
    required this.onChanged,
    required this.onUseBrand,
  });

  final String name;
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

Color _accentOf(String? hex) {
  if (hex == null || !hex.startsWith('#') || hex.length != 7) {
    return Palette.yellow;
  }

  final value = int.tryParse(hex.substring(1), radix: 16);

  return value == null ? Palette.yellow : Color(0xFF000000 | value);
}

/// Step 4 — the schedule, the size, and who is allowed in.
class WizardRulesStep extends ConsumerWidget {
  const WizardRulesStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.wizard.rules;
    final draft = ref.watch(tournamentCreateControllerProvider);
    final controller = ref.read(tournamentCreateControllerProvider.notifier);

    return WizardStepFrame(
      title: t.title,
      subtitle: t.subtitle,
      children: [
        WizardField(
          label: t.starts,
          child: Row(
            children: [
              Expanded(
                child: WizardNumberInput(
                  value: draft.durationMins,
                  suffix: t.duration,
                  min: 10,
                  max: 480,
                  onChanged: controller.setDuration,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: WizardNumberInput(
                  value: draft.maxPlayers,
                  suffix: t.maxPlayers,
                  min: 2,
                  max: 1000,
                  onChanged: controller.setMaxPlayers,
                ),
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
              Row(
                children: [
                  Expanded(
                    child: WizardNumberInput(
                      value: draft.minGamesPlayed,
                      suffix: t.minGames,
                      min: 0,
                      max: 10000,
                      onChanged: controller.setMinGamesPlayed,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Row(
                      children: const [0, 50, 80]
                          .map(
                            (level) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: AppFilterChip(
                                label: level == 0 ? '—' : '$level+',
                                selected: draft.minReputation == level,
                                onTap: () => controller.setMinReputation(level),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _RatingRange(
                min: draft.ratingMin,
                max: draft.ratingMax,
                onChanged: controller.setRatingRange,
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
          label: t.recording,
          hint: t.recordingHint,
          child: Row(
            children: [
              Expanded(
                child: WizardOption(
                  title: t.recOff,
                  description: t.recOffSub,
                  isSelected: draft.recordingMode == .off,
                  onTap: () => controller.setRecordingMode(.off),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: WizardOption(
                  title: t.recOptional,
                  description: t.recOptionalSub,
                  isSelected: draft.recordingMode == .optional,
                  onTap: () => controller.setRecordingMode(.optional),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: WizardOption(
                  title: t.recFull,
                  description: '',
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
            ),
          ),
      ],
    );
  }
}

class _RatingRange extends StatelessWidget {
  const _RatingRange({
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final int? min;
  final int? max;
  final void Function({int? min, int? max}) onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.wizard.rules;
    final low = (min ?? 600).toDouble();
    final high = (max ?? 2800).toDouble();

    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          '${t.ratingAllowed} · ${low.round()}–${high.round()}',
          style: AppText.caption,
        ),
        RangeSlider(
          values: RangeValues(low, high),
          min: 600,
          max: 2800,
          divisions: 88,
          labels: RangeLabels('${low.round()}', '${high.round()}'),
          onChanged: (values) =>
              onChanged(min: values.start.round(), max: values.end.round()),
        ),
      ],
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

    return WizardStepFrame(
      title: t.title,
      subtitle: t.subtitle,
      children: [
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
              '${formatClock(draft.startsAt)} · '
              '${formatDuration(Duration(minutes: draft.durationMins))}',
        ),
        WizardReviewRow(
          label: t.field,
          value: [
            t.upTo(count: draft.maxPlayers),
            ?formatRatingWindow(context, draft.ratingMin, draft.ratingMax),
            if (draft.minReputation > 0) 'rep ${draft.minReputation}+',
            if (draft.minGamesPlayed > 0) '${draft.minGamesPlayed}+ games',
          ].join(' · '),
        ),
        WizardReviewRow(
          label: t.duringGames,
          value: draft.allowsVoice ? t.callsOn : t.callsOff,
        ),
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
            .paidEntry =>
              '${t.paidEntry} ${formatMoney(draft.projectedPool(1200))}',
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
