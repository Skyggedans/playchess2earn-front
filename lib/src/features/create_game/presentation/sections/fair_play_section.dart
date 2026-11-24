import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/presentation/widgets/field_label.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

/// Fair-play capture choice (No recording / Recorded). Maps the draft's
/// `recordable` flag to the two options and back through [onGameUpdated].
///
/// Both options are offered at every stake: the creator decides whether a game
/// is played on the record. Which one a draft starts on is the draft's call
/// (Full once staked, Off while free); this section draws `recordable` exactly
/// as it is, so the option shown as chosen is the one the game is created with.
///
/// Each choice says what it means in words (EG-841): no recording means a
/// dispute can't be checked; a recorded game captures the camera, the screen
/// and the microphone — or the camera and the microphone alone where this
/// device cannot share a screen, and the info mark then says why. How a
/// recording is kept stands under both, because it is what decides the choice.
class FairPlaySection extends StatelessWidget {
  const FairPlaySection({
    super.key,
    required this._game,
    required this._onGameUpdated,
    required this._isScreenCapable,
    this._onHowItWorks,
  });

  final Game _game;
  final void Function(Game) _onGameUpdated;

  /// Whether this browser can share a whole screen, which Full then records.
  final bool _isScreenCapable;

  /// Where "How it works" scrolls to. Null leaves the note unlinked.
  final VoidCallback? _onHowItWorks;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.home.cg;
    final isRecordable = _game.recordable;

    return Column(
      crossAxisAlignment: .start,
      children: [
        Row(
          children: [
            Icon(Icons.shield_outlined, size: 14, color: Palette.yellow),
            const SizedBox(width: 7),
            FieldLabel(
              l10n.fairPlay,
              padded: false,
              info: _isScreenCapable
                  ? l10n.fairPlayInfo
                  : l10n.fairPlayInfoNoScreen,
            ),
          ],
        ),
        const SizedBox(height: 9),
        IntrinsicHeight(
          // Equal halves: each choice is a name over a line of what it means,
          // so neither needs more width than the other, and the old 10:17
          // split left Off too narrow for "recording" on the smallest phones.
          child: Row(
            crossAxisAlignment: .stretch,
            children: [
              Expanded(
                child: _FpOption(
                  name: l10n.fpOff,
                  sub: l10n.fpOffSub,
                  isSelected: !isRecordable,
                  onTap: () =>
                      _onGameUpdated(_game.copyWith(recordable: false)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FpOption(
                  name: l10n.fpFull,
                  sub: _isScreenCapable
                      ? l10n.fpFullSub
                      : l10n.fpFullSubNoScreen,
                  isSelected: isRecordable,
                  onTap: () => _onGameUpdated(_game.copyWith(recordable: true)),
                ),
              ),
            ],
          ),
        ),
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
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '${l10n.fairPlayNote} '),
                      // Only offered when somebody can act on it: a form
                      // rendered away from the page it scrolls into gets the
                      // note without the link.
                      if (_onHowItWorks case final onTap?)
                        TextSpan(
                          text: l10n.fairPlayHowItWorks,
                          style: const TextStyle(color: Palette.yellow),
                          recognizer: TapGestureRecognizer()..onTap = onTap,
                        ),
                    ],
                  ),
                  style: AppText.bodyDim.copyWith(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FpOption extends StatelessWidget {
  const _FpOption({
    required this._name,
    required this._sub,
    required this._isSelected,
    required this._onTap,
  });

  final String _name;
  final String _sub;
  final bool _isSelected;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: _isSelected ? Palette.yellowFill08 : Palette.navy3,
          borderRadius: AppRadii.brMd,
          border: Border.all(
            color: _isSelected ? Palette.yellow : Palette.line,
            width: 1.5,
          ),
        ),
        // The name on one line, what it means under it: the two used to
        // share one row, so on a phone "No recording" had a sliver of width
        // and broke as "No rec" over "ording" (EG-826).
        child: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            Text(
              _name,
              maxLines: 1,
              overflow: .ellipsis,
              style: AppText.captionStrong.copyWith(fontSize: 13.5),
            ),
            const SizedBox(height: 4),
            Text(
              _sub,
              maxLines: 2,
              overflow: .ellipsis,
              style: AppText.captionFaint,
            ),
          ],
        ),
      ),
    );
  }
}
