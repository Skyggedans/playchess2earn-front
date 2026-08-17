import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/presentation/widgets/field_label.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

/// Fair-play capture toggle (off / full recording). Maps the draft's
/// `recordable` flag to the two options and back through [onGameUpdated].
///
/// Once there is a stake the choice disappears: a staked game must be recorded,
/// and the server rejects one that is not. Showing an option that cannot be
/// taken would only produce an error at the end of the form.
class FairPlaySection extends StatelessWidget {
  const FairPlaySection({
    super.key,
    required this._game,
    required this._onGameUpdated,
  });

  final Game _game;
  final void Function(Game) _onGameUpdated;

  @override
  Widget build(BuildContext context) {
    final isStaked = !_game.bet.isZero;
    final recordable = _game.recordable || isStaked;

    return Column(
      crossAxisAlignment: .start,
      children: [
        Row(
          children: [
            Icon(Icons.shield_outlined, size: 14, color: Palette.yellow),
            const SizedBox(width: 7),
            FieldLabel(context.t.home.cg.fairPlay, padded: false),
          ],
        ),
        const SizedBox(height: 9),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: .stretch,
            children: [
              if (!isStaked) ...[
                Expanded(
                  flex: 10,
                  child: _FpOption(
                    name: 'Off',
                    sub: 'No\nrecording',
                    selected: !recordable,
                    onTap: () =>
                        _onGameUpdated(_game.copyWith(recordable: false)),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                flex: 17,
                child: _FpOption(
                  name: isStaked ? 'Required' : 'Full',
                  sub: 'Cam · mic',
                  recBadge: true,
                  selected: recordable,
                  onTap: isStaked
                      ? null
                      : () => _onGameUpdated(_game.copyWith(recordable: true)),
                ),
              ),
            ],
          ),
        ),
        if (recordable) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: Palette.navy3,
              borderRadius: const BorderRadius.all(Radius.circular(11)),
              border: Border.all(color: Palette.line),
            ),
            child: Row(
              crossAxisAlignment: .start,
              children: [
                Icon(Icons.shield_outlined, size: 13, color: Palette.green),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.t.home.cg.fairPlayNote,
                    style: AppText.bodyDim.copyWith(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _FpOption extends StatelessWidget {
  const _FpOption({
    required this._name,
    required this._sub,
    required this._selected,
    required this._onTap,
    this._recBadge = false,
  });

  final String _name;
  final String _sub;
  final bool _selected;

  /// Null when the option is a statement rather than a choice — a staked game
  /// is recorded whether or not anybody taps this.
  final VoidCallback? _onTap;
  final bool _recBadge;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: _selected ? Palette.yellowFill08 : Palette.navy3,
          borderRadius: AppRadii.brMd,
          border: Border.all(
            color: _selected ? Palette.yellow : Palette.line,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Text(_name, style: AppText.captionStrong.copyWith(fontSize: 13.5)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _sub,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.captionFaint,
              ),
            ),
            if (_recBadge)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: const BoxDecoration(
                  color: Palette.yellow,
                  borderRadius: BorderRadius.all(Radius.circular(5)),
                ),
                child: Text(
                  context.t.home.cg.rec.toUpperCase(),
                  style: AppText.badge.copyWith(fontSize: 9, letterSpacing: .3),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
