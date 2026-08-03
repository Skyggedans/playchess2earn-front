import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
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
class WizardSponsorStep extends ConsumerWidget {
  const WizardSponsorStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.wizard.sponsor;
    final draft = ref.watch(tournamentCreateControllerProvider);
    final controller = ref.read(tournamentCreateControllerProvider.notifier);
    final hasSponsor = draft.sponsorName != null;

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
            onChanged: (isOn) => isOn
                ? controller.setSponsor(name: '', accent: _accents.first)
                : controller.clearSponsor(),
          ),
        ),
        if (hasSponsor) ...[
          WizardField(
            label: t.brand,
            child: TextFormField(
              initialValue: draft.sponsorName,
              onChanged: (name) => controller.setSponsor(name: name),
              decoration: InputDecoration(hintText: t.brandPlaceholder),
            ),
          ),
          WizardField(
            label: t.accent,
            child: Row(
              children: _accents
                  .map(
                    (hex) => Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: GestureDetector(
                        onTap: () => controller.setSponsor(accent: hex),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: _color(hex),
                            borderRadius: AppRadii.brSm,
                            border: Border.all(
                              color: draft.sponsorAccent == hex
                                  ? Palette.ink
                                  : Palette.line,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          WizardField(
            label: t.contribution,
            hint: t.contributionHint,
            child: SizedBox(
              width: 200,
              child: WizardMoneyInput(
                label: '',
                value: draft.sponsorAmount,
                onChanged: (amount) => controller.setSponsor(amount: amount),
              ),
            ),
          ),
          WizardField(
            label: '',
            child: WizardNote(title: '', description: t.note),
          ),
        ],
      ],
    );
  }

  static const List<String> _accents = [
    '#c9d645',
    '#5b6cf0',
    '#38cc5d',
    '#e3b172',
  ];

  static Color _color(String hex) =>
      Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));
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
          value: draft.sponsorName == null || draft.sponsorName!.isEmpty
              ? t.noSponsor
              : t.sponsorAdds(
                  brand: draft.sponsorName!,
                  amount: formatMoney(draft.sponsorAmount),
                ),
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
