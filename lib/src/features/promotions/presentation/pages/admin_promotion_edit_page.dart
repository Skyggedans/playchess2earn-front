import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/promotions/application/promotions_providers.dart';
import 'package:playchess2earn/src/features/promotions/domain/campaign_validation.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/admin_promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/enums/promotion_enums.dart';
import 'package:playchess2earn/src/features/promotions/presentation/campaign_form.dart';
import 'package:playchess2earn/src/features/promotions/presentation/promotion_format.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';

/// `/admin/promotions/new` and `/admin/promotions/:id` (EG-815): a
/// campaign's structured form. A draft is written here; a published campaign
/// is shown read-only, since its rules are a promise once it is live.
///
/// The form refuses what the server would (`validateCampaignDraft`) before it
/// sends anything, and shows the server's own words for anything it refuses
/// anyway.
class AdminPromotionEditPage extends ConsumerWidget {
  const AdminPromotionEditPage({super.key, this._campaignId});

  final int? _campaignId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    if (user.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (user.value?.isAdmin != true) return const NotFoundPage();

    final id = _campaignId;

    if (id == null) {
      return _CampaignForm(
        key: const ValueKey('new'),
        initial: CampaignFormInputs.defaults(DateTime.now().toUtc()),
      );
    }

    return switch (ref.watch(adminPromotionProvider(id))) {
      AsyncValue(:final value?) => _CampaignForm(
        key: ValueKey(id),
        campaignId: id,
        initial: value.draft,
        isReadOnly: value.status != .draft,
      ),
      AsyncError() => PfError(
        context.t.promotions.admin.loadFailed,
        onRetry: () => ref.invalidate(adminPromotionProvider(id)),
      ),
      _ => const Center(child: PfSpinner()),
    };
  }
}

class _CampaignForm extends HookConsumerWidget {
  const _CampaignForm({
    super.key,
    required this._initial,
    this._campaignId,
    this._isReadOnly = false,
  });

  final PromotionCampaignDraft _initial;
  final int? _campaignId;
  final bool _isReadOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.promotions.admin;
    final f = t.form;
    final inputs = useMemoized(() => CampaignFormInputs.fromDraft(_initial));
    final badNumbers = useState(<String>{});
    final issues = useState(<CampaignIssue>[]);
    final isSaving = useState(false);
    final serverError = useState<String?>(null);

    useEffect(() => inputs.dispose, [inputs]);
    useListenable(useMemoized(() => inputs.changes, [inputs]));

    String? errorOf(String key, {CampaignField? field}) {
      if (badNumbers.value.contains(key)) {
        return key == 'startsAt' || key == 'endsAt' ? f.badDate : f.notANumber;
      }

      final issue = field == null
          ? null
          : issues.value.where((issue) => issue.field == field).firstOrNull;

      return issue == null ? null : issueText(context, issue);
    }

    Future<void> save() async {
      final result = inputs.read();

      badNumbers.value = result.badNumbers;
      issues.value = result.issues;
      serverError.value = null;

      final draft = result.draft;

      if (draft == null) return;

      isSaving.value = true;

      try {
        await ref
            .read(savePromotionDraftUseCaseProvider)
            .call(draft, campaignId: _campaignId);

        ref.invalidate(adminPromotionsProvider);

        if (_campaignId case final id?) {
          ref.invalidate(adminPromotionProvider(id));
        }

        if (!context.mounted) return;

        const AdminPromotionsRoute().go(context);
      } on PromotionAdminException catch (error) {
        if (!context.mounted) return;

        serverError.value = error.message == null
            ? t.actionFailedGeneric
            : t.actionFailed(reason: error.message!);
      } finally {
        if (context.mounted) isSaving.value = false;
      }
    }

