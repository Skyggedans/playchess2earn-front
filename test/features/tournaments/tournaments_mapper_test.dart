import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/event_class_model.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/event_class.dart';
import 'package:playchess2earn/src/features/tournaments/data/mappers/tournaments_mapper.dart';
import 'package:playchess2earn/src/features/tournaments/data/models/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

/// The wire → domain crossing, where a server this build predates must not be
/// able to crash the lobby.
void main() {
  group('decoding', () {
    test('epoch millis become real instants', () {
      final page = tournamentPageModelToEntity(
        TournamentPageModel(
          items: [_card(startsAt: 1_700_000_000_000)],
          total: 1,
          page: 0,
          size: 50,
        ),
      );

      expect(
        page.items.single.startsAt,
        DateTime.fromMillisecondsSinceEpoch(1_700_000_000_000),
      );
    });

    test('a reminder set without entering survives the crossing', () {
      final page = tournamentPageModelToEntity(
        TournamentPageModel(
          items: [_card(reminded: true)],
          total: 1,
          page: 0,
          size: 50,
        ),
      );

      // Independent of `joined`, which is false on this fixture: an entrant is
      // reminded either way, so the two are not alternatives.
      expect(page.items.single.isReminded, isTrue);
      expect(page.items.single.isJoined, isFalse);
    });

    test('a server that predates reminders reads as not reminded', () {
      final page = tournamentPageModelToEntity(
        TournamentPageModel(
          items: [TournamentCardModel.fromJson(_cardJsonWithoutReminded())],
          total: 1,
          page: 0,
          size: 50,
        ),
      );

      expect(page.items.single.isReminded, isFalse);
    });

    test('a status this build does not know decodes rather than throwing', () {
      final page = tournamentPageModelToEntity(
        TournamentPageModel(
          items: [_card(status: TournamentModelStatus.UNKNOWN)],
          total: 1,
          page: 0,
          size: 50,
        ),
      );

      expect(page.items.single.status, TournamentStatus.unknown);
    });

    test('the wire REQUIRED recording mode reads as full', () {
      // The domain calls it `full` because `required` is a Dart modifier — the
      // rename must not silently turn recording off.
      final page = tournamentPageModelToEntity(
        TournamentPageModel(
          items: [_card(recordingMode: TournamentModelRecordingMode.REQUIRED)],
          total: 1,
          page: 0,
          size: 50,
        ),
      );

      expect(page.items.single.recordingMode, TournamentRecordingMode.full);
      expect(page.items.single.recordingMode.recordsGames, isTrue);
    });

    test('a calendar day parses as UTC, not as local midnight', () {
      // The server groups by UTC day and does no timezone arithmetic; reading
      // the key as local time would shift every cell for half the world.
      final days = tournamentDaysToEntities([
        const TournamentDayModel(
          date: '2026-01-25',
          total: 3,
          bySpeed: [],
          joined: false,
          sponsored: false,
        ),
      ]);

      expect(days.single.date.isUtc, isTrue);
      expect(days.single.date, DateTime.utc(2026, 1, 25));
    });
  });

  group('the fields that used to have no source', () {
    test('a proven title and a month of rating movement reach the board', () {
      final rows = tournamentLeadersToEntities([
        const TournamentLeaderRowModel(
          rank: 1,
          userId: 7,
          nickname: 'grasevandir',
          rating: 2410,
          tournaments: 18,
          points: 240,
          wins: 96,
          earned: 0,
          title: 'GM',
          ratingDelta: -12,
        ),
      ]);

      expect(rows.single.title, 'GM');
      expect(rows.single.ratingDelta, -12);
    });

    test('a leaderboard without a speed selected carries no delta', () {
      // Across every category at once the rating is a summary, and a month's
      // movement of a summary answers nothing — so the server sends null.
      final rows = tournamentLeadersToEntities([
        TournamentLeaderRowModel.fromJson(_leaderJson()),
      ]);

      expect(rows.single.ratingDelta, isNull);
      expect(rows.single.title, isNull);
    });

    test('the reach panel crosses whole', () {
      final reach = tournamentReachModelToEntity(
        const TournamentReachModel(
          pageViewsToday: 12480,
          peakViewers: 214,
          viewersNow: 28,
          chatOnline: 312,
          playerCount: 96,
          boardsLive: 23,
          moneyInPlay: 4820,
        ),
      );

      expect(reach.pageViewsToday, 12480);
      expect(reach.peakViewers, 214);
      expect(reach.viewersNow, 28);
      expect(reach.chatOnline, 312);
      expect(reach.moneyInPlay, 4820);
    });

    test('a server that predates the chat counter reads as nobody there', () {
      // Not a crash and not a guess: an older server simply omits the key, and
      // an empty header is the honest rendering of "we were not told".
      final live = tournamentStandingsStompToEntity(
        TournamentStandingsStompModel.fromJson(_liveJsonWithoutChatOnline()),
      );

      expect(live.chatOnline, 0);
    });
  });

  group('the sponsor card', () {
    test("the brand's own words cross to the arena, and their absence too", () {
      expect(
        tournamentModelToEntity(
          _detail(sponsorAbout: 'Nordic routes, chess on board.'),
        ).sponsorAbout,
        'Nordic routes, chess on board.',
      );
      expect(tournamentModelToEntity(_detail()).sponsorAbout, isNull);
    });
  });

  group('the event class', () {
    TournamentCard card(Map<String, dynamic> json) =>
        tournamentPageModelToEntity(
          TournamentPageModel(
            items: [TournamentCardModel.fromJson(json)],
            total: 1,
            page: 0,
            size: 50,
          ),
        ).items.single;

    test('a schedule row says youth, rated or casual', () {
      final youth = card({
        ..._cardJsonWithoutReminded(),
        'youth': true,
        'eventClass': 'YOUTH',
      });

      expect(youth.isYouth, isTrue);
      expect(youth.eventClass, EventClass.youth);
      expect(
        card({..._cardJsonWithoutReminded(), 'eventClass': 'RATED'}).eventClass,
        EventClass.rated,
      );
      expect(
        card({
          ..._cardJsonWithoutReminded(),
          'eventClass': 'CASUAL',
        }).eventClass,
        EventClass.casual,
      );
    });

    test('a class this build does not know, or none, reads as unknown', () {
      expect(
        card({
          ..._cardJsonWithoutReminded(),
          'eventClass': 'JUNIOR',
        }).eventClass,
        EventClass.unknown,
      );

      final absent = card(_cardJsonWithoutReminded());

      expect(absent.eventClass, EventClass.unknown);
      expect(absent.isYouth, isFalse);
    });

    test('the tournament page carries both too', () {
      final detail = tournamentModelToEntity(
        _detail(youth: true, eventClass: EventClassModel.YOUTH),
      );

      expect(detail.isYouth, isTrue);
      expect(detail.eventClass, EventClass.youth);
      expect(tournamentModelToEntity(_detail()).eventClass, EventClass.unknown);
    });

    test('the draft sends youth, and false when the switch is off', () {
      final on = TournamentDraft(
        name: 'Junior Cup',
        startsAt: DateTime.utc(2026, 11),
        isYouth: true,
      );
      final off = TournamentDraft(
        name: 'Junior Cup',
        startsAt: DateTime.utc(2026, 11),
      );

      expect(tournamentDraftToModel(on).youth, isTrue);
      expect(tournamentDraftToModel(on).toJson()['youth'], true);
      expect(tournamentDraftToModel(off).toJson()['youth'], false);
    });
  });

  group('the config', () {
    test(
      'a server that predates the gates still hands the form its window',
      () {
        // Only the keys an older server sends; the gates fall back to the
        // numbers the form always drew, so nothing throws and nothing shrinks.
        final config = tournamentConfigModelToEntity(
          TournamentConfigModel.fromJson({
            'paidEnabled': true,
            'rakeBps': 1200,
            'splitBps': [5000, 3000, 2000],
            'minEntryFee': 1,
            'maxEntryFee': 500,
            'maxPrizeFund': 100000,
            'minDurationMins': 10,
            'maxDurationMins': 480,
            'minPlayers': 2,
            'maxPlayers': 1000,
          }),
        );

        expect(config.ratingMin, 600);
        expect(config.ratingMax, 2800);
        expect(config.reputationLevels, [0, 50, 80]);
      },
    );

    test('the gates the server publishes reach the form as sent', () {
      final config = tournamentConfigModelToEntity(
        TournamentConfigModel.fromJson({
          'paidEnabled': true,
          'rakeBps': 1200,
          'splitBps': [5000, 3000, 2000],
          'minEntryFee': 1,
          'maxEntryFee': 500,
          'maxPrizeFund': 100000,
          'minDurationMins': 10,
          'maxDurationMins': 480,
          'minPlayers': 2,
          'maxPlayers': 1000,
          'ratingMin': 800,
          'ratingMax': 2600,
          'reputationLevels': [0, 40, 90],
        }),
      );

      expect(config.ratingMin, 800);
      expect(config.ratingMax, 2600);
      expect(config.reputationLevels, [0, 40, 90]);
    });
  });

  group('encoding the wizard draft', () {
    test('a sponsor with no name never escrows money', () {
      // A half-filled sponsorship step must not send a contribution for a
      // brand that does not exist.
      final model = tournamentDraftToModel(
        TournamentDraft(
          name: 'Friday Night Blitz',
          startsAt: DateTime.utc(2026, 8, 4, 19),
          sponsorAmount: 500,
        ),
      );

      expect(model.sponsorName, isNull);
      expect(model.sponsorAmount, 0);
    });

    test('the entry fee is dropped unless the model actually charges one', () {
      final model = tournamentDraftToModel(
        TournamentDraft(
          name: 'Friday Night Blitz',
          startsAt: DateTime.utc(2026, 8, 4, 19),
          entryFee: 10,
        ),
      );

      expect(model.prizeModel, TournamentModelPrizeModel.FREE);
      expect(model.entryFee, 0);
    });

    test('a funded draft sends the exact per-place amounts', () {
      final model = tournamentDraftToModel(
        TournamentDraft(
          name: 'Friday Night Blitz',
          startsAt: DateTime.utc(2026, 8, 4, 19),
          prizeModel: .funded,
          prizeFund: const [500, 250, 100],
        ),
      );

      expect(model.prizeFund, [500, 250, 100]);
    });

    test('an unlimited tournament reaches the wire as unlimited', () {
      // The mapper used to hard-code LIMITED, so the DTO field the server has
      // always accepted could not be reached from the wizard at all.
      final model = tournamentDraftToModel(
        TournamentDraft(
          name: 'Friday Night Blitz',
          startsAt: DateTime.utc(2026, 8, 4, 19),
          timeLimit: .unlimited,
        ),
      );

      expect(model.timeLimit, GameModelTimeLimit.UNLIMITED);
    });

    test('a clocked tournament still says so', () {
      final model = tournamentDraftToModel(
        TournamentDraft(
          name: 'Friday Night Blitz',
          startsAt: DateTime.utc(2026, 8, 4, 19),
        ),
      );

      expect(model.timeLimit, GameModelTimeLimit.LIMITED);
    });

    test('the club restriction reaches the wire', () {
      // setClubOnly had no caller, so this always went out false however the
      // organizer meant it.
      final model = tournamentDraftToModel(
        TournamentDraft(
          name: 'Friday Night Blitz',
          startsAt: DateTime.utc(2026, 8, 4, 19),
          isClubOnly: true,
        ),
      );

      expect(model.clubOnly, isTrue);
    });

    test('a late-join window reaches the wire, and no window means null', () {
      final draft = TournamentDraft(
        name: 'Friday Night Blitz',
        startsAt: DateTime.utc(2026, 8, 4, 19),
      );

      expect(tournamentDraftToModel(draft).lateJoinMins, isNull);
      expect(
        tournamentDraftToModel(draft.copyWith(lateJoinMins: 20)).lateJoinMins,
        20,
      );
    });

    test('the start time travels as absolute epoch millis', () {
      final at = DateTime.utc(2026, 8, 4, 19);

      final model = tournamentDraftToModel(
        TournamentDraft(name: 'Friday Night Blitz', startsAt: at),
      );

      expect(model.startsAt, at.millisecondsSinceEpoch);
    });
  });

  group('draft arithmetic', () {
    test(
      'the organizer deposits the fund, and the brand its own contribution',
      () {
        // This used to be one number: the organizer fronted the brand's money as
        // well as their own. A registered brand is charged against its billing
        // member now, so the two are separate holds under one reference.
        final draft = TournamentDraft(
          name: 'x',
          startsAt: DateTime.utc(2026),
          prizeModel: .funded,
          prizeFund: const [500, 250, 100],
          sponsorId: 42,
          sponsorName: 'NORDWING',
          sponsorAmount: 500,
        );

        expect(draft.deposit, 850);
        expect(draft.sponsorDeposit, 500);
        // The CTA's one figure: both holds together, since creating locks
        // both in escrow at once.
        expect(draft.escrowTotal, 1350);
      },
    );

    test('a credited brand with no account costs the organizer nothing', () {
      final draft = TournamentDraft(
        name: 'x',
        startsAt: DateTime.utc(2026),
        prizeModel: .funded,
        prizeFund: const [500, 250, 100],
        sponsorName: 'NORDWING',
      );

      expect(draft.deposit, 850);
      expect(draft.sponsorDeposit, 0);
      expect(draft.escrowTotal, 850);
    });

    test('a paid-entry draft deposits nothing of its own', () {
      final draft = TournamentDraft(
        name: 'x',
        startsAt: DateTime.utc(2026),
        prizeModel: TournamentPrizeModel.paidEntry,
        entryFee: 10,
        maxPlayers: 100,
      );

      expect(draft.deposit, 0);
      expect(draft.escrowTotal, 0);
      expect(draft.projectedPool(1200), 880);
    });
  });
}

