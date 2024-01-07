import 'package:flutter/material.dart';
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
    final lobbyGames = ref.watch(lobbyControllerProvider);

    return switch (lobbyGames) {
      AsyncData(:final value) => SizedBox(
          height: 500,
          child: ListView.builder(
            itemCount: value.length,
            itemBuilder: (context, index) {
              final game = value[index];

              return ListTile(
                title: Text(game.id),
              );
            },
          ),
        ),
      AsyncLoading() => const Text('loading'),
      // AsyncError(:final error, :final stackTrace) => Text(
      //     error.toString(),
      //   ),
      AsyncError(:final error, :final stackTrace) => const SizedBox.shrink(),
      _ => const Text('else'),
    };
  }
}
