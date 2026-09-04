import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';

/// The time controls the sheet offers, grouped as the form's presets are.
const _timeControls = <(int, int)>[
  (1, 0),
  (3, 2),
  (5, 0),
  (10, 0),
  (15, 10),
  (30, 0),
];

/// The stakes the lobby is worth asking about — the create-game form's own
/// quick bets.
const _stakes = <double>[5, 10, 25, 50, 100];

/// Opens the lobby's filter sheet. Resolves when it closes.
Future<void> showLobbyFilterSheet(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    builder: (context) => const LobbyFilterDialog(),
  );
}

/// `.lobby-filter-btn`'s sheet: the questions the chip row has no room for.
///
/// Every control here narrows the whole waiting list, not the page on screen —
/// which is the difference between this and the chips it sits beside, and the
/// reason both go through the same [LobbyFilter].
///
/// Edits are held locally and applied on "Show games": a filter that refetched
/// on every tap would fire five requests while somebody made up their mind.
class LobbyFilterDialog extends HookConsumerWidget {
  const LobbyFilterDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.lobby.board;
    final draft = useState(ref.read(lobbyFilterSelectionProvider));

    void apply() {
      ref.read(lobbyControllerProvider.notifier).filterBy(draft.value);

      Navigator.of(context).pop();
    }

    return AlertDialog(
      backgroundColor: Palette.navy2,
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.brLg),
      title: Text(l10n.filterTitle, style: AppText.h3),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              _Section(
                label: l10n.filterVariant,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    AppFilterChip(
                      label: l10n.filterAny,
                      selected: draft.value.variant == null,
                      onTap: () =>
                          draft.value = draft.value.copyWith(variant: null),
                    ),
                    for (final variant in GameVariant.values)
                      AppFilterChip(
                        label: variant.label(context),
                        selected: draft.value.variant == variant,
                        onTap: () => draft.value = draft.value.copyWith(
                          variant: variant,
                        ),
                      ),
                  ],
                ),
              ),
              _Section(
                label: l10n.filterTimeControl,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    AppFilterChip(
                      label: l10n.filterAny,
                      selected: draft.value.time == null,
                      onTap: () => draft.value = draft.value.copyWith(
                        time: null,
                        timeIncrement: null,
                      ),
                    ),
                    for (final (base, increment) in _timeControls)
                      AppFilterChip(
                        label: '$base+$increment',
                        selected:
                            draft.value.time == Duration(minutes: base) &&
                            draft.value.timeIncrement ==
                                Duration(seconds: increment),
                        onTap: () => draft.value = draft.value.copyWith(
                          time: Duration(minutes: base),
                          timeIncrement: Duration(seconds: increment),
                          // An exact control answers the speed question on its
                          // own; asking both would be asking twice.
                          speed: null,
                        ),
                      ),
                  ],
                ),
              ),
              _Section(
                label: l10n.filterStake,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    AppFilterChip(
                      label: l10n.filterAny,
                      selected: draft.value.stake == null,
                      onTap: () =>
                          draft.value = draft.value.copyWith(stake: null),
                    ),
                    for (final stake in _stakes)
                      AppFilterChip(
                        label: stake.toStringAsFixed(0),
                        selected: draft.value.stake == stake,
                        onTap: () =>
                            draft.value = draft.value.copyWith(stake: stake),
                      ),
                  ],
                ),
              ),
              _Section(
                label: l10n.filterVideo,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    AppFilterChip(
                      label: l10n.filterAny,
                      selected: draft.value.isRecordable == null,
                      onTap: () => draft.value = draft.value.copyWith(
                        isRecordable: null,
                      ),
                    ),
                    AppFilterChip(
                      label: l10n.filterVideoOn,
                      selected: draft.value.isRecordable == true,
                      onTap: () => draft.value = draft.value.copyWith(
                        isRecordable: true,
                      ),
                    ),
                    AppFilterChip(
                      label: l10n.filterVideoOff,
                      selected: draft.value.isRecordable == false,
                      onTap: () => draft.value = draft.value.copyWith(
                        isRecordable: false,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        GhostButton(
          onPressed: () => draft.value = const LobbyFilter(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Text(l10n.filterReset),
        ),
        GoldButton(
          onPressed: apply,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Text(l10n.filterApply),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this._label, required this._child});

  final String _label;
  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(_label.toUpperCase(), style: AppText.label),
          const SizedBox(height: 8),
          _child,
        ],
      ),
    );
  }
}
