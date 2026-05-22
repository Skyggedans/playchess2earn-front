import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/play_for_money/play_for_money.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              PlayForMoneyCard(),
              Expanded(child: LobbyCard()),
            ],
          ),
        ],
      ),
    );
  }
}
