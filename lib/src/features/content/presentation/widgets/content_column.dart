import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/home/integration/widgets.dart';

/// The one narrow, scrolling column every content page reads in — the fair
/// play explainer's frame, so the public reading pages are one family.
///
/// The site footer closes the scroll, full-bleed below the column (EG-839).
class ContentColumn extends StatelessWidget {
  const ContentColumn({super.key, required this._children});

  /// The column cap. Read, not scanned, as on the fair-play page.
  static const double maxWidth = 760;

  final List<Widget> _children;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            PageContent(
              top: 28,
              maxWidth: maxWidth,
              child: Column(crossAxisAlignment: .stretch, children: _children),
            ),
            const SiteFooter(),
          ],
        ),
      ),
    );
  }
}

/// A content page's head: a gold glyph in a ring over the title and a lede.
class ContentMasthead extends StatelessWidget {
  const ContentMasthead({
    super.key,
    required this._icon,
    required this._title,
    required this._lede,
  });

  final IconData _icon;
  final String _title;
  final String _lede;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 74,
          height: 74,
          alignment: .center,
          decoration: BoxDecoration(
            color: Palette.yellowFill12,
            shape: .circle,
            border: Border.all(color: Palette.lineStrong),
          ),
          child: Icon(_icon, size: 32, color: Palette.yellow),
        ),
        const SizedBox(height: 18),
        Text(
          _title,
          textAlign: .center,
          style: AppText.display.copyWith(fontSize: 34),
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: Text(
            _lede,
            textAlign: .center,
            style: AppText.bodyDim.copyWith(fontSize: 14.5, height: 1.6),
          ),
        ),
      ],
    );
  }
}

/// A paragraph of reading copy, in the caption tone the fair-play cards use.
class ContentParagraph extends StatelessWidget {
  const ContentParagraph(this._text, {super.key});

  final String _text;

  @override
  Widget build(BuildContext context) {
    return Text(
      _text,
      style: AppText.caption.copyWith(fontSize: 13.5, height: 1.6),
    );
  }
}
