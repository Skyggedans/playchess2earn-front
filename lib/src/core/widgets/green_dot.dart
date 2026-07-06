import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The shared "live" indicator: a small green dot with a soft green halo. Used
/// next to the lobby title and the players "online now" count.
class GreenDot extends StatelessWidget {
  const GreenDot({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: Palette.green,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Color(0x2E38CC5D), blurRadius: 0, spreadRadius: 4),
        ],
      ),
    );
  }
}
