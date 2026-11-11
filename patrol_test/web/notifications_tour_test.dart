// Every notification a second player can cause, end to end, in the real web
// client signed in as white — watched from the notification centre while
// black, played over HTTP, follows white, asks to be friends, answers a
// request, ends a friendship, challenges, declines a challenge and sits down
// at white's board (EG-736).
//
// For each: the row must arrive without a reload, say what happened, and
// reading it must take it off the count. The count is the part that was
// broken on the stand: four rows read, a bell still saying 4.
//
// Run with E2E_VIDEO=on to keep the recording of a passing run.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import '../support/actor.dart';
import '../support/fairplay.dart' show openPath;
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/sponsor.dart' show whiteNickname;
import '../support/waits.dart';

final _t = AppLocale.en.buildSync().notifications;

/// The "N new" figure in the centre's header, 0 when the pill is not drawn.
int _newCount(PatrolIntegrationTester $) {
  final pattern = RegExp(r'^(\d+) new$');

  for (final element in find.byType(Text).evaluate()) {
    final match = pattern.firstMatch((element.widget as Text).data ?? '');

    if (match != null) return int.parse(match.group(1)!);
  }

  return 0;
}

String _location(PatrolIntegrationTester $) => GoRouter.of(
  $.tester.element(find.byType(Navigator).first),
).routerDelegate.currentConfiguration.uri.toString();

/// Lets real time pass, pumping frames.
Future<void> _pause(PatrolIntegrationTester $, Duration time) async {
  final until = DateTime.now().add(time);

  while (DateTime.now().isBefore(until)) {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await $.pump();
  }
}

/// The count once it has stopped moving: the figure is re-read from the
/// server after every action, so the one on screen right after a step may be
/// a moment behind.
Future<int> _settledCount(PatrolIntegrationTester $) async {
  var count = _newCount($);

  for (var attempt = 0; attempt < 8; attempt++) {
    await _pause($, const Duration(milliseconds: 1200));

    final next = _newCount($);

    if (next == count) return count;

    count = next;
  }

  return count;
}

/// Asks [read] until [isDone] says yes, letting frames pass in between.
Future<void> waitUntilAsync<T>(
  PatrolIntegrationTester $,
  Future<T> Function() read,
  bool Function(T value) isDone,
  String what,
) async {
  final deadline = DateTime.now().add(const Duration(seconds: 20));

  late T last;

  while (DateTime.now().isBefore(deadline)) {
    last = await read();

    if (isDone(last)) return;

    await _pause($, const Duration(milliseconds: 500));
  }

  fail('gave up waiting for $what (last answer: $last)');
}

/// One scenario: [act] makes black (or white, over HTTP) do something, and a
/// row saying [phrase] must arrive in the open centre without a reload, add
/// one to the count, and give it back when it is opened.
Future<void> _scenario(
  PatrolIntegrationTester $,
  String name, {
  required Future<void> Function() act,
  required String phrase,
  bool isOpened = true,
}) async {
  logStep('— $name —');

  final before = await _settledCount($);

  await act();

  final row = find.textContaining(phrase);

  await waitUntil(
    $,
    () => row.evaluate().isNotEmpty,
    () => '$name: a row saying "$phrase", without a reload',
    timeout: const Duration(seconds: 30),
  );
  await waitUntil(
    $,
    () => _newCount($) == before + 1,
    () =>
        '$name: the count to go from $before to ${before + 1} '
        '(it says ${_newCount($)})',
    timeout: const Duration(seconds: 15),
  );

  logStep('$name: arrived live, count $before → ${_newCount($)}');

  // Long enough to be read on the recording.
  await _pause($, const Duration(seconds: 2));

  if (!isOpened) return;

  await $.tester.ensureVisible(row.first);
  await $.tester.tap(row.first);
  await _pause($, const Duration(seconds: 2));

  logStep('$name: pressing the row leads to ${_location($)}');

  await openPath($, '/notifications');
  await waitUntil(
    $,
    () => _newCount($) == before,
    () =>
        '$name: the count to come back to $before once the row was read '
        '(it says ${_newCount($)})',
    timeout: const Duration(seconds: 15),
  );

  logStep('$name: read, count back to $before');
}

