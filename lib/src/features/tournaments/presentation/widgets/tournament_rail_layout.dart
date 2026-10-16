import 'package:flutter/material.dart';

/// The tournament page's right rail: the cards a brand and the viewer's own
/// standing add, stacked above the chat.
///
/// With all three cards up they are taller than a 900 px window leaves, and
/// the chat used to be what gave way (11 px left, the consent's Allow off the
/// screen). The cards now scroll in the room above a minimum chat instead.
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
    return LayoutBuilder(
      builder: (context, constraints) {
        // The cards take what the rail has left over the chat's minimum and
        // scroll beyond it, so the chat is never the part squeezed out.
        final room = (constraints.maxHeight - minChatHeight - 12).clamp(
          0.0,
          double.infinity,
        );

        return Column(
          crossAxisAlignment: .stretch,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: room),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: .stretch,
                  mainAxisSize: .min,
                  children: cards,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(child: chat),
          ],
        );
      },
    );
  }
}
