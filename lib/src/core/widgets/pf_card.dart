import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The titled surface card the app draws its panels on (`.pf-card`): a navy
/// surface with a hairline border, an optional header row (title + action)
/// separated by a divider, then the body.
///
/// It started on the Profile page — hence the name, which follows the mockup's
/// CSS class — but wallet, settings and the profile all draw on it now, so it
/// lives in core rather than behind one feature's integration barrel.
class PfCard extends StatelessWidget {
  const PfCard({
    super.key,
    this.title,
    this.titleWidget,
    this.action,
    this.isPadded = true,
    required this.child,
  }) : assert(
         title == null || titleWidget == null,
         'Pass title or titleWidget, not both',
       );

  /// Plain-text title; for richer titles pass [titleWidget] instead.
  final String? title;

  /// A title that is more than text — e.g. a label with a trailing count.
  /// Mutually exclusive with [title].
  final Widget? titleWidget;
  final Widget? action;
  final bool isPadded;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final body = isPadded
        ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: child,
          )
        : child;

    final header =
        titleWidget ??
        (title == null
            ? null
            : Text(title!, style: AppText.h3.copyWith(fontSize: 17)));

    return Container(
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          if (header != null) _PfCardHeader(title: header, action: action),
          body,
        ],
      ),
    );
  }
}

class _PfCardHeader extends StatelessWidget {
  const _PfCardHeader({required this.title, this.action});

  final Widget title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      // [action] is laid out with an unbounded main axis and so takes its full
      // natural width, leaving the title whatever remains. That suits the short
      // links and counts an action normally holds; a wordy one must bound
      // itself (see the Referrals invites card) rather than have a cap imposed
      // here, which would squeeze the legitimately-short ones.
      //
      // On a phone even a modest action leaves the title nothing — the rating
      // card's four range chips squeezed "Rating" down to one letter per line
      // — so there the action moves under it instead.
      child: AdaptiveArea(
        at: Breakpoints.smallPhone,
        narrow: (_) => Column(
          crossAxisAlignment: .start,
          children: [
            title,
            if (action != null) ...[const SizedBox(height: 10), action!],
          ],
        ),
        wide: (_) => Row(
          children: [
            Expanded(child: title),
            ?action,
          ],
        ),
      ),
    );
  }
}

/// The small gold "link" action shown at the right of a card header (`.lnk`).
class PfCardLink extends StatelessWidget {
  const PfCardLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        label,
        style: AppText.captionStrong.copyWith(color: Palette.yellow),
      ),
    );
  }
}
