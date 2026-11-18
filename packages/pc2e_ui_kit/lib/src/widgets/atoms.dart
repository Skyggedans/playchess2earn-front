import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/src/ui_kit_theme.dart';

const BorderRadius _brSm = BorderRadius.all(Radius.circular(9));
const BorderRadius _brMd = BorderRadius.all(Radius.circular(12));
const BorderRadius _brXl = BorderRadius.all(Radius.circular(20));

/// A small rounded primary-fill chip.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this._child,
    this._background,
    this._foreground,
    this._padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
  });

  final Widget _child;
  final Color? _background;
  final Color? _foreground;
  final EdgeInsetsGeometry _padding;

  @override
  Widget build(BuildContext context) {
    final ui = UiKitTheme.of(context);
    final fg = _foreground ?? ui.primary;

    return Container(
      padding: _padding,
      decoration: BoxDecoration(
        color: _background ?? ui.primaryFill(),
        borderRadius: const BorderRadius.all(Radius.circular(999)),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: fg),
        child: IconTheme.merge(
          data: IconThemeData(color: fg, size: 12),
          child: _child,
        ),
      ),
    );
  }
}

/// Primary gradient action.
///
/// [isBusy] is the state between a tap and its answer: the label gives way to
/// a small spinner in the same box, so the button neither dims nor resizes.
class GoldButton extends StatelessWidget {
  const GoldButton({
    super.key,
    required this._onPressed,
    required this._child,
    this._padding = const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
    this._expand = false,
    this._isBusy = false,
  });

  final VoidCallback? _onPressed;
  final Widget _child;
  final EdgeInsets _padding;
  final bool _expand;
  final bool _isBusy;

  @override
  Widget build(BuildContext context) {
    final ui = UiKitTheme.of(context);

    return _PressableButton(
      onPressed: _onPressed,
      expand: _expand,
      isBusy: _isBusy,
      decoration: BoxDecoration(
        gradient: ui.primaryGradient,
        borderRadius: _brMd,
        boxShadow: ui.primaryShadow,
      ),
      padding: _padding,
      textStyle: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: ui.onPrimary,
      ),
      iconColor: ui.onPrimary,
      child: _child,
    );
  }
}

/// Raised neutral action.
class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this._onPressed,
    required this._child,
    this._padding = const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
    this._expand = false,
  });

  final VoidCallback? _onPressed;
  final Widget _child;
  final EdgeInsets _padding;
  final bool _expand;

  @override
  Widget build(BuildContext context) {
    final ui = UiKitTheme.of(context);

    return _PressableButton(
      onPressed: _onPressed,
      expand: _expand,
      decoration: BoxDecoration(
        color: ui.surfaceRaised,
        borderRadius: _brMd,
        border: Border.all(color: ui.line),
      ),
      padding: _padding,
      textStyle: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: ui.ink,
      ),
      iconColor: ui.ink,
      child: _child,
    );
  }
}

/// Secondary (blue) gradient action.
class BlueButton extends StatelessWidget {
  const BlueButton({
    super.key,
    required this._onPressed,
    required this._child,
    this._expand = false,
  });

  final VoidCallback? _onPressed;
  final Widget _child;
  final bool _expand;

  @override
  Widget build(BuildContext context) {
    final ui = UiKitTheme.of(context);

    return _PressableButton(
      onPressed: _onPressed,
      expand: _expand,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        gradient: ui.secondaryGradient,
        borderRadius: _brMd,
      ),
      textStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: Color(0xFFFFFFFF),
      ),
      iconColor: const Color(0xFFFFFFFF),
      child: _child,
    );
  }
}

/// A gradient action the caller colours entirely.
///
/// For the buttons whose fill grades a value rather than naming a role — the
/// puzzle hub's Join, green for a small stake and pink-violet for a large one.
/// The kit knows no palette, so the run and the ink on it are parameters; the
/// text is the compact 13/800 of [BlueButton], and there is no shadow, because
/// a row of these is a rail, not a hero. [minHeight] is the design's floor for
/// a tap target that a one-line label would otherwise fall short of.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this._onPressed,
    required this._child,
    required this._gradient,
    required this._foreground,
    this._minHeight,
    this._isExpanded = false,
  });

  final VoidCallback? _onPressed;
  final Widget _child;
  final LinearGradient _gradient;
  final Color _foreground;
  final double? _minHeight;
  final bool _isExpanded;

  @override
  Widget build(BuildContext context) {
    return _PressableButton(
      onPressed: _onPressed,
      expand: _isExpanded,
      minHeight: _minHeight,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(gradient: _gradient, borderRadius: _brMd),
      textStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: _foreground,
      ),
      iconColor: _foreground,
      child: _child,
    );
  }
}

class _PressableButton extends StatefulWidget {
  const _PressableButton({
    required this._onPressed,
    required this._child,
    required this._decoration,
    required this._padding,
    required this._textStyle,
    required this._iconColor,
    this._minHeight,
    this._expand = false,
    this._isBusy = false,
  });

  final VoidCallback? _onPressed;
  final Widget _child;
  final BoxDecoration _decoration;
  final EdgeInsets _padding;
  final TextStyle _textStyle;
  final Color _iconColor;

  /// A floor on the painted box. When set, the label is centred inside it and
  /// the box still hugs the label's width unless [_expand] says otherwise.
  final double? _minHeight;
  final bool _expand;

