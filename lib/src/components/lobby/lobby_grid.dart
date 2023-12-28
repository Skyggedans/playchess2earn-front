import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/providers/providers.dart';

class LobbyGrid extends ConsumerStatefulWidget {
  const LobbyGrid({super.key});

  @override
  ConsumerState<LobbyGrid> createState() => _LobbyGridState();
}

class _LobbyGridState extends ConsumerState<LobbyGrid> {
  @override
  Widget build(BuildContext context) {
    // final lobbyGames = ref.watch(lobbyGamesProvider);

    // return switch (lobbyGames) {
    //   AsyncData(:final value) => const Text('value'),
    //   AsyncLoading() => const Text('loading'),
    //   AsyncError(:final error, :final stackTrace) => Text(error.toString()),
    //   _ => const Text('else'),
    // };

    return const SizedBox.shrink();
  }
}
