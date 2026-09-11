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
class GoldButton extends StatelessWidget {
  const GoldButton({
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

class _PressableButton extends StatefulWidget {
  const _PressableButton({
    required this._onPressed,
    required this._child,
    required this._decoration,
    required this._padding,
    required this._textStyle,
    required this._iconColor,
    this._expand = false,
  });

  final VoidCallback? _onPressed;
  final Widget _child;
  final BoxDecoration _decoration;
  final EdgeInsets _padding;
  final TextStyle _textStyle;
  final Color _iconColor;
  final bool _expand;

  @override
  State<_PressableButton> createState() => _PressableButtonState();
}

class _PressableButtonState extends State<_PressableButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget._onPressed != null;

    final content = AnimatedScale(
      scale: _down ? .99 : 1,
      duration: const Duration(milliseconds: 120),
      child: Container(
        padding: widget._padding,
        decoration: widget._decoration,
        child: DefaultTextStyle.merge(
          style: widget._textStyle,
          textAlign: TextAlign.center,
          child: IconTheme.merge(
            data: IconThemeData(color: widget._iconColor, size: 16),
            child: widget._child,
          ),
        ),
      ),
    );

    return Opacity(
      opacity: enabled ? 1 : .45,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTapCancel: enabled ? () => setState(() => _down = false) : null,
        onTap: widget._onPressed,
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
  });

  final Widget _child;
  final EdgeInsetsGeometry? _padding;
  final Color? _color;
  final BorderRadius _radius;
  final bool _clip;

  @override
  Widget build(BuildContext context) {
    final ui = UiKitTheme.of(context);

    return Container(
      padding: _padding,
      clipBehavior: _clip ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        color: _color ?? ui.surface,
        borderRadius: _radius,
        border: Border.all(color: ui.line),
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
        child: Row(
          mainAxisSize: .min,
          children: [
            if (_icon case final icon?) ...[icon, const SizedBox(width: 6)],
            Text(
              _label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: _selected ? ui.primary : ui.inkDim,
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
