import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// The puzzles hub is a signed-in player's page — a guest gets the showcase
/// instead (EG-881) — so every test of the hub itself signs this player in.
///
/// Settled from the first frame, as a session restored at start-up is: the
/// hub tests pump a fixed number of frames for the hub's own fetch, and a user
/// still loading would spend one of them.
Override signedInPuzzler() => currentUserProvider.overrideWithValue(
  const AsyncData(User(id: 24, nickname: 'winged004')),
);