/// The arena detail as an older or a newer server sends it — only the
/// sponsor's words vary here.
TournamentDetailModel _detail({
  String? sponsorAbout,
  bool youth = false,
  EventClassModel eventClass = EventClassModel.UNKNOWN,
}) => TournamentDetailModel(
  id: 'tourney000001',
  name: 'Friday Night Blitz',
  slug: 'fnb9xk2',
  visibility: .PUBLIC,
  status: .SCHEDULED,
  source: .COMMUNITY,
  organizer: const TournamentOrganizerModel(nickname: 'organizer'),
  variant: .CLASSIC,
  speed: .BLITZ,
  timeBaseMs: 180000,
  timeIncrementMs: 0,
  startsAt: 1_700_000_000_000,
  endsAt: 1_700_003_600_000,
  durationMins: 60,
  playerCount: 12,
  maxPlayers: 100,
  minPlayers: 2,
  boardsLive: 0,
  rated: true,
  allowVoice: true,
  recordingMode: .OFF,
  clubOnly: false,
  minGamesPlayed: 0,
  minReputation: 0,
  prize: const TournamentPrizePoolModel(
    model: .FREE,
    pool: 0,
    entryFee: 0,
    rakeBps: 1200,
    places: [],
    sponsorBoost: 0,
    escrowed: false,
    paidOut: false,
  ),
  serverNow: 1_700_000_000_000,
  sponsorName: 'NORDWING',
  sponsorSlug: 'nordwing',
  sponsorAbout: sponsorAbout,
  youth: youth,
  eventClass: eventClass,
);

