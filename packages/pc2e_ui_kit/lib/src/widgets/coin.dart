import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pc2e_ui_kit/src/ui_kit_theme.dart';

/// The USDT/USDC coin glyph, rendered from its SVG path. Defaults to the
/// theme's primary colour when no [color] is given.
class Coin extends StatelessWidget {
  const Coin({super.key, this._size = 14, this._color});

  final double _size;
  final Color? _color;

  static const String _path =
      'M9.311 17.445h1.79v-1.282c.854-.154 1.587-.488 2.2-1.001.615-.513.922-1.274.922-2.283 0-.718-.205-1.377-.614-1.976-.41-.598-1.228-1.12-2.456-1.565-1.023-.342-1.731-.641-2.123-.897-.392-.257-.588-.608-.588-1.052 0-.445.157-.796.473-1.052.315-.257.772-.385 1.368-.385.546 0 .973.133 1.279.398.307.265.529.594.666.987l1.637-.667c-.188-.598-.533-1.12-1.036-1.565-.503-.444-1.062-.692-1.676-.744V3.079H9.363v1.282c-.853.189-1.518.565-1.996 1.129-.477.565-.716 1.197-.716 1.899 0 .804.234 1.453.703 1.949.469.496 1.207.924 2.213 1.283 1.075.394 1.821.744 2.239 1.052.417.308.626.71.626 1.206 0 .564-.2.979-.601 1.244-.401.265-.882.398-1.445.398-.563 0-1.062-.176-1.497-.526-.435-.351-.754-.877-.959-1.578l-1.688.667c.238.821.609 1.484 1.112 1.988.504.505 1.156.851 1.957 1.039v1.334zM10.232 20.524c-1.415 0-2.745-.269-3.99-.808-1.245-.539-2.328-1.27-3.249-2.194-.921-.923-1.65-2.009-2.187-3.258C.269 13.016 0 11.682 0 10.262S.269 7.508.806 6.26c.537-1.249 1.266-2.335 2.187-3.258.921-.924 2.004-1.655 3.249-2.194C7.487.269 8.817 0 10.232 0s2.745.269 3.99.808c1.245.539 2.328 1.27 3.249 2.194.921.923 1.65 2.009 2.187 3.258.537 1.248.806 2.582.806 4.002s-.269 2.754-.806 4.002c-.537 1.249-1.266 2.335-2.187 3.258-.921.924-2.004 1.655-3.249 2.194-1.245.539-2.575.808-3.99.808zm0-2.052c2.286 0 4.221-.796 5.807-2.386 1.586-1.591 2.379-3.532 2.379-5.824s-.793-4.233-2.379-5.824C14.453 2.848 12.518 2.052 10.232 2.052S6.011 2.848 4.425 4.438C2.839 6.029 2.046 7.97 2.046 10.262s.793 4.233 2.379 5.824c1.586 1.59 3.521 2.386 5.807 2.386z';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '<svg viewBox="0 0 20.465 20.524" xmlns="http://www.w3.org/2000/svg">'
      '<path fill-rule="nonzero" d="$_path"/></svg>',
      width: _size,
      height: _size,
      colorFilter: ColorFilter.mode(
        _color ?? UiKitTheme.of(context).primary,
        BlendMode.srcIn,
      ),
    );
  }
}

/// The weight an amount carries beside the mark when the caller names none.
///
/// A named constant rather than an inline `TextStyle`: this package is
/// app-agnostic and cannot reach the app's `AppText` tokens, so its own tokens
/// are where a default belongs.
const coinAmountStyle = TextStyle(fontWeight: FontWeight.w800);

/// Inline `coin + amount` pair.
class CoinAmount extends StatelessWidget {
  const CoinAmount({
    super.key,
    required this._amount,
    this._size = 14,
    this._color,
    this._style,
  });

  final String _amount;
  final double _size;
  final Color? _color;
  final TextStyle? _style;

  @override
  Widget build(BuildContext context) {
    final c = _color ?? UiKitTheme.of(context).primary;

    return Row(
      mainAxisSize: .min,
      children: [
        Coin(size: _size, color: c),
        const SizedBox(width: 5),
        // The mark is fixed and the amount is not, so the amount is the half
        // that yields. Rigid, this pair overflowed wherever a long figure met a
        // tight box — a stats tile on a small phone, a puzzles card.
        Flexible(
          child: Text(
            _amount,
            overflow: .ellipsis,
            style: (_style ?? coinAmountStyle).copyWith(
              color: _style?.color ?? c,
            ),
          ),
        ),
      ],
    );
  }
}
