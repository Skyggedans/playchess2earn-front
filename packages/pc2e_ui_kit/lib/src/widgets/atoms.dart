import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/src/ui_kit_theme.dart';

const BorderRadius _brSm = BorderRadius.all(Radius.circular(9));
const BorderRadius _brMd = BorderRadius.all(Radius.circular(12));
const BorderRadius _brXl = BorderRadius.all(Radius.circular(20));

/// A small rounded primary-fill chip.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.child,
    this.background,
    this.foreground,
  });

  final Widget child;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final ui = UiKitTheme.of(context);
    final fg = foreground ?? ui.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background ?? ui.primaryFill(),
        borderRadius: const BorderRadius.all(Radius.circular(999)),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: fg),
        child: IconTheme.merge(
          data: IconThemeData(color: fg, size: 12),
          child: child,
        ),
      ),
    );
  }
}

/// Primary gradient action.
class GoldButton extends StatelessWidget {
  const GoldButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
    this.expand = false,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final EdgeInsets padding;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final ui = UiKitTheme.of(context);

    return _PressableButton(
      onPressed: onPressed,
      expand: expand,
      decoration: BoxDecoration(
        gradient: ui.primaryGradient,
        borderRadius: _brMd,
        boxShadow: ui.primaryShadow,
      ),
      padding: padding,
      textStyle: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: ui.onPrimary,
      ),
      iconColor: ui.onPrimary,
      child: child,
    );
  }
}

/// Raised neutral action.
class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
    this.expand = false,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final EdgeInsets padding;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final ui = UiKitTheme.of(context);

    return _PressableButton(
      onPressed: onPressed,
      expand: expand,
      decoration: BoxDecoration(
        color: ui.surfaceRaised,
        borderRadius: _brMd,
        border: Border.all(color: ui.line),
      ),
      padding: padding,
      textStyle: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: ui.ink,
      ),
      iconColor: ui.ink,
      child: child,
    );
  }
}

/// Secondary (blue) gradient action.
class BlueButton extends StatelessWidget {
  const BlueButton({super.key, required this.onPressed, required this.child});

  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ui = UiKitTheme.of(context);

    return _PressableButton(
      onPressed: onPressed,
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
      child: child,
    );
  }
}

class _PressableButton extends StatefulWidget {
  const _PressableButton({
    required this.onPressed,
    required this.child,
    required this.decoration,
    required this.padding,
    required this.textStyle,
    required this.iconColor,
    this.expand = false,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final BoxDecoration decoration;
  final EdgeInsets padding;
  final TextStyle textStyle;
  final Color iconColor;
  final bool expand;

  @override
  State<_PressableButton> createState() => _PressableButtonState();
}

class _PressableButtonState extends State<_PressableButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;

    final content = AnimatedScale(
      scale: _down ? .99 : 1,
      duration: const Duration(milliseconds: 120),
      child: Container(
        padding: widget.padding,
        decoration: widget.decoration,
        child: DefaultTextStyle.merge(
          style: widget.textStyle,
          textAlign: TextAlign.center,
          child: IconTheme.merge(
            data: IconThemeData(color: widget.iconColor, size: 16),
            child: widget.child,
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
        onTap: widget.onPressed,
        child: widget.expand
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
    required this.child,
    this.padding,
    this.color,
    this.radius = _brXl,
    this.clip = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final BorderRadius radius;
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final ui = UiKitTheme.of(context);

    return Container(
      padding: padding,
      clipBehavior: clip ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        color: color ?? ui.surface,
        borderRadius: radius,
        border: Border.all(color: ui.line),
      ),
      child: child,
    );
  }
}

/// A pill-shaped filter chip.
class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final ui = UiKitTheme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? ui.primaryFill() : ui.surfaceRaised,
          borderRadius: _brSm,
          border: Border.all(color: selected ? ui.lineStrong : ui.line),
        ),
        child: Row(
          mainAxisSize: .min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: ui.primary),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: selected ? ui.primary : ui.inkDim,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A square primary-tinted glyph badge.
class GlyphBadge extends StatelessWidget {
  const GlyphBadge({
    super.key,
    required this.icon,
    this.boxSize = 38,
    this.iconSize = 19,
    this.background,
    this.foreground,
    this.radius = _brMd,
  });

  final IconData icon;
  final double boxSize;
  final double iconSize;
  final Color? background;
  final Color? foreground;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    final ui = UiKitTheme.of(context);

    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        color: background ?? ui.primaryFill(.14),
        borderRadius: radius,
      ),
      child: Icon(icon, size: iconSize, color: foreground ?? ui.primary),
    );
  }
}
