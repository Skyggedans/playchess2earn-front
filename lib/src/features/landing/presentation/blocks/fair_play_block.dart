import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/landing_bits.dart';

/// "How fair play is enforced." The anchor of the `#fair` jump link: the
/// enforcement points on the left, a game-review panel and the interactive
/// Verified-Live toggle on the right.
class FairPlayBlock extends StatelessWidget {
  const FairPlayBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.fairPlay;

    final left = _FairPoints(
      titles: t.pointTitles,
      bodies: t.pointBodies,
      optionalLabel: t.optional,
      note: t.note,
      policyLink: t.policyLink,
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

class _FairPoints extends StatelessWidget {
  const _FairPoints({
    required this._titles,
    required this._bodies,
    required this._optionalLabel,
    required this._note,
    required this._policyLink,
  });

  final List<String> _titles;
  final List<String> _bodies;
  final String _optionalLabel;
  final String _note;
  final String _policyLink;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        for (final (index, title) in _titles.indexed)
          _FairPoint(
            title: title,
            body: _bodies[index],
            optionalLabel: index == 1 ? _optionalLabel : null,
            hasDivider: index < _titles.length - 1,
          ),
        const SizedBox(height: 20),
        _FairNote(text: _note, policyLink: _policyLink),
      ],
    );
  }
}

class _FairPoint extends StatelessWidget {
  const _FairPoint({
    required this._title,
    required this._body,
    required this._optionalLabel,
    required this._hasDivider,
  });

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
            icon: Icons.verified_user_outlined,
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
  const _FairNote({required this._text, required this._policyLink});

  final String _text;
  final String _policyLink;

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
                const SizedBox(height: 8),
                Text(
                  '$_policyLink →',
                  style: AppText.captionStrong.copyWith(color: Palette.yellow),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The static "Game review" trust panel: a cleared verdict and three signal
/// bars from a screened game.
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
              const Icon(
                Icons.shield_outlined,
                size: 18,
                color: Palette.yellow,
              ),
              const SizedBox(width: 10),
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
          _SignalBar(label: t.engineLabel, value: t.engineValue, fill: .11),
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
            children: [
              const Icon(
                Icons.videocam_outlined,
                size: 18,
                color: Palette.yellow,
              ),
              const SizedBox(width: 10),
              Text(t.title, style: AppText.bodyStrong),
              const SizedBox(width: 8),
              Pill(child: Text(t.headline)),
              const Spacer(),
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
