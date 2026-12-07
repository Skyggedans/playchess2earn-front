import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The Kickstarter backer badge (EG-877), drawn beside a player's name the way
/// [TitleBadge] is: a small blue pill with the tier's icon, its label on hover
/// and to a screen reader. [_icon] is the key the admin set for the tier.
class BackerBadge extends StatelessWidget {
  const BackerBadge({
    super.key,
    required this._label,
    this._icon,
    this._isLabelled = false,
  });

  final String _label;
  final String? _icon;

  /// Whether the label is written out, as on a profile, or only the icon.
  final bool _isLabelled;

  static IconData iconFor(String? key) => switch (key) {
    'star' => Icons.star_rounded,
    'crown' => Icons.workspace_premium,
    'heart' => Icons.favorite_rounded,
    'club' => Icons.groups_rounded,
    'bird' => Icons.flutter_dash,
    'knight' => Icons.extension,
    _ => Icons.rocket_launch_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: _label,
      child: Semantics(
        label: _label,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: const BoxDecoration(
            color: Palette.blue,
            borderRadius: BorderRadius.all(Radius.circular(5)),
          ),
          child: Row(
            mainAxisSize: .min,
            spacing: 4,
            children: [
              Icon(iconFor(_icon), size: 12, color: Palette.ink),
              if (_isLabelled)
                Text(_label, style: AppText.label.copyWith(color: Palette.ink)),
            ],
          ),
        ),
      ),
    );
  }
}
