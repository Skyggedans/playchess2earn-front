import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The titled surface card used throughout the Profile page (`.pf-card`): a
/// navy surface with a hairline border, an optional header row (title + action)
/// separated by a divider, then the body.
class PfCard extends StatelessWidget {
  const PfCard({
    super.key,
    this.title,
    this.action,
    this.isPadded = true,
    required this.child,
  });

  /// Plain-text title; for richer titles pass [titleWidget] instead.
  final String? title;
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
          if (title != null) _PfCardHeader(title: title!, action: action),
          body,
        ],
      ),
    );
  }
}

class _PfCardHeader extends StatelessWidget {
  const _PfCardHeader({required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: AppText.h3.copyWith(fontSize: 17)),
          ),
          ?action,
        ],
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
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: Palette.yellow,
        ),
      ),
    );
  }
}
