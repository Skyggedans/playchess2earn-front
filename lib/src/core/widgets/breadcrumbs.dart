import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// One step of a [Breadcrumbs] trail. A step with no [onTap] is the page the
/// trail ends on.
@immutable
class BreadcrumbItem {
  const BreadcrumbItem(this.label, {this.onTap});

  final String label;
  final VoidCallback? onTap;
}

/// "Tournaments / Sponsors / Nordwing" — where a page sits, each ancestor a
/// way up to it (mockup `.spp-crumb`).
///
/// A trail, not a "Back to X" link: it names the hierarchy rather than the
/// history, so it stays true however the visitor arrived.
class Breadcrumbs extends StatelessWidget {
  const Breadcrumbs({super.key, required this.items});

  final List<BreadcrumbItem> items;

  @override
  Widget build(BuildContext context) {
    final style = AppText.captionStrong.copyWith(fontSize: 13);

    return Row(
      children: [
        for (final (index, item) in items.indexed) ...[
          if (index > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text('/', style: style.copyWith(color: Palette.inkFaint)),
            ),
          if (item.onTap case final onTap?)
            _CrumbLink(label: item.label, style: style, onTap: onTap)
          else
            Flexible(
              child: Text(
                item.label,
                maxLines: 1,
                overflow: .ellipsis,
                style: style.copyWith(color: Palette.inkDim),
              ),
            ),
        ],
      ],
    );
  }
}

class _CrumbLink extends StatelessWidget {
  const _CrumbLink({
    required this.label,
    required this.style,
    required this.onTap,
  });

  final String label;
  final TextStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: .opaque,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Text(label, style: style.copyWith(color: Palette.inkFaint)),
      ),
    );
  }
}