TournamentCardModel _card({
  int startsAt = 1_700_000_000_000,
  TournamentModelStatus status = TournamentModelStatus.SCHEDULED,
  TournamentModelRecordingMode recordingMode = TournamentModelRecordingMode.OFF,
  bool? reminded,
}) => TournamentCardModel(
  id: 'tourney000001',
  name: 'Friday Night Blitz',
  slug: 'fnb9xk2',
  visibility: TournamentModelVisibility.PUBLIC,
  status: status,
  source: TournamentModelSource.COMMUNITY,
  variant: GameModelVariant.CLASSIC,
  speed: GameModelSpeed.BLITZ,
  timeBaseMs: 180000,
  timeIncrementMs: 0,
  startsAt: startsAt,
  endsAt: startsAt + 3600000,
  durationMins: 60,
  playerCount: 12,
  maxPlayers: 100,
  prizeModel: TournamentModelPrizeModel.FREE,
  entryFee: 0,
  prizePool: 0,
  prizes: const [],
  minReputation: 0,
  recordingMode: recordingMode,
  rated: true,
  joined: false,
  reminded: reminded ?? false,
  serverNow: startsAt,
);

/// A card as an older server sends it — no `reminded` key at all.
Map<String, dynamic> _cardJsonWithoutReminded() => {
  'id': 'tourney000001',
  'name': 'Friday Night Blitz',
  'slug': 'fnb9xk2',
  'visibility': 'PUBLIC',
  'status': 'SCHEDULED',
  'source': 'COMMUNITY',
  'variant': 'CLASSIC',
  'speed': 'BLITZ',
  'timeBaseMs': 180000,
  'timeIncrementMs': 0,
  'startsAt': 1700000000000,
  'endsAt': 1700003600000,
  'durationMins': 60,
  'playerCount': 12,
  'maxPlayers': 100,
  'prizeModel': 'FREE',
  'entryFee': 0,
  'prizePool': 0,
  'prizes': <double>[],
  'minReputation': 0,
  'recordingMode': 'OFF',
  'rated': true,
  'joined': false,
  'serverNow': 1700000000000,
};

/// A leaderboard row as the server sends it with no speed selected.
Map<String, dynamic> _leaderJson() => {
  'rank': 1,
  'userId': 7,
  'nickname': 'grasevandir',
  'rating': 2410,
  'tournaments': 18,
  'points': 240,
  'wins': 96,
  'earned': 0,
  'title': null,
  'ratingDelta': null,
};

/// A live frame from a server that does not count the chat room yet.
Map<String, dynamic> _liveJsonWithoutChatOnline() => {
  'id': 'tourney000001',
  'status': 'RUNNING',
  'serverNow': 1700000000000,
  'startsAt': 1700000000000,
  'endsAt': 1700003600000,
  'playerCount': 12,
  'boardsLive': 4,
  'version': 1700000000000,
  'standings': <Map<String, dynamic>>[],
};
