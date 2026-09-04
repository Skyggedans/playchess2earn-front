import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// One destination in [SectionNav].
class SectionNavItem {
  const SectionNavItem({required this.label, required this.anchor, this.count});

  final String label;

  /// The key on the section's own widget — how the nav finds where to scroll.
  final GlobalKey anchor;

  /// Shown beside the label when the section has a size worth naming.
  final int? count;
}

/// A sticky strip of section links that knows which section you are looking at.
///
/// The mockup's scroll-spy: the active entry is the last section whose top has
/// passed the reading line, so scrolling marks your place without a tap. A
/// tournament page is long — standings, boards, entry conditions, the organizer
/// panel — and until now it offered no way to skip between them.
class SectionNav extends HookWidget {
  const SectionNav({
    super.key,
    required this._items,
    required this._controller,
    this._trailing,
  });

  final List<SectionNavItem> _items;
  final ScrollController _controller;

  /// The right-hand slot — the mockup puts the entry-conditions pill there.
  final Widget? _trailing;

  /// Where the "you are here" line sits. A section counts as current once its
  /// top has risen above this, which is a little below the sticky strip itself
  /// so the heading is actually on screen when it lights up.
  static const double _readingLine = 180;

  /// Scrolling lands the section under the strip rather than beneath it.
  static const double _landingOffset = 140;

  @override
  Widget build(BuildContext context) {
    final active = useState(0);

    useEffect(() {
      void onScroll() {
        var current = 0;

        for (final (index, item) in _items.indexed) {
          final box = item.anchor.currentContext?.findRenderObject();

          if (box is! RenderBox || !box.attached) continue;

          if (box.localToGlobal(Offset.zero).dy < _readingLine) {
            current = index;
          }
        }

        if (current != active.value) active.value = current;
      }

      _controller.addListener(onScroll);

      return () => _controller.removeListener(onScroll);
    }, [_controller, _items]);

    return ColoredBox(
      color: Palette.navy1,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: .horizontal,
                child: Row(
                  children: [
                    for (final (index, item) in _items.indexed)
                      _NavButton(
                        item: item,
                        isActive: index == active.value,
                        onTap: () => scrollTo(item.anchor),
                      ),
                  ],
                ),
              ),
            ),
            // A plain `Spacer` here is flex 1 against the strip's own flex 1,
            // which caps the items at half the row and clipped the last one's
            // count the moment the slot was finally used. The strip takes what
            // it needs; the gap takes what is left.
            if (_trailing != null) ...[const SizedBox(width: 16), _trailing],
          ],
        ),
      ),
    );
  }

  /// Brings [anchor] to just under the strip.
  void scrollTo(GlobalKey anchor) => scrollToAnchor(_controller, anchor);

  /// The same, for anything holding the controller and the key but not the nav
  /// — the finished tournament's "View full results" button, which used to be
  /// wired to an empty handler.
  static void scrollToAnchor(ScrollController controller, GlobalKey anchor) {
    final box = anchor.currentContext?.findRenderObject();

    if (box is! RenderBox || !box.attached || !controller.hasClients) return;

    final target =
        controller.offset + box.localToGlobal(Offset.zero).dy - _landingOffset;

    controller.animateTo(
      target.clamp(0, controller.position.maxScrollExtent),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this._item,
    required this._isActive,
    required this._onTap,
  });

  final SectionNavItem _item;
  final bool _isActive;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: _onTap,
      child: Row(
        mainAxisSize: .min,
        children: [
          Text(
            _item.label,
            style: AppText.captionStrong.copyWith(
              color: _isActive ? Palette.ink : Palette.inkDim,
            ),
          ),
          if (_item.count != null) ...[
            const SizedBox(width: 6),
            Pill(child: Text('${_item.count}')),
          ],
        ],
      ),
    );
  }
}
