import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';

/// `mv` — a clickable half-move; the current one is gold on dark. Hover is
/// tracked manually: an InkWell hover overlay keeps its colour from the
/// moment the pointer entered, so it would keep painting the dark highlight
/// over a cell that just became selected.
class MoveCell extends HookConsumerWidget {
  const MoveCell({
    super.key,
    required this._gameId,
    required this._move,
    this._isSelected = false,
  });

  final String _gameId;
  final Move _move;
  final bool _isSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hovered = useState(false);

    final background = _isSelected
        ? Palette.yellow
        : hovered.value
        ? Palette.navy3
        : Colors.transparent;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => hovered.value = true,
      onExit: (_) => hovered.value = false,
      child: GestureDetector(
        onTap: () {
          ref
              .read(gameHistoryControllerProvider(_gameId).notifier)
              .go(_move.number!);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            _move.san ?? '',
            style: context.appText.algebraic.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: _isSelected ? Palette.onPrimary : Palette.ink,
            ),
          ),
        ),
      ),
    );
  }
}
