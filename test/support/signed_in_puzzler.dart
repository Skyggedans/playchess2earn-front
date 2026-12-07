import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// The puzzles hub is a signed-in player's page — a guest gets the showcase
/// instead (EG-881) — so every test of the hub itself signs this player in.
Override signedInPuzzler() => currentUserProvider.overrideWith(
  (ref) async => const User(id: 24, nickname: 'winged004'),
);
