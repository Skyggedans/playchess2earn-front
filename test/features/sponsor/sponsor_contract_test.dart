import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/sponsor/data/mappers/sponsor_mapper.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';

/// The wire contract for a brand page, pinned against a real backend response.
///
/// [_realPayload] was captured verbatim from a running server on 2026-08-22 —
/// `curl localhost:8080/sponsors/nordwing` — not hand-written. A fixture
/// somebody typed proves only that the client agrees with itself; this one
/// fails the day the server renames a field, which is the only failure worth
/// catching here.
///
/// Note what the server omits rather than nulls: `sponsorSince` and the perk's
/// `validUntil` are simply absent. Every nullable field has to tolerate a
/// missing key, not just a null one.
void main() {
  test('the brand page the server really sends decodes and maps', () {
    final model = SponsorProfileModel.fromJson(
      jsonDecode(_realPayload) as Map<String, dynamic>,
    );

    final page = sponsorProfileModelToEntity(model);

    expect(page.slug, 'nordwing');
    expect(page.name, 'NORDWING');
    expect(page.isVerified, isTrue);
    expect(page.accent, '#c9d645');
    expect(page.categoryLabel, 'Aviation · travel');
    expect(page.about, startsWith('Scandinavian airline'));
  });

  test('a field the server omits arrives as null, not as a crash', () {
    final model = SponsorProfileModel.fromJson(
      jsonDecode(_realPayload) as Map<String, dynamic>,
    );

    final page = sponsorProfileModelToEntity(model);

    expect(page.sponsorSince, isNull);
    expect(page.perk?.validUntil, isNull);
  });

  test('the company block survives the trip', () {
    final page = sponsorProfileModelToEntity(
      SponsorProfileModel.fromJson(
        jsonDecode(_realPayload) as Map<String, dynamic>,
      ),
    );

    expect(page.company.legalName, 'Nordwing Aviation AB');
    expect(page.company.headquarters, 'Stockholm, Sweden');
    expect(page.company.website, 'https://nordwing.example.com');
    // `verified` on the wire, `isVerified` in Dart — the rename is the point.
    expect(page.company.isVerified, isTrue);
  });

  test('the four headline numbers arrive as numbers', () {
    final page = sponsorProfileModelToEntity(
      SponsorProfileModel.fromJson(
        jsonDecode(_realPayload) as Map<String, dynamic>,
      ),
    );

    expect(page.stats.tournamentsSponsored, 1);
    expect(page.stats.playersReached, 2);
    expect(page.stats.addedToPrizePools, 0);
    expect(page.stats.biggestPrizePool, 0);
  });

  test('a past event carries its winner and its time control', () {
    final page = sponsorProfileModelToEntity(
      SponsorProfileModel.fromJson(
        jsonDecode(_realPayload) as Map<String, dynamic>,
      ),
    );

    expect(page.live, isEmpty);
    expect(page.upcoming, isEmpty);
    expect(page.past, hasLength(1));

    final event = page.past.single;

    expect(event.id, 'GrOHRgne0sBY');
    expect(event.name, 'E2E Arena');
    // Spelled out: `expect` takes a dynamic matcher, so nothing infers the enum.
    expect(event.speed, GameSpeedClass.blitz);
    expect(event.timeBaseMs, 180000);
    expect(event.winnerNickname, 'chatA');
    expect(event.startsAt.millisecondsSinceEpoch, 1786978347791);
  });

  test('the person behind the brand is the one holding its budget', () {
    final page = sponsorProfileModelToEntity(
      SponsorProfileModel.fromJson(
        jsonDecode(_realPayload) as Map<String, dynamic>,
      ),
    );

    expect(page.person?.nickname, 'A K');
    expect(page.person?.role, SponsorRole.owner);
  });

  test(
    'the placement board the server really sends decodes and keeps its order',
    () {
      final placements = deserializeSponsorPlacementModelList(
        (jsonDecode(_placementsPayload) as List).cast<Map<String, dynamic>>(),
      ).map(sponsorPlacementModelToEntity).toList();

      expect(placements.map((placement) => placement.id), [
        'tournamentBranding',
        'tournamentSidebar',
        'sponsorPage',
        'promoCodes',
        'boardWatermark',
        'winnerBadge',
        'puzzle',
        'broadcast',
        'dashboard',
      ]);
      expect(
        placements
            .where((placement) => placement.isLive)
            .map((placement) => placement.id),
        [
          'tournamentBranding',
          'tournamentSidebar',
          'sponsorPage',
          'promoCodes',
          'dashboard',
        ],
      );
      // The wide tile is last so it closes the grid rather than splitting it.
      expect(placements.last.id, 'dashboard');
    },
  );
}

/// Captured from a running backend on 2026-08-22. Do not hand-edit — re-capture.
const String _realPayload = r'''
{
  "slug": "nordwing",
  "name": "NORDWING",
  "about": "Scandinavian airline backing competitive rapid chess across Europe — weekly arenas and the Spring Marathon series, all with guaranteed prize funds.",
  "accent": "#c9d645",
  "verified": true,
  "categoryLabel": "Aviation · travel",
  "company": {
    "legalName": "Nordwing Aviation AB",
    "industry": "Aviation · travel",
    "headquarters": "Stockholm, Sweden",
    "website": "https://nordwing.example.com",
    "verified": true
  },
  "perk": {
    "code": "NW-CHESS15",
    "description": "15% off Nordwing flights for everyone who finishes a sponsored tournament."
  },
  "stats": {
    "addedToPrizePools": 0,
    "tournamentsSponsored": 1,
    "playersReached": 2,
    "biggestPrizePool": 0.0
  },
  "live": [],
  "upcoming": [],
  "past": [
    {
      "id": "GrOHRgne0sBY",
      "name": "E2E Arena",
      "slug": "q8tqjyaz",
      "speed": "BLITZ",
      "timeBaseMs": 180000,
      "timeIncrementMs": 0,
      "startsAt": 1786978347791,
      "status": "COMPLETED",
      "players": 2,
      "pool": 0.0,
      "sponsorBoost": 0.0,
      "winnerNickname": "chatA"
    }
  ],
  "totalTournaments": 1,
  "person": {
    "nickname": "A K",
    "avatarUrl": "https://lh3.googleusercontent.com/a/ACg8ocK3DcUdPfKSJ03OtlbfV5Nyukd1BeRPdYG5vNIjn4gAmISoAYo=s96-c",
    "role": "OWNER"
  }
}
''';

/// Captured from a running backend on 2026-09-13 —
/// `curl localhost:8080/sponsors/placements` — byte-identical to the string
/// SponsorServiceTest (backend) asserts the app's ObjectMapper emits. Do not
/// hand-edit — re-capture.
const String _placementsPayload = r'''
[{"id":"tournamentBranding","live":true},{"id":"tournamentSidebar","live":true},{"id":"sponsorPage","live":true},{"id":"promoCodes","live":true},{"id":"boardWatermark","live":false},{"id":"winnerBadge","live":false},{"id":"puzzle","live":false},{"id":"broadcast","live":false},{"id":"dashboard","live":true}]
''';