    final isEnabled = !_isReadOnly;
    final hasErrors = badNumbers.value.isNotEmpty || issues.value.isNotEmpty;

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          maxWidth: 960,
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 16,
            children: [
              Text(
                _campaignId == null ? f.createTitle : f.editTitle,
                style: AppText.h2,
              ),
              if (_isReadOnly)
                Text(
                  f.readOnly,
                  key: const ValueKey('admin-promotion-read-only'),
                  style: AppText.body.copyWith(color: Palette.caution),
                ),
              _Section(
                title: f.sectionBasics,
                children: [
                  _Input(
                    label: f.name,
                    controller: inputs.name,
                    error: errorOf('name', field: .name),
                    isEnabled: isEnabled,
                    isWide: true,
                  ),
                  _Input(
                    label: f.description,
                    controller: inputs.description,
                    error: errorOf('description', field: .description),
                    isEnabled: isEnabled,
                    isWide: true,
                    maxLines: 4,
                  ),
                  _Input(
                    label: f.artUrl,
                    controller: inputs.artUrl,
                    error: errorOf('artUrl', field: .artUrl),
                    isEnabled: isEnabled,
                    isWide: true,
                  ),
                  _Input(
                    label: f.startsAt,
                    controller: inputs.startsAt,
                    error: errorOf('startsAt'),
                    isEnabled: isEnabled,
                  ),
                  _Input(
                    label: f.endsAt,
                    controller: inputs.endsAt,
                    error: errorOf('endsAt', field: .period),
                    isEnabled: isEnabled,
                  ),
                ],
              ),
              _Section(
                title: f.sectionEligibility,
                children: [
                  _Input(
                    label: f.minGames,
                    controller: inputs.minGames,
                    error: errorOf('minGames', field: .minGames),
                    isEnabled: isEnabled,
                  ),
                  _Input(
                    label: f.minMoves,
                    controller: inputs.minMoves,
                    error: errorOf('minMoves', field: .minMoves),
                    isEnabled: isEnabled,
                  ),
                  _Input(
                    label: f.minDistinctOpponents,
                    controller: inputs.minDistinctOpponents,
                    error: errorOf(
                      'minDistinctOpponents',
                      field: .minDistinctOpponents,
                    ),
                    isEnabled: isEnabled,
                  ),
                  _Choice<PromotionGameKind>(
                    label: f.gameKind,
                    value: inputs.gameKind.value,
                    options: [
                      (PromotionGameKind.any, f.gameKindAny),
                      (PromotionGameKind.rated, f.gameKindRated),
                      (PromotionGameKind.staked, f.gameKindStaked),
                    ],
                    onChanged: isEnabled
                        ? (kind) => inputs.gameKind.value = kind
                        : null,
                  ),
                  _Switch(
                    label: f.excludeService,
                    value: inputs.isServiceExcluded,
                    isEnabled: isEnabled,
                  ),
                  _Switch(
                    label: f.excludeLinked,
                    value: inputs.isLinkedExcluded,
                    isEnabled: isEnabled,
                  ),
                ],
              ),
              _Section(
                title: f.sectionAttempts,
                children: [
                  _Input(
                    label: f.pawnsOnEligibility,
                    controller: inputs.pawnsOnEligibility,
                    error: errorOf(
                      'pawnsOnEligibility',
                      field: .pawnsOnEligibility,
                    ),
                    isEnabled: isEnabled,
                  ),
                  _Input(
                    label: f.extraPawns,
                    controller: inputs.extraPawns,
                    error: errorOf('extraPawns', field: .extraPawns),
                    isEnabled: isEnabled,
                  ),
                  _Input(
                    label: f.extraEveryGames,
                    controller: inputs.extraEveryGames,
                    error: errorOf('extraEveryGames', field: .extraEveryGames),
                    isEnabled: isEnabled,
                  ),
                  _Input(
                    label: f.dailyCap,
                    controller: inputs.dailyCap,
                    error: errorOf('dailyCap', field: .dailyCap),
                    isEnabled: isEnabled,
                  ),
                  _Input(
                    label: f.campaignCap,
                    controller: inputs.campaignCap,
                    error: errorOf('campaignCap', field: .campaignCap),
                    isEnabled: isEnabled,
                  ),
                ],
              ),
              _Section(
                title: f.sectionPrizes,
                children: [
                  for (final prize in inputs.prizes)
                    _PrizeRow(
                      inputs: prize,
                      isEnabled: isEnabled,
                      badNumbers: badNumbers.value,
                      issues: issues.value,
                    ),
                ],
              ),
              _Section(
                title: f.sectionOdds,
                children: [
                  for (final (index, capture) in inputs.captures.indexed)
                    _StepRow(
                      index: index,
                      capture: capture,
                      gift: inputs.gifts[index],
                      isEnabled: isEnabled,
                      badNumbers: badNumbers.value,
                    ),
                ],
              ),
              _Section(
                title: f.sectionWeights,
                children: [
                  for (final entry in inputs.weights.entries)
                    _Input(
                      label: '${tierLabel(context, entry.key)} · ${f.weight}',
                      controller: entry.value,
                      error: errorOf('weight.${entry.key.name}'),
                      isEnabled: isEnabled,
                    ),
                ],
              ),
              _Section(
                title: f.sectionMoney,
                children: [
                  _Input(
                    label: f.budget,
                    controller: inputs.budget,
                    error: errorOf('budget', field: .budget),
                    isEnabled: isEnabled,
                  ),
                  _Input(
                    label: f.wageringMultiplier,
                    controller: inputs.wageringMultiplier,
                    error: errorOf(
                      'wageringMultiplier',
                      field: .wageringMultiplier,
                    ),
                    isEnabled: isEnabled,
                  ),
                  _Input(
                    label: f.bonusExpiryDays,
                    controller: inputs.bonusExpiryDays,
                    error: errorOf('bonusExpiryDays', field: .bonusExpiryDays),
                    isEnabled: isEnabled,
                  ),
                ],
              ),
              _Section(
                title: f.sectionRegions,
                children: [
                  _Input(
                    label: f.allowedCountries,
                    controller: inputs.allowedCountries,
                    isEnabled: isEnabled,
                    isWide: true,
                  ),
                  _Input(
                    label: f.blockedCountries,
                    controller: inputs.blockedCountries,
                    isEnabled: isEnabled,
                    isWide: true,
                  ),
                ],
              ),
              if (hasErrors)
                Column(
                  key: const ValueKey('admin-promotion-issues'),
                  crossAxisAlignment: .start,
                  spacing: 4,
                  children: [
                    Text(
                      f.fixErrors,
                      style: AppText.bodyBold.copyWith(color: Palette.caution),
                    ),
                    for (final issue in issues.value)
                      Text(
                        issueText(context, issue),
                        style: AppText.caption.copyWith(color: Palette.caution),
                      ),
                  ],
                ),
              if (serverError.value case final message?)
                Text(
                  message,
                  key: const ValueKey('admin-promotion-server-error'),
                  style: AppText.body.copyWith(color: Palette.caution),
                ),
              if (isEnabled)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: GoldButton(
                    key: E2eKeys.adminPromotionSave,
                    isBusy: isSaving.value,
                    onPressed: isSaving.value ? null : save,
                    child: Text(f.save),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The sentence an issue reads as.
String issueText(BuildContext context, CampaignIssue issue) {
  final t = context.t.promotions.admin.form.issue;

  return switch (issue.rule) {
    .required => t.required,
    .tooLong => t.tooLong(max: issue.max ?? 0),
    .outOfRange when issue.field == .stepOdds => t.stepOutOfRange(
      step: issue.step ?? 0,
    ),
    .outOfRange when issue.max == null => t.atLeast(min: issue.min ?? 0),
    .outOfRange => t.outOfRange(min: issue.min ?? 0, max: issue.max ?? 0),
    .endBeforeStart => t.endBeforeStart,
    .needsEveryGames => t.needsEveryGames,
    .cashNeedsAmount => t.cashNeedsAmount,
    .wholeCents => t.wholeCents,
    .stepOddsOverTotal => t.stepOddsOverTotal(step: issue.step ?? 0),
    .weightsAllZero => t.weightsAllZero,
    .pieceWithoutPrize => t.pieceWithoutPrize(
      tier: tierLabel(context, issue.tier ?? .unknown),
    ),
    .giftWithoutLine => t.giftWithoutLine,
    .budgetRequired => t.budgetRequired,
    .invalidCountry => t.invalidCountry(code: issue.value ?? ''),
  };
}

class _Section extends StatelessWidget {
  const _Section({required this._title, required this._children});

  final String _title;
  final List<Widget> _children;

  @override
  Widget build(BuildContext context) {
    return PfCard(
      title: _title,
      child: Wrap(spacing: 14, runSpacing: 14, children: _children),
    );
  }
}

class _Input extends StatelessWidget {
  const _Input({
    required this._label,
    required this._controller,
    required this._isEnabled,
    this._error,
    this._isWide = false,
    this._maxLines = 1,
  });

  final String _label;
  final TextEditingController _controller;
  final bool _isEnabled;
  final String? _error;
  final bool _isWide;
  final int _maxLines;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = _isWide
            ? constraints.maxWidth
            : constraints.maxWidth.clamp(0, 230).toDouble();

        return SizedBox(
          width: width,
          child: TextField(
            controller: _controller,
            enabled: _isEnabled,
            maxLines: _maxLines,
            decoration: InputDecoration(
              labelText: _label,
              errorText: _error,
              errorMaxLines: 3,
            ),
          ),
        );
      },
    );
  }
}

