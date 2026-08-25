import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_limit_field.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_usage_bar.dart';
import 'package:playchess2earn/src/features/settings/integration/widgets.dart';

/// Deposit, stake and loss limits, with the 24-hour rule stated once at the top
/// (mockup `RgLimitsCard`).
class RgLimitsCard extends StatelessWidget {
  const RgLimitsCard({
    super.key,
    required this.state,
    required this.onSelect,
    required this.onCancelRaise,
  });

  final ResponsibleState state;
  final void Function(ResponsibleLimitField field, double? capUsd) onSelect;
  final void Function(ResponsibleLimitField field) onCancelRaise;

  @override
  Widget build(BuildContext context) {
    final t = context.t.responsible.limits;

    return SettingsCard(
      title: t.title,
      trailing: Text(
        t.hint,
        style: AppText.caption.copyWith(color: Palette.inkFaint),
      ),
      children: [
        const SizedBox(height: 10),
        RgNoticeBox(
          icon: Icons.shield_outlined,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: t.noteStrong, style: AppText.captionStrong),
                const TextSpan(text: ' '),
                TextSpan(text: t.noteRest),
              ],
            ),
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
        ),
        const SizedBox(height: 18),
        _Block(
          label: t.depositLabel,
          description: t.depositDesc,
          fields: [
            (.depositDaily, t.daily),
            (.depositWeekly, t.weekly),
            (.depositMonthly, t.monthly),
          ],
          state: state,
          onSelect: onSelect,
          onCancelRaise: onCancelRaise,
        ),
        const SizedBox(height: 18),
        _Block(
          label: t.stakeLabel,
          description: t.stakeDesc,
          fields: [(.stakePerGame, t.perGame)],
          state: state,
          onSelect: onSelect,
          onCancelRaise: onCancelRaise,
        ),
        const SizedBox(height: 18),
        _Block(
          label: t.lossLabel,
          description: t.lossDesc,
          fields: [(.lossDaily, t.daily), (.lossWeekly, t.weekly)],
          state: state,
          onSelect: onSelect,
          onCancelRaise: onCancelRaise,
          // Said here rather than swallowed: a loss limit measured over a
          // ledger nothing is writing to cannot fire, and a screen that let it
          // look enforced would be lying.
          footnote: state.isLossLimitAdvisory ? t.lossAdvisory : null,
        ),
      ],
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({
    required this.label,
    required this.description,
    required this.fields,
    required this.state,
    required this.onSelect,
    required this.onCancelRaise,
    this.footnote,
  });

  final String label;
  final String description;
  final List<(ResponsibleLimitField, String)> fields;
  final ResponsibleState state;
  final void Function(ResponsibleLimitField field, double? capUsd) onSelect;
  final void Function(ResponsibleLimitField field) onCancelRaise;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final columns = fields
        .map((entry) => (entry.$2, state.limitFor(entry.$1)))
        .where((entry) => entry.$2 != null)
        .map(
          (entry) => RgLimitField(
            periodLabel: entry.$1,
            limit: entry.$2!,
            onSelect: (capUsd) => onSelect(entry.$2!.field, capUsd),
            onCancelRaise: () => onCancelRaise(entry.$2!.field),
          ),
        )
        .toList();

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(label, style: AppText.bodyStrong),
        const SizedBox(height: 3),
        Text(
          description,
          style: AppText.caption.copyWith(color: Palette.inkDim),
        ),
        const SizedBox(height: 12),
        _Columns(children: columns),
        if (footnote case final note?) ...[
          const SizedBox(height: 10),
          RgNoticeBox(
            icon: Icons.info_outline_rounded,
            tone: .caution,
            child: Text(
              note,
              style: AppText.caption.copyWith(color: Palette.caution),
            ),
          ),
        ],
      ],
    );
  }
}

/// Side by side where there is room, stacked where there is not — the mockup's
/// `.rg-limgrid`, which collapses to one column below 640px.
class _Columns extends StatelessWidget {
  const _Columns({required this.children});

  final List<Widget> children;

  static const _breakpoint = Breakpoints.smallPhone;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _breakpoint || children.length == 1) {
          return Column(
            crossAxisAlignment: .stretch,
            spacing: 14,
            children: children,
          );
        }

        return Row(
          crossAxisAlignment: .start,
          spacing: 12,
          children: children.map((child) => Expanded(child: child)).toList(),
        );
      },
    );
  }
}
