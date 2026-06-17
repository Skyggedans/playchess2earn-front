import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// `seg` — the gold Show/Hide segmented switch.
class ShowHideSegment extends StatelessWidget {
  const ShowHideSegment({super.key, required this.showVideo, this.onChanged});

  final ValueChanged<bool>? onChanged;
  final bool showVideo;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.videoPanel;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Palette.navy1,
        border: Border.all(color: Palette.line),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              icon: Icons.visibility_outlined,
              label: l10n.show,
              selected: showVideo,
              onTap: onChanged == null ? null : () => onChanged!(true),
            ),
          ),
          Expanded(
            child: _SegmentButton(
              icon: Icons.visibility_off_outlined,
              label: l10n.hide,
              selected: !showVideo,
              onTap: onChanged == null ? null : () => onChanged!(false),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this._icon,
    required this._label,
    required this._selected,
    this._onTap,
  });

  final IconData _icon;
  final String _label;
  final VoidCallback? _onTap;
  final bool _selected;

  @override
  Widget build(BuildContext context) {
    final foreground = _selected ? Palette.onPrimary : Palette.inkDim;

    return Material(
      color: _selected ? Palette.yellow : Colors.transparent,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: _onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: .center,
            spacing: 6,
            children: [
              Icon(_icon, size: 14, color: foreground),
              Text(
                _label,
                style: AppText.status.copyWith(
                  fontWeight: FontWeight.w800,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