  /// Working on the last tap: taps are ignored, but the button keeps its full
  /// strength, because a request in flight is not a disabled action.
  final bool _isBusy;

  @override
  State<_PressableButton> createState() => _PressableButtonState();
}

class _PressableButtonState extends State<_PressableButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final isBusy = widget._isBusy;
    final enabled = widget._onPressed != null && !isBusy;
    final minHeight = widget._minHeight;

    final label = DefaultTextStyle.merge(
      style: widget._textStyle,
      textAlign: TextAlign.center,
      child: IconTheme.merge(
        data: IconThemeData(color: widget._iconColor, size: 16),
        // While busy the label stays laid out but unpainted, so the button
        // keeps the size it had, and the spinner sits in its centre.
        child: isBusy
            ? Stack(
                alignment: .center,
                children: [
                  Opacity(opacity: 0, child: widget._child),
                  SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: widget._iconColor,
                    ),
                  ),
                ],
              )
            : widget._child,
      ),
    );

    final content = AnimatedScale(
      scale: _down ? .99 : 1,
      duration: const Duration(milliseconds: 120),
      child: Container(
        padding: widget._padding,
        decoration: widget._decoration,
        constraints: minHeight == null
            ? null
            : BoxConstraints(minHeight: minHeight),
        // Always an Align, so the child keeps its own size: an expanded button
        // otherwise hands it the whole width, and a square spinner is painted
        // as a flat ellipse across the button (EG-758). The width factor keeps
        // a non-expanding button as wide as its label; the height factor does
        // the same for its height unless a floor has to centre the label.
        child: Align(
          widthFactor: 1,
          heightFactor: minHeight == null ? 1 : null,
          child: label,
        ),
      ),
    );

    return Opacity(
      opacity: enabled || isBusy ? 1 : .45,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTapCancel: enabled ? () => setState(() => _down = false) : null,
        onTap: enabled ? widget._onPressed : null,
        child: widget._expand
            ? SizedBox(width: double.infinity, child: content)
            : content,
      ),
    );
  }
}

/// The standard raised card container.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this._child,
    this._padding,
    this._color,
    this._radius = _brXl,
    this._clip = false,
    this._borderColor,
  });

  final Widget _child;
  final EdgeInsetsGeometry? _padding;
  final Color? _color;
  final BorderRadius _radius;
  final bool _clip;

  /// The hairline's colour; the theme's line when null.
  final Color? _borderColor;

  @override
  Widget build(BuildContext context) {
    final ui = UiKitTheme.of(context);

    return Container(
      padding: _padding,
      clipBehavior: _clip ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        color: _color ?? ui.surface,
        borderRadius: _radius,
        border: Border.all(color: _borderColor ?? ui.line),
      ),
      child: _child,
    );
  }
}

/// A pill-shaped filter chip.
class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this._label,
    required this._selected,
    required this._onTap,
    this._icon,
  });

  final String _label;
  final bool _selected;
  final VoidCallback _onTap;

  /// Leading glyph, already sized and tinted by the caller — the marks a chip
  /// stands for are as often an SVG (a chess variant) as an icon-font entry.
  final Widget? _icon;

  @override
  Widget build(BuildContext context) {
    final ui = UiKitTheme.of(context);

    return GestureDetector(
      onTap: _onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: _selected ? ui.primaryFill() : ui.surfaceRaised,
          borderRadius: _brSm,
          border: Border.all(color: _selected ? ui.lineStrong : ui.line),
        ),
        // Centred and flexible so the chip survives a caller that gives it a
        // width of its own — a row of chips sharing the space in equal parts
        // hands each one a box that may be narrower than its label, and a
        // label that cannot shrink takes the chip off the edge instead.
        child: Row(
          mainAxisSize: .min,
          mainAxisAlignment: .center,
          children: [
            if (_icon case final icon?) ...[icon, const SizedBox(width: 6)],
            Flexible(
              child: Text(
                _label,
                maxLines: 1,
                overflow: .ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: _selected ? ui.primary : ui.inkDim,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A square primary-tinted glyph badge.
///
/// Takes an [IconData] and sizes and tints it, or — for the marks the icon font
/// has no glyph for, such as a chess variant — a ready-made [Widget], which is
/// then responsible for its own size and colour.
class GlyphBadge extends StatelessWidget {
  const GlyphBadge({
    super.key,
    this._icon,
    this._glyph,
    this._boxSize = 38,
    this._iconSize = 19,
    this._background,
    this._foreground,
    this._radius = _brMd,
  }) : assert(
         _icon != null || _glyph != null,
         'GlyphBadge needs either an icon or a glyph',
       );

  final IconData? _icon;
  final Widget? _glyph;
  final double _boxSize;
  final double _iconSize;
  final Color? _background;
  final Color? _foreground;
  final BorderRadius _radius;

  @override
  Widget build(BuildContext context) {
    final ui = UiKitTheme.of(context);

    return Container(
      width: _boxSize,
      height: _boxSize,
      decoration: BoxDecoration(
        color: _background ?? ui.primaryFill(.14),
        borderRadius: _radius,
      ),
      child:
          _glyph ??
          Icon(_icon, size: _iconSize, color: _foreground ?? ui.primary),
    );
  }
}