class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this._label,
    required this._value,
    required this._options,
    required this._onChanged,
  });

  final String _label;
  final T _value;
  final List<(T, String)> _options;
  final ValueChanged<T>? _onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      spacing: 6,
      children: [
        Text(_label, style: AppText.caption.copyWith(color: Palette.inkDim)),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (value, label) in _options)
              ChoiceChip(
                label: Text(label),
                selected: value == _value,
                onSelected: _onChanged == null
                    ? null
                    : (_) => _onChanged(value),
              ),
          ],
        ),
      ],
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch({
    required this._label,
    required this._value,
    required this._isEnabled,
  });

  final String _label;
  final ValueNotifier<bool> _value;
  final bool _isEnabled;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Row(
        mainAxisSize: .min,
        spacing: 8,
        children: [
          Switch(
            value: _value.value,
            onChanged: _isEnabled ? (value) => _value.value = value : null,
          ),
          Flexible(child: Text(_label, style: AppText.caption)),
        ],
      ),
    );
  }
}

/// One tier's line: whether it is in the table, cash or trophy, and its
/// amount, cap and fallback credits.
class _PrizeRow extends StatelessWidget {
  const _PrizeRow({
    required this._inputs,
    required this._isEnabled,
    required this._badNumbers,
    required this._issues,
  });

