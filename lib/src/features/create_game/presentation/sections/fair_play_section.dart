import 'package:flutter/gestures.dart';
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
///
/// The mockup's third capture glyph — screen — is deliberately absent: nothing
/// in this client captures a screen (there is no `getDisplayMedia` anywhere in
/// the app), so drawing it would promise a recording the platform cannot make.
class FairPlaySection extends StatelessWidget {
  const FairPlaySection({
    super.key,
    required this._game,
    required this._onGameUpdated,
    this._onHowItWorks,
  });

  final Game _game;
  final void Function(Game) _onGameUpdated;

  /// Where "How it works" scrolls to. Null leaves the note unlinked.
  final VoidCallback? _onHowItWorks;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.home.cg;
    final isStaked = !_game.bet.isZero;
    final recordable = _game.recordable || isStaked;

    return Column(
      crossAxisAlignment: .start,
      children: [
        Row(
          children: [
            Icon(Icons.shield_outlined, size: 14, color: Palette.yellow),
            const SizedBox(width: 7),
            FieldLabel(
              context.t.home.cg.fairPlay,
              padded: false,
              info: context.t.home.cg.fairPlayInfo,
            ),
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
                    name: l10n.fpOff,
                    sub: Text(
                      l10n.fpOffSub,
                      maxLines: 2,
                      overflow: .ellipsis,
                      style: AppText.captionFaint,
                    ),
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
                  name: isStaked ? l10n.fpRequired : l10n.fpFull,
                  // Glyphs rather than the words "Cam · mic", as the mockup has
                  // them. Two, not three: the mockup's third cap is screen
                  // capture, and this client has no screen-share path at all —
                  // LiveKit records the camera and the microphone.
                  sub: const _Caps(),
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

/// `.fpo-caps` — what a recorded game actually captures.
class _Caps extends StatelessWidget {
  const _Caps();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: .min,
      children: [
        Icon(Icons.videocam_outlined, size: 13, color: Palette.inkFaint),
        SizedBox(width: 6),
        Icon(Icons.mic_none_rounded, size: 13, color: Palette.inkFaint),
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
  final Widget _sub;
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
            Expanded(child: _sub),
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
