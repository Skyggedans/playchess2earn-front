import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// Chrome for the header dropdown menus: a dark rounded card dropped 10px
/// below its trigger, with an optional title row (`Notifications`, `My games`)
/// and a trailing action or counter.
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
                        Text(title!, style: AppText.menuTitle),
                        ?trailing,
                      ],
                    ),
                  ),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
