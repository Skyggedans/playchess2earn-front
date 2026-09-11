import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/hub_frame.dart';

/// The head of a hub panel: what it is, and the quiet line the mockup pins to
/// the right of it.
///
/// `justify-content: space-between` in the mockup, which on a phone is a promise
/// the strings have to keep. The subtitle takes what it needs and the title
/// takes the rest, so a longer translation truncates instead of running off the
/// edge — three panels were each one long word away from that.
///
/// `.panel-head { margin-bottom: 16px }` is the head's own, so the room under
/// it is drawn here rather than by each of the three panels — two of which
/// had drifted to 14.
class PanelHead extends StatelessWidget {
  const PanelHead({super.key, required this._title, required this._subtitle});

  final String _title;
  final String _subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      // `align-items: baseline`: a 16px lede bottom-aligned against a 19px
      // title sits under its baseline, not on it.
      child: Row(
        crossAxisAlignment: .baseline,
        textBaseline: .alphabetic,
        children: [
          Expanded(
            child: Text(
              _title,
              style: HubFrame.panelTitle(context),
              maxLines: 1,
              overflow: .ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          // `.muted` with no size of its own: the lede inherits the body's
          // 16, the same dim ink — a caption would read as a footnote.
          Text(_subtitle, style: AppText.bodyDim.copyWith(fontSize: 16)),
        ],
      ),
    );
  }
}
