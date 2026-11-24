import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/presentation/widgets/field_label.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

/// Fair-play capture choice (Off / Full recording). Maps the draft's
/// `recordable` flag to the two options and back through [onGameUpdated].
///
/// Both options are offered at every stake: the creator decides whether a game
/// is played on the record. Which one a draft starts on is the draft's call
/// (Full once staked, Off while free); this section draws `recordable` exactly
/// as it is, so the option shown as chosen is the one the game is created with.
///
/// Full names what it captures in glyphs — camera, screen and microphone, or
/// camera and microphone alone where this device cannot share a screen, and
/// the info mark then says why.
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
          // Equal halves: with the badge on Full's name line and the glyphs
          // under it, Full needs no more width than Off, and the 10:17 split
          // left Off too narrow for "recording" on the smallest phones.
          child: Row(
            crossAxisAlignment: .stretch,
            children: [
              Expanded(
                child: _FpOption(
                  name: l10n.fpOff,
                  sub: Text(
                    l10n.fpOffSub,
                    maxLines: 2,
                    overflow: .ellipsis,
                    style: AppText.captionFaint,
                  ),
                  isSelected: !isRecordable,
                  onTap: () =>
                      _onGameUpdated(_game.copyWith(recordable: false)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FpOption(
                  name: l10n.fpFull,
                  // Glyphs rather than the words "Cam · screen · mic", as the
                  // mockup has them.
                  sub: _Caps(isScreenCapable: _isScreenCapable),
                  hasRecBadge: true,
                  isSelected: isRecordable,
                  onTap: () => _onGameUpdated(_game.copyWith(recordable: true)),
                ),
              ),
            ],
          ),
        ),
        if (isRecordable) ...[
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
      ],
    );
  }
}

/// `.fpo-caps` — what a recorded game captures: camera, screen and
/// microphone, in that order, or camera and microphone where no screen can be
/// shared.
///
/// Full shares its row with Off at every stake now, so on the narrowest phone
/// the glyphs are drawn smaller rather than run past the option's edge.
class _Caps extends StatelessWidget {
  const _Caps({required this._isScreenCapable});

  final bool _isScreenCapable;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: FittedBox(
        fit: .scaleDown,
        child: Row(
          mainAxisSize: .min,
          spacing: 6,
          children: [
            const Icon(
              Icons.videocam_outlined,
              size: 13,
              color: Palette.inkFaint,
            ),
            if (_isScreenCapable)
              const Icon(
                Icons.desktop_windows_outlined,
                size: 13,
                color: Palette.inkFaint,
              ),
            const Icon(
              Icons.mic_none_rounded,
              size: 13,
              color: Palette.inkFaint,
            ),
          ],
        ),
      ),
    );
  }
}

class _FpOption extends StatelessWidget {
  const _FpOption({
    required this._name,
    required this._sub,
    required this._isSelected,
    required this._onTap,
    this._hasRecBadge = false,
  });

  final String _name;
  final Widget _sub;
  final bool _isSelected;
  final VoidCallback _onTap;
  final bool _hasRecBadge;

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
        // The name and its badge on one line, what it records under them: the
        // three used to share one row, so on a phone Off's "No recording" had
        // a sliver of width and broke as "No rec" over "ording", and Full's
        // REC chip was squeezed against the edge (EG-826).
        child: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    _name,
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: AppText.captionStrong.copyWith(fontSize: 13.5),
                  ),
                ),
                if (_hasRecBadge) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: const BoxDecoration(
                      color: Palette.yellow,
                      borderRadius: BorderRadius.all(Radius.circular(5)),
                    ),
                    child: Text(
                      context.t.home.cg.rec.toUpperCase(),
                      maxLines: 1,
                      style: AppText.badge.copyWith(
                        fontSize: 9,
                        letterSpacing: .3,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            _sub,
          ],
        ),
      ),
    );
  }
}
