import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The app's toast — the mockup's `.hp-toast` (`design/homepage.css:590-594`).
///
/// The card itself is `snackBarTheme` in `dark_theme.dart`, so every plain
/// `showSnackBar` in the app already looks right. What this adds is the glyph
/// tile the mockup puts beside a confirmation, and one duration for all of them.
///
/// Constructed from a context rather than taking one per call because the
/// messenger belongs to the app shell and outlives the page: a caller that
/// navigates and *then* confirms — creating a game does exactly that — can hold
/// an [AppSnack] across the route swap, where a [BuildContext] would already be
/// dead.
class AppSnack {
  const AppSnack._(this._messenger);

  factory AppSnack.of(BuildContext context) =>
      AppSnack._(ScaffoldMessenger.of(context));

  /// `setTimeout(…, 3200)` in `design/home.jsx:33`.
  static const _duration = Duration(milliseconds: 3200);

  final ScaffoldMessengerState _messenger;

  /// Something worked — a green check beside the message.
  void confirm(String message) => _show(
    message,
    icon: Icons.check_rounded,
    accent: Palette.green,
    fill: Palette.greenFill20,
  );

  /// Something failed. The mockup never drew this twin, but a bare sentence in
  /// the same card as a success reads as one; `SavedToast` splits them the same
  /// way.
  void error(String message) => _show(
    message,
    icon: Icons.error_outline_rounded,
    accent: Palette.red,
    fill: Palette.redFill16,
  );

  void _show(
    String message, {
    required IconData icon,
    required Color accent,
    required Color fill,
  }) => _messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: _duration,
        content: Row(
          mainAxisSize: .min,
          children: [
            _GlyphTile(icon: icon, accent: accent, fill: fill),
            const SizedBox(width: 12),
            Flexible(child: Text(message)),
          ],
        ),
      ),
    );
}

/// The 30×30 tinted square that heads the toast (`.hp-toast .tic`).
class _GlyphTile extends StatelessWidget {
  const _GlyphTile({
    required this._icon,
    required this._accent,
    required this._fill,
  });

  final IconData _icon;
  final Color _accent;
  final Color _fill;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(color: _fill, borderRadius: AppRadii.brSm),
      child: Icon(_icon, size: 17, color: _accent),
    );
  }
}
