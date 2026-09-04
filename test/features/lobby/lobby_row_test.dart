import 'package:flutter_test/flutter_test.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_presence.dart';

/// The lobby row used to carry three invented values — `fair: 10`,
/// `online: true` and `flags: 0` — so every game looked spotless, present and
/// unreported no matter what the backend said. These pin the real sources.
void main() {
  final now = DateTime.utc(2026, 8, 19, 12);

  final creator = const User(
    id: 7,
    email: 'creator@example.com',
    nickname: 'creator',
    rating: 1820,
    reputation: 64,
  );

  Game game({User? withCreator, bool? isCreatorOnline, int? position}) =>
      Game.defaults().copyWith(
        id: 'g1',
        creator: withCreator,
        creatorNickname: 'creator',
        createdAt: now.subtract(const Duration(seconds: 90)),
        creatorOnline: isCreatorOnline,
        commission: Money.fromNum(12.5, isoCode: 'USDT'),
        position: position,
      );

  test('reads reputation from the creator instead of a fixed score', () {
    final row = lobbyRowFrom(
      game(withCreator: creator),
      null,
      now,
      fallbackPosition: 1,
    );

    expect(row.reputation, 64);
    expect(row.rating, 1820);
  });

  test('leaves reputation null when the row carries no creator', () {
    final row = lobbyRowFrom(game(), null, now, fallbackPosition: 1);

    expect(row.reputation, isNull);
  });

  test('treats an unpublished presence as offline, not online', () {
    final row = lobbyRowFrom(game(), null, now, fallbackPosition: 1);

    expect(row.isOnline, isFalse);
  });

  test('reflects a real presence flag', () {
    final row = lobbyRowFrom(
      game(isCreatorOnline: true),
      null,
      now,
      fallbackPosition: 1,
    );

    expect(row.isOnline, isTrue);
  });

  test('carries the standing commission the lobby is ranked by', () {
    final row = lobbyRowFrom(game(), null, now, fallbackPosition: 1);

    expect(row.commission, 12.5);
  });

  test('prefers the backend position over the page index', () {
    final row = lobbyRowFrom(
      game(position: 34),
      null,
      now,
      fallbackPosition: 2,
    );

    expect(row.position, 34);
  });

  test('falls back to the page index when no position was sent', () {
    final row = lobbyRowFrom(game(), null, now, fallbackPosition: 18);

    expect(row.position, 18);
  });

  test('marks the viewer own game by nickname', () {
    final row = lobbyRowFrom(game(), 'creator', now, fallbackPosition: 1);

    expect(row.mine, isTrue);
    expect(row.wait, 90);
  });

  test('carries the badge beside the name', () {
    // The widget and the entity field both existed; the row simply dropped it.
    final row = lobbyRowFrom(
      game(withCreator: creator.copyWith(title: 'FM')),
      null,
      now,
      fallbackPosition: 1,
    );

    expect(row.title, 'FM');
  });

  test('leaves the badge off a player who has none', () {
    final row = lobbyRowFrom(
      game(withCreator: creator),
      null,
      now,
      fallbackPosition: 1,
    );

    expect(row.title, isNull);
  });

  test('carries when an away creator was last at the board', () {
    final seen = now.subtract(const Duration(minutes: 7));

    final row = lobbyRowFrom(
      game(
        withCreator: creator.copyWith(
          presence: UserPresence(isOnline: false, lastSeenAt: seen),
        ),
        isCreatorOnline: false,
      ),
      null,
      now,
      fallbackPosition: 1,
    );

    expect(row.lastSeen, seen);
  });

  test('withholds the stamp from a creator who is here now', () {
    // The server stamps on connect too, so for a live session the stamp is when
    // it opened — "seen 20m ago" under a green dot is a contradiction.
    final row = lobbyRowFrom(
      game(
        withCreator: creator.copyWith(
          presence: UserPresence(
            isOnline: true,
            lastSeenAt: now.subtract(const Duration(minutes: 20)),
          ),
        ),
        isCreatorOnline: true,
      ),
      null,
      now,
      fallbackPosition: 1,
    );

    expect(row.lastSeen, isNull);
  });

  test('a row with no presence at all reports none, not a guess', () {
    final row = lobbyRowFrom(
      game(withCreator: creator, isCreatorOnline: false),
      null,
      now,
      fallbackPosition: 1,
    );

    expect(row.lastSeen, isNull);
  });
}
