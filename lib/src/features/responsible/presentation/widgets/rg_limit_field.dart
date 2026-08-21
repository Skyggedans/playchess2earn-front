import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/presentation/responsible_format.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_usage_bar.dart';
import 'package:playchess2earn/src/features/settings/integration/widgets.dart';

/// One limit: the period it covers, the value, how much of it is gone, and any
/// raise still waiting out its 24 hours (mockup `.rg-lim`).
class RgLimitField extends StatelessWidget {
  const RgLimitField({
    super.key,
    required this.periodLabel,
    required this.limit,
    required this.onSelect,
    required this.onCancelRaise,
  });

  final String periodLabel;
  final ResponsibleLimit limit;
  final void Function(double? capUsd) onSelect;
  final VoidCallback onCancelRaise;

  @override
  Widget build(BuildContext context) {
    final t = context.t.responsible.limits;
    final usage = limit.usage;
    final used = limit.usedUsd;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        SettingsFieldLabel(text: periodLabel),
        SettingsSelect<double?>(
          options: limit.options
              .map(
                (option) =>
                    (option, option == null ? t.noLimit : rgAmount(option)),
              )
              .toList(),
          selected: limit.capUsd,
          hintText: t.noLimit,
          onSelect: onSelect,
        ),
        if (usage != null) ...[
          const SizedBox(height: 8),
          RgUsageBar(usage: usage, isHot: limit.isNearlyUsedUp),
          const SizedBox(height: 5),
          Text(
            t.used(used: rgAmount(used!), cap: rgAmount(limit.capUsd!)),
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
        ] else if (used != null) ...[
          const SizedBox(height: 8),
          // No cap to fill, but the figure is still worth stating: it is the
          // number the player would be setting a limit against.
          Text(
            t.spentSoFar(used: rgAmount(used)),
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
        ],
        if (limit.pending case final pending?) ...[
          const SizedBox(height: 8),
          _PendingChip(pending: pending, onCancel: onCancelRaise),
        ],
      ],
    );
  }
}

/// A raise that has been asked for and is waiting (mockup `.rg-pend`).
class _PendingChip extends StatelessWidget {
  const _PendingChip({required this.pending, required this.onCancel});

  final ResponsiblePendingRaise pending;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final t = context.t.responsible.limits;
    final target = pending.toUsd;

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
      decoration: BoxDecoration(
        color: Palette.cautionFill12,
        borderRadius: AppRadii.brSm,
        border: Border.all(color: Palette.cautionBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              t.pending(
                value: target == null ? t.noLimit : rgAmount(target),
                date: rgDate(pending.effectiveAt, withTime: true),
              ),
              style: AppText.caption.copyWith(color: Palette.caution),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onCancel,
            child: Text(
              t.cancelRaise,
              style: AppText.captionStrong.copyWith(color: Palette.ink),
            ),
          ),
        ],
      ),
    );
  }
}
