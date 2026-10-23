import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The app's toast — the mockup's `.hp-toast` (`design/homepage.css:590-595`).
///
/// It draws its own [AppSnackCard] inside a transparent snack bar rather than
/// taking the `snackBarTheme` card in `dark_theme.dart`: that one is a Material
/// snack bar, which runs the width of the window and leaves the sentence at the
/// bottom-left corner. The mockup's toast is a card the width of its own
/// sentence, centred. The theme still dresses every plain `showSnackBar`
/// elsewhere in the app, and still decides how far off the bottom this floats.
///
/// Constructed from a context rather than taking one per call because the
/// messenger belongs to the app shell and outlives the page: a toast raised on
/// the way out of a page survives the route swap, where a [BuildContext] would
/// already be dead.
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
        // The snack bar is only the slot the card floats in: it keeps the
        // theme's 26px off the bottom and gives up everything it would
        // otherwise paint, so what is seen is the card and nothing else.
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        content: Center(
          child: AppSnackCard(
            message: message,
            icon: icon,
            accent: accent,
            fill: fill,
          ),
        ),
      ),
    );
}

/// The toast card itself (`.hp-toast`): the glyph tile, then the sentence, in a
/// bordered surface that is as wide as the two of them and no wider.
class AppSnackCard extends StatelessWidget {
  const AppSnackCard({
    super.key,
    required this._message,
    required this._icon,
    required this._accent,
    required this._fill,
  });

  final String _message;
  final IconData _icon;
  final Color _accent;
  final Color _fill;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.lineStrong),
        boxShadow: surfaceShadow,
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          _GlyphTile(icon: _icon, accent: _accent, fill: _fill),
          const SizedBox(width: 12),
          Flexible(child: Text(_message)),
        ],
      ),
    );
  }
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
