import 'package:flutter/widgets.dart';
import 'package:pc2e_responsive/adaptive.dart';
import 'package:playchess2earn/src/features/lobby/integration/widgets.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Adaptive(
          // Side-by-side only once the window is wide enough to host the
          // 400dp bet sidebar *and* a full lobby table beside it (~1200dp).
          // Below that we stack, giving the lobby the full width.
          compact: (context) => const _StackedLayout(),
          large: (context) => const _SideBySideLayout(),
        ),
      ),
    );
  }
}

/// Phones / portrait: the bet builder sits on top, the lobby below it.
class _StackedLayout extends StatelessWidget {
  const _StackedLayout();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [PlayForMoneyCard(), LobbyCard()],
    );
  }
}

/// Tablet-landscape / desktop: bet builder beside an expanding lobby.
class _SideBySideLayout extends StatelessWidget {
  const _SideBySideLayout();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: .start,
      spacing: 8,
      children: [
        PlayForMoneyCard(),
        Expanded(child: LobbyCard()),
      ],
    );
  }
}
