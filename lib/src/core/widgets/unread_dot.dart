import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The unread marker on a notification row (`.nf-dot`): a small gold dot with a
/// soft halo. Sibling of [GreenDot], which marks live rather than unseen.
class UnreadDot extends StatelessWidget {
  const UnreadDot({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: Palette.yellow,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Palette.yellowGlow, blurRadius: 8, spreadRadius: 1),
        ],
      ),
    );
  }
}
