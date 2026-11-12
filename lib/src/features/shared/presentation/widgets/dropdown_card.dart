import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// Chrome for the header dropdown menus: a dark rounded card dropped 10px
/// below its trigger, with an optional title row (`Notifications`, `My games`)
/// and a trailing action or counter.
///
/// The card passes whatever height it is given straight through to [child], so
/// a `Flexible` or a scroll view inside the child is capped by the window the
/// way its author meant it to be (EG-666).
class DropdownCard extends StatelessWidget {
  const DropdownCard({
    super.key,
    required this.width,
    this.title,
    this.trailing,
    required this.child,
  });

  final double width;
  final String? title;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SizedBox(
        width: width,
        child: Material(
          color: Palette.navy2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Palette.lineStrong),
          ),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .stretch,
              children: [
                if (title != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                    child: Row(
                      mainAxisAlignment: .spaceBetween,
                      children: [
                        // The title gives way, not the trailing answer: a
                        // counter or a status pushed off the card's edge is
                        // the part the menu was opened for.
                        Flexible(
                          child: Text(
                            title!,
                            style: AppText.menuTitle,
                            maxLines: 1,
                            overflow: .ellipsis,
                          ),
                        ),
                        ?trailing,
                      ],
                    ),
                  ),
                // Flexible, not the bare child: a Column lays a non-flexible
                // child out with an unbounded main axis whatever its own
                // constraints are, which left the notification feed sizing
                // itself to every row it had and painting through the card's
                // bottom border. Loose, not Expanded — a menu of four rows
                // still takes only the height of four rows.
                Flexible(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