void main() {
  patrolTest(
    'every notification a second player causes arrives live, says what '
    'happened, and leaves the count when read',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 15)),
    ($) async {
      requireCredentials();
      expect(blackEmail, isNotEmpty, reason: 'pass E2E_BLACK_EMAIL');

      final tile = _t.notificationTile;

      await runRealApp($, () async {
        await signInAsWhite($);
        await $(E2eKeys.navTournaments).waitUntilExists();

        final black = await Actor.signIn(blackEmail);
        final white = await Actor.signIn(whiteEmail);

        logStep('opening the notification centre: nothing in it yet');
        await openPath($, '/notifications');
        await $(_t.notificationsCard.empty).waitUntilVisible();

        await _scenario(
          $,
          'follow',
          act: () => black.call('POST', '/follows/${white.id}'),
          phrase: tile.followed,
        );

        await _scenario(
          $,
          'friend request',
          act: () => black.call('POST', '/friends/${white.id}'),
          phrase: tile.friendRequested,
          // Its row is an answer to give, not a page to open: answered below.
          isOpened: false,
        );

        logStep('white accepts the request from the row itself');
        await $(AppLocale.en.buildSync().common.accept).first.tap();
        await waitUntil(
          $,
          () => find.textContaining(tile.friendRequested).evaluate().isEmpty,
          () => 'the answered request to leave the centre',
        );

        // The row leaves the moment it is pressed; the friendship exists once
        // the server has answered.
        await waitUntilAsync(
          $,
          () async =>
              await white.call('GET', '/friends/${black.id}/status')
                  as Map<String, dynamic>,
          (status) => '${status['relation'] ?? status['status']}' == 'FRIENDS',
          'the two to be friends after white accepted from the row',
        );
        logStep('friend request: answered, count ${_newCount($)}');

        await _scenario(
          $,
          'friendship ended',
          act: () => black.call('DELETE', '/friends/${white.id}'),
          phrase: tile.friendRemoved,
        );

        await _scenario(
          $,
          'request accepted',
          act: () async {
            await white.call('POST', '/friends/${black.id}');
            await black.call('POST', '/friends/${white.id}/accept');
          },
          phrase: tile.friendAccepted,
        );

        await black.call('DELETE', '/friends/${white.id}');
        await _pause($, const Duration(seconds: 2));
        await openPath($, '/notifications');

        await _scenario(
          $,
          'request declined',
          act: () async {
            await white.call('POST', '/friends/${black.id}');
            await black.call('POST', '/friends/${white.id}/decline');
          },
          phrase: tile.friendDeclined,
        );

        late String invite;

        await _scenario(
          $,
          'challenge',
          act: () async {
            invite = await black.postBoard(challenge: whiteNickname);
          },
          phrase: tile.invited,
          isOpened: false,
        );

        logStep('black withdraws the challenge: the row must go');
        await black.call('DELETE', '/lobby/$invite');
        await waitUntil(
          $,
          () => find.textContaining(tile.invited).evaluate().isEmpty,
          () => 'the withdrawn challenge to leave the centre',
          timeout: const Duration(seconds: 20),
        );

        final afterInvite = _newCount($);

        // And the count with it: the invite was one of the unread.
        await waitUntil(
          $,
          () => _newCount($) == 1,
          () =>
              'the count to drop to 1 once the invite was taken back '
              '(it says ${_newCount($)}, it said $afterInvite)',
          timeout: const Duration(seconds: 15),
        );
        logStep('challenge withdrawn: row gone, count ${_newCount($)}');

        await _scenario(
          $,
          'challenge declined',
          act: () async {
            await white.postBoard(challenge: blackNickname);

            // The invite is written after the board's own transaction, so
            // black's inbox has it a moment later.
            int? id;

            await waitUntilAsync(
              $,
              () => black.notificationOf('INVITE_TO_GAME'),
              (found) => (id = found) != null,
              'black to have the invite to decline',
            );
            await black.call('PUT', '/notification/$id/decline');
          },
          phrase: tile.gameDeclined,
        );

        // Last: opening this one is opening a board with a clock on it.
        await _scenario(
          $,
          'opponent sat down',
          act: () async {
            final board = await white.postBoard();

            await black.call('PUT', '/lobby/$board/accept');
          },
          phrase: tile.accepted,
        );
      });
    },
  );
}
