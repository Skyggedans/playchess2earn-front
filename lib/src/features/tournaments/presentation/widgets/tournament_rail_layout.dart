import 'package:flutter/material.dart';

/// The tournament page's right rail: the cards a brand and the viewer's own
/// standing add, stacked above the chat.
class TournamentRailLayout extends StatelessWidget {
  const TournamentRailLayout({
    super.key,
    required this.cards,
    required this.chat,
  });

  /// What the chat is always left, however tall the cards above it are.
  static const double minChatHeight = 320;

  /// Missions, the sponsor and the media consent, in order. Any of them may
  /// draw nothing.
  final List<Widget> cards;
  final Widget chat;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        ...cards,
        const SizedBox(height: 12),
        Expanded(child: chat),
      ],
    );
  }
}
