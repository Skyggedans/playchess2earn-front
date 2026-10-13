import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The shared frame of the bar's media notes: a top rule, a crossed eye, a
/// strong first line and a quieter second one.
class MediaNoteFrame extends StatelessWidget {
  const MediaNoteFrame({
    super.key,
    required this.iconColor,
    required this.title,
    required this.detail,
  });

  final Color iconColor;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Palette.line)),
      ),
      child: Row(
        crossAxisAlignment: .start,
        spacing: 8,
        children: [
          Icon(Icons.visibility_off_outlined, size: 15, color: iconColor),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(title, style: AppText.captionStrong),
                Text(
                  detail,
                  style: AppText.caption.copyWith(color: Palette.inkDim),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