  final PrizeLineInputs _inputs;
  final bool _isEnabled;
  final Set<String> _badNumbers;
  final List<CampaignIssue> _issues;

  @override
  Widget build(BuildContext context) {
    final f = context.t.promotions.admin.form;
    final tier = _inputs.tier;
    final isIncluded = _inputs.isIncluded.value;
    final isCash = _inputs.kind.value == .cash;

    String? errorOf(String key, CampaignField field) {
      if (_badNumbers.contains('$key.${tier.name}')) return f.notANumber;

      final issue = _issues
          .where((issue) => issue.field == field && issue.tier == tier)
          .firstOrNull;

      return issue == null ? null : issueText(context, issue);
    }

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        key: ValueKey('admin-promotion-prize-${tier.name}'),
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: .center,
        children: [
          SizedBox(
            width: 170,
            child: Row(
              children: [
                Checkbox(
                  value: isIncluded,
                  onChanged: _isEnabled
                      ? (value) => _inputs.isIncluded.value = value ?? false
                      : null,
                ),
                Flexible(
                  child: Text(
                    tierLabel(context, tier),
                    style: AppText.bodyBold,
                  ),
                ),
              ],
            ),
          ),
          if (isIncluded) ...[
            _Choice<PrizeKind>(
              label: f.include,
              value: _inputs.kind.value,
              options: [
                (PrizeKind.cash, f.kindCash),
                (PrizeKind.trophy, f.kindTrophy),
              ],
              onChanged: _isEnabled
                  ? (kind) => _inputs.kind.value = kind
                  : null,
            ),
            if (isCash)
              _Input(
                label: f.amount,
                controller: _inputs.amount,
                error: errorOf('amount', .prizeAmount),
                isEnabled: _isEnabled,
              ),
            _Input(
              label: f.issueCap,
              controller: _inputs.issueCap,
              error: errorOf('issueCap', .issueCap),
              isEnabled: _isEnabled,
            ),
            _Input(
              label: f.fallbackCredits,
              controller: _inputs.fallbackCredits,
              error: errorOf('fallbackCredits', .fallbackCredits),
              isEnabled: _isEnabled,
            ),
          ],
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this._index,
    required this._capture,
    required this._gift,
    required this._isEnabled,
    required this._badNumbers,
  });

  final int _index;
  final TextEditingController _capture;
  final TextEditingController _gift;
  final bool _isEnabled;
  final Set<String> _badNumbers;

  @override
  Widget build(BuildContext context) {
    final t = context.t.promotions;
    final f = t.admin.form;

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: .center,
        children: [
          SizedBox(
            width: 70,
            child: Text(
              t.odds.fromTo(from: _index + 2, to: _index + 3),
              style: AppText.bodyBold,
            ),
          ),
          _Input(
            label: f.captureOdds,
            controller: _capture,
            error: _badNumbers.contains('capture.$_index')
                ? f.notANumber
                : null,
            isEnabled: _isEnabled,
          ),
          _Input(
            label: f.giftOdds,
            controller: _gift,
            error: _badNumbers.contains('gift.$_index') ? f.notANumber : null,
            isEnabled: _isEnabled,
          ),
        ],
      ),
    );
  }
}
