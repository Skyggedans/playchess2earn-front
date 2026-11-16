import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/landing_bits.dart';

/// "How fair play is enforced." The anchor of the `#fair` jump link: the
/// enforcement points on the left, a game-review panel and the interactive
/// Verified-Live toggle on the right.
class FairPlayBlock extends StatelessWidget {
  const FairPlayBlock({super.key, required this.onReadPolicy});

  /// The note's "Read the fair-play policy →" — the full policy page.
  final VoidCallback onReadPolicy;

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.fairPlay;

    final left = _FairPoints(
      titles: t.pointTitles,
      bodies: t.pointBodies,
      optionalLabel: t.optional,
      note: t.note,
      policyLink: t.policyLink,
      onReadPolicy: onReadPolicy,
    );

    final right = Column(
      crossAxisAlignment: .stretch,
      children: const [
        _ReviewPanel(),
        SizedBox(height: 18),
        _VerifiedLiveCard(),
      ],
    );

    return LandingSection(
      deep: true,
      child: Column(
        children: [
          SectionHead(
            eyebrow: t.eyebrow,
            title: [TextSpan(text: t.title)],
            lede: t.lede,
            centered: true,
          ),
          const SizedBox(height: 40),
          AdaptiveArea(
            at: Breakpoints.desktop,
            narrow: (_) => Column(
              crossAxisAlignment: .stretch,
              children: [left, const SizedBox(height: 22), right],
            ),
            wide: (_) => Row(
              crossAxisAlignment: .start,
              children: [
                Expanded(flex: 6, child: left),
                const SizedBox(width: 28),
                Expanded(flex: 5, child: right),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One glyph per enforcement point, in the order the copy lists them: what is
/// analysed, the optional camera, the held review, the returned stake, the
/// appeal.
const List<IconData> _fairPointIcons = [
  Icons.search,
  Icons.videocam_outlined,
  Icons.shield_outlined,
  Icons.check_circle_outline,
  Icons.flag_outlined,
];

class _FairPoints extends StatelessWidget {
  const _FairPoints({
    required this._titles,
    required this._bodies,
    required this._optionalLabel,
    required this._note,
    required this._policyLink,
    required this._onReadPolicy,
  });

  final List<String> _titles;
  final List<String> _bodies;
  final String _optionalLabel;
  final String _note;
  final String _policyLink;
  final VoidCallback _onReadPolicy;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        for (final (index, title) in _titles.indexed)
          _FairPoint(
            icon: _fairPointIcons[index % _fairPointIcons.length],
            title: title,
            body: _bodies[index],
            optionalLabel: index == 1 ? _optionalLabel : null,
            hasDivider: index < _titles.length - 1,
          ),
        const SizedBox(height: 20),
        _FairNote(
          text: _note,
          policyLink: _policyLink,
          onReadPolicy: _onReadPolicy,
        ),
      ],
    );
  }
}

class _FairPoint extends StatelessWidget {
  const _FairPoint({
    required this._icon,
    required this._title,
    required this._body,
    required this._optionalLabel,
    required this._hasDivider,
  });

  final IconData _icon;
  final String _title;
  final String _body;
  final String? _optionalLabel;
  final bool _hasDivider;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        border: _hasDivider
            ? const Border(bottom: BorderSide(color: Palette.line))
            : null,
      ),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          GlyphBadge(
            icon: _icon,
            boxSize: 44,
            iconSize: 21,
            background: Palette.yellowFill14,
            radius: const BorderRadius.all(Radius.circular(12)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        _title,
                        style: AppText.bodyStrong.copyWith(fontSize: 15),
                      ),
                    ),
                    if (_optionalLabel != null) ...[
                      const SizedBox(width: 8),
                      Pill(
                        background: Palette.navy3,
                        foreground: Palette.inkDim,
                        child: Text(_optionalLabel),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _body,
                  style: AppText.bodyDim.copyWith(fontSize: 13.5, height: 1.6),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FairNote extends StatelessWidget {
  const _FairNote({
    required this._text,
    required this._policyLink,
    required this._onReadPolicy,
  });

  final String _text;
  final String _policyLink;
  final VoidCallback _onReadPolicy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          const Icon(Icons.shield_outlined, size: 20, color: Palette.yellow),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(
                  _text,
                  style: AppText.bodyDim.copyWith(fontSize: 13.5, height: 1.6),
                ),
                const SizedBox(height: 6),
                InkWell(
                  borderRadius: AppRadii.brSm,
                  onTap: _onReadPolicy,
                  child: Text(
                    _policyLink,
                    style: AppText.captionStrong.copyWith(
                      fontSize: 13.5,
                      color: Palette.yellow,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The position the review panel shows: a quiet Italian Game, the same one the
/// mockup screens. Nothing here is a real game — the panel is a trust visual,
/// so the board is a still, not a feed.
const String _reviewedFen =
    'r1bqkb1r/pppp1ppp/2n2n2/4p3/2B1P3/5N2/PPPP1PPP/RNBQ1RK1 w - - 0 1';

/// Below this the board stops sitting beside the signal bars and stacks over
/// them, as the mockup does at its own 980px page breakpoint.
const double _reviewBodyRowMinWidth = 320;

/// The reviewed board, rendered as a still.
class _ReviewBoard extends StatelessWidget {
  const _ReviewBoard();

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: RawBoard(
        gameState: GameState(
          receivedAt: DateTime.fromMillisecondsSinceEpoch(0),
          fen: _reviewedFen,
          isSpectator: true,
        ),
        isPreview: true,
      ),
    );
  }
}

/// The static "Game review" trust panel: a cleared verdict, the screened
/// position and three signal bars.
class _ReviewPanel extends StatelessWidget {
  const _ReviewPanel();

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.fairPlay.review;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brXl,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              GlyphBadge(
                icon: Icons.shield_outlined,
                boxSize: 34,
                iconSize: 18,
                background: Palette.yellowFill16,
                radius: const BorderRadius.all(Radius.circular(9)),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisSize: .min,
                  children: [
                    Text(t.title, style: AppText.bodyStrong),
                    Text(t.subtitle, style: AppText.captionFaint),
                  ],
                ),
              ),
              Pill(
                background: Palette.greenFill16,
                foreground: Palette.green,
                child: Text(t.status),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final signals = Column(
                crossAxisAlignment: .start,
                mainAxisSize: .min,
                children: [
                  _SignalBar(
                    label: t.engineLabel,
                    value: t.engineValue,
                    fill: .11,
                  ),
                  const SizedBox(height: 12),
                  _SignalBar(
                    label: t.timeLabel,
                    value: t.timeValue,
                    fill: .34,
                    gold: true,
                  ),
                  const SizedBox(height: 12),
                  _SignalBar(
                    label: t.behaviourLabel,
                    value: t.behaviourValue,
                    fill: .22,
                  ),
                ],
              );

              if (constraints.maxWidth < _reviewBodyRowMinWidth) {
                return Column(
                  crossAxisAlignment: .stretch,
                  mainAxisSize: .min,
                  children: [
                    const Center(
                      child: SizedBox(width: 220, child: _ReviewBoard()),
                    ),
                    const SizedBox(height: 16),
                    signals,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: .start,
                children: [
                  const SizedBox(width: 132, child: _ReviewBoard()),
                  const SizedBox(width: 16),
                  Expanded(child: signals),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: .start,
            children: [
              const Icon(Icons.check_circle, size: 15, color: Palette.green),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t.footer,
                  style: AppText.captionFaint.copyWith(height: 1.5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SignalBar extends StatelessWidget {
  const _SignalBar({
    required this._label,
    required this._value,
    required this._fill,
    this._gold = false,
  });

  final String _label;
  final String _value;
  final double _fill;
  final bool _gold;

  @override
  Widget build(BuildContext context) {
    final color = _gold ? Palette.yellow : Palette.green;

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Row(
          children: [
            Expanded(child: Text(_label, style: AppText.caption)),
            Text(_value, style: AppText.captionStrong.copyWith(color: color)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(999)),
          child: LinearProgressIndicator(
            value: _fill,
            minHeight: 6,
            backgroundColor: Palette.navy3,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}

/// The interactive Verified-Live card: flipping the switch swaps every line of
/// copy and each requirement between "on" and "off".
class _VerifiedLiveCard extends HookWidget {
  const _VerifiedLiveCard();

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.fairPlay.live;
    final isOn = useState<bool>(true);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: isOn.value
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Palette.yellowFill12, Palette.navy2],
              )
            : null,
        color: isOn.value ? null : Palette.navy2,
        borderRadius: AppRadii.brXl,
        border: Border.all(
          color: isOn.value ? Palette.lineStrong : Palette.line,
        ),
        boxShadow: isOn.value ? primaryShadow : null,
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Row(
            crossAxisAlignment: .start,
            children: [
              GlyphBadge(
                icon: Icons.videocam_outlined,
                boxSize: 42,
                iconSize: 20,
                background: Palette.yellowFill16,
                radius: const BorderRadius.all(Radius.circular(11)),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisSize: .min,
                  children: [
                    Wrap(
                      spacing: 9,
                      runSpacing: 6,
                      crossAxisAlignment: .center,
                      children: [
                        Text(
                          t.title,
                          style: AppText.bodyStrong.copyWith(fontSize: 17),
                        ),
                        Pill(child: Text(t.headline)),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(t.subtitle, style: AppText.captionFaint),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              MiniSwitch(value: isOn.value, onChanged: (v) => isOn.value = v),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            isOn.value ? t.leadOn : t.leadOff,
            style: AppText.bodyDim.copyWith(fontSize: 13.5, height: 1.6),
          ),
          const SizedBox(height: 16),
          _Requirement(
            label: t.screen,
            isOn: isOn.value,
            onLabel: t.required,
            offLabel: t.off,
          ),
          _Requirement(
            label: t.webcam,
            isOn: isOn.value,
            onLabel: t.required,
            offLabel: t.off,
          ),
          _Requirement(
            label: t.mic,
            isOn: isOn.value,
            onLabel: t.required,
            offLabel: t.off,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _LiveCamTile(
                  name: t.camYou,
                  isOn: isOn.value,
                  onLabel: t.camLive,
                  offLabel: t.off,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _LiveCamTile(
                  name: t.camOpponent,
                  isOn: isOn.value,
                  onLabel: t.camLive,
                  offLabel: t.off,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: .start,
            children: [
              Icon(
                Icons.forum_outlined,
                size: 15,
                color: isOn.value ? Palette.green : Palette.inkFaint,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isOn.value ? t.talkOn : t.talkOff,
                  style: AppText.captionFaint.copyWith(height: 1.5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Requirement extends StatelessWidget {
  const _Requirement({
    required this._label,
    required this._isOn,
    required this._onLabel,
    required this._offLabel,
  });

  final String _label;
  final bool _isOn;
  final String _onLabel;
  final String _offLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(
            _isOn ? Icons.check_circle : Icons.remove_circle_outline,
            size: 15,
            color: _isOn ? Palette.green : Palette.inkFaint,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(_label, style: AppText.caption)),
          Text(
            _isOn ? _onLabel : _offLabel,
            style: AppText.captionStrong.copyWith(
              color: _isOn ? Palette.green : Palette.inkFaint,
            ),
          ),
        ],
      ),
    );
  }
}

/// One of the two "both sides open up" camera tiles. A still, where the mockup
/// pulses the LIVE dot and animates the waveform.
///
/// That is a choice, not a constraint. This note used to claim an animation was
/// impossible here because it would keep the widget tests spinning; only
/// `pumpAndSettle` cannot survive a repeating animation, and the landing tests
/// no longer use it — see `test/support/pump_at.dart`. Animating these two is
/// simply work nobody has done yet.
class _LiveCamTile extends StatelessWidget {
  const _LiveCamTile({
    required this._name,
    required this._isOn,
    required this._onLabel,
    required this._offLabel,
  });

  final String _name;
  final bool _isOn;
  final String _onLabel;
  final String _offLabel;

  /// The waveform's bar heights, taken from the mockup.
  static const List<double> _waveHeights = [6, 12, 8, 16, 9, 13, 7];

  @override
  Widget build(BuildContext context) {
    final tint = _isOn ? Palette.yellow : Palette.inkFaint;

    return AspectRatio(
      aspectRatio: 16 / 10,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Palette.navy1,
          borderRadius: AppRadii.brMd,
          border: Border.all(color: _isOn ? Palette.lineStrong : Palette.line),
        ),
        child: CustomPaint(
          painter: _HatchPainter(
            color: _isOn ? Palette.yellowFill08 : Palette.line,
          ),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: .min,
                  children: [
                    Icon(Icons.videocam_outlined, size: 22, color: tint),
                    const SizedBox(height: 6),
                    Text(_name, style: AppText.label.copyWith(color: tint)),
                  ],
                ),
              ),
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: const BoxDecoration(
                    color: Palette.overlayBadge,
                    borderRadius: AppRadii.brSm,
                  ),
                  child: Row(
                    mainAxisSize: .min,
                    children: [
                      if (_isOn) ...[
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: Palette.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                      ] else ...[
                        const Icon(
                          Icons.videocam_off_outlined,
                          size: 10,
                          color: Palette.inkFaint,
                        ),
                        const SizedBox(width: 5),
                      ],
                      Text(
                        (_isOn ? _onLabel : _offLabel).toUpperCase(),
                        style: AppText.label.copyWith(
                          fontSize: 9.5,
                          color: _isOn ? Palette.red : Palette.inkFaint,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_isOn)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 8,
                  child: Row(
                    mainAxisAlignment: .center,
                    crossAxisAlignment: .end,
                    children: [
                      for (final height in _waveHeights)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 1),
                          child: Container(
                            width: 2.5,
                            height: height,
                            decoration: const BoxDecoration(
                              color: Palette.yellow,
                              borderRadius: BorderRadius.all(
                                Radius.circular(2),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The diagonal "no signal" hatch behind a camera tile.
class _HatchPainter extends CustomPainter {
  const _HatchPainter({required this._color});

  final Color _color;

  static const double _step = 16;
  static const double _band = 8;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _color
      ..strokeWidth = _band
      ..style = .stroke;

    final span = size.width + size.height;

    for (final offset in Iterable<double>.generate(
      (span / _step).ceil(),
      (index) => index * _step,
    )) {
      canvas.drawLine(
        Offset(offset - size.height, size.height),
        Offset(offset, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_HatchPainter oldDelegate) => oldDelegate._color != _color;
}
