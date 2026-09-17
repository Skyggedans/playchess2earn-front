import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/diagnostics/redact.dart';

void main() {
  group('redactPath', () {
    test('strips the query and the fragment', () {
      expect(redactPath('/lobby?page=2&size=50'), '/lobby');
      expect(redactPath('/lobby#top'), '/lobby');
    });

    test('leaves a static path alone', () {
      expect(redactPath('/lobby'), '/lobby');
      expect(redactPath('/players/stats'), '/players/stats');
      expect(redactPath('/wallet/deposit-address'), '/wallet/deposit-address');
      expect(redactPath(''), '');
      expect(redactPath('/'), '/');
    });

    test('masks an all-digit segment anywhere', () {
      expect(redactPath('/user/42/ratings'), '/user/{id}/ratings');
      expect(redactPath('/friends/42/accept'), '/friends/{id}/accept');
      expect(redactPath('/notification/7/read'), '/notification/{id}/read');
      expect(redactPath('/game/history/42'), '/game/history/{id}');
    });

    /// A nickname is a person; the path must not say who.
    test('masks the segment after user', () {
      expect(redactPath('/user/andrii'), '/user/{id}');
      expect(redactPath('/user/andrii/stats'), '/user/{id}/stats');
    });

    test('keeps the static children of user', () {
      expect(redactPath('/user/@me/settings'), '/user/@me/settings');
      expect(redactPath('/user/confirm/resend'), '/user/confirm/resend');
      expect(redactPath('/user/password/reset'), '/user/password/reset');
    });

    /// A push token identifies one browser; a reset token opens one account.
    test('masks tokens', () {
      expect(
        redactPath('/user/@me/devices/dXe4:APA91bF-abc'),
        '/user/@me/devices/{token}',
      );
      expect(redactPath('/reset-password/abc'), '/reset-password/{token}');
      expect(redactPath('/emailconfirm/abc'), '/emailconfirm/{token}');
    });

    test('masks codes and slugs', () {
      expect(redactPath('/referral/AB12CD'), '/referral/{code}');
      expect(redactPath('/referral/AB12CD/visit'), '/referral/{code}/visit');
      expect(redactPath('/referral/claim'), '/referral/claim');
      expect(redactPath('/join/AB12CD'), '/join/{code}');
      expect(redactPath('/t/spring'), '/t/{code}');
      expect(
        redactPath('/tournaments/by-code/spring-open'),
        '/tournaments/by-code/{slug}',
      );
      expect(
        redactPath('/brands/nordwing/campaigns/7'),
        '/brands/{slug}/campaigns/{id}',
      );
      expect(
        redactPath('/brands/mission-templates'),
        '/brands/mission-templates',
      );
      expect(redactPath('/sponsors/nordwing'), '/sponsors/{slug}');
      expect(redactPath('/sponsors/packages'), '/sponsors/packages');
    });

    test('masks opaque ids after their collection', () {
      expect(redactPath('/game/9je9uqI5/analysis'), '/game/{id}/analysis');
      expect(redactPath('/game/abcdefgh/h2h'), '/game/{id}/h2h');
      expect(redactPath('/game/pgn'), '/game/pgn');
      expect(redactPath('/lobby/9je9uqI5/accept'), '/lobby/{id}/accept');
      expect(redactPath('/lobby/challenge'), '/lobby/challenge');
      expect(
        redactPath('/matchmaking/pair/accept'),
        '/matchmaking/{id}/accept',
      );
      expect(
        redactPath('/tournaments/Ip2CARFw4S7I/boards'),
        '/tournaments/{id}/boards',
      );
      expect(redactPath('/tournaments/calendar'), '/tournaments/calendar');
      expect(redactPath('/puzzles/sessions/abc'), '/puzzles/sessions/{id}');
      expect(redactPath('/user/@me/sessions/sid'), '/user/@me/sessions/{id}');
    });

    /// A mixed run of letters and digits is an id whatever precedes it.
    test('masks an opaque mixed segment anywhere', () {
      expect(redactPath('/missions/claims/ab12cd34'), '/missions/claims/{id}');
      expect(redactPath('/chat/game/9je9uqI5'), '/chat/game/{id}');
    });

    test('keeps a short mixed word', () {
      expect(redactPath('/game/x/h2h'), '/game/{id}/h2h');
    });
  });
}
