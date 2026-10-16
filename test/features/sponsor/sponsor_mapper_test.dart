import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/event_class.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/sponsor/data/mappers/sponsor_mapper.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';

void main() {
  test('epoch millis become a DateTime on the way in', () {
    final page = sponsorProfileModelToEntity(
      _model(sponsorSince: 1710201600000),
    );

    expect(
      page.sponsorSince,
      DateTime.fromMillisecondsSinceEpoch(1710201600000),
    );
  });

  test('a bare wire adjective becomes a predicate in Dart', () {
    final page = sponsorProfileModelToEntity(_model());

    expect(page.isVerified, isTrue);
    expect(page.company.isVerified, isTrue);
  });

  test('a speed this build has never heard of still draws a row', () {
    // The server growing a speed bucket must not blank a brand's whole page.
    // The time control is printed beside the label, so a wrong bucket is
    // visibly contradicted rather than believed.
    final json = _eventJson()..['speed'] = 'HYPERBULLET';

    final model = SponsorEventModel.fromJson(json);

    expect(model.speed, SponsorModelSpeed.UNKNOWN);
    expect(speedFromModelForTest(model.speed), GameSpeedClass.blitz);
  });

  test('an event class decodes, and none or a new one reads as unknown', () {
    EventClass classOf(Map<String, dynamic> extra) =>
        sponsorProfileModelToEntity(
          _model(
            past: [
              SponsorEventModel.fromJson({..._eventJson(), ...extra}),
            ],
          ),
        ).past.single.eventClass;

    expect(classOf({'eventClass': 'YOUTH', 'youth': true}), EventClass.youth);
    expect(classOf({'eventClass': 'RATED'}), EventClass.rated);
    expect(classOf({'eventClass': 'CASUAL'}), EventClass.casual);
    expect(classOf({'eventClass': 'JUNIOR'}), EventClass.unknown);
    expect(classOf({}), EventClass.unknown);
  });

  test('a tier the server does not sell self-serve says so', () {
    final tier = sponsorPackageModelToEntity(
      const SponsorPackageModel(
        id: 'title',
        name: 'Title Partner',
        featured: false,
        selfServe: false,
      ),
    );

    expect(tier.isSelfServe, isFalse);
    expect(tier.fromUsd, isNull);
  });

  test('a placement the server calls live is a predicate in Dart', () {
    final placement = sponsorPlacementModelToEntity(
      const SponsorPlacementModel(id: 'dashboard', live: true),
    );

    expect(placement.id, 'dashboard');
    expect(placement.isLive, isTrue);
  });

  test('a placement with no live flag on the wire is not live', () {
    final model = SponsorPlacementModel.fromJson(const {'id': 'puzzle'});

    expect(sponsorPlacementModelToEntity(model).isLive, isFalse);
  });

  test(
    'an event with no winner yet maps to a null winner, not an empty string',
    () {
      final model = SponsorEventModel.fromJson(
        _eventJson()..remove('winnerNickname'),
      );

      final event = sponsorProfileModelToEntity(
        _model(past: [model]),
      ).past.single;

      expect(event.winnerNickname, isNull);
    },
  );

  test('the person carries who they are and whether they take messages', () {
    // The keys are the `@param:JsonProperty` names on `SponsorPersonDto`. The
    // id is what opens a conversation; the policy decides whether to offer one.
    final person = sponsorProfileModelToEntity(
      _model(
        person: SponsorPersonModel.fromJson(const {
          'userId': 152,
          'nickname': 'm.lindqvist',
          'name': 'Maja Lindqvist',
          'avatarUrl': 'https://cdn.example.com/m.png',
          'role': 'FINANCE',
          'acceptsMessages': true,
        }),
      ),
    ).person!;

    expect(person.userId, 152);
    expect(person.nickname, 'm.lindqvist');
    expect(person.name, 'Maja Lindqvist');
    expect(person.avatarUrl, 'https://cdn.example.com/m.png');
    expect(person.role, SponsorRole.finance);
    expect(person.acceptsMessages, isTrue);
  });

  test('a person from a server that predates the id takes no messages', () {
    // A client shipped ahead of the backend must not offer a conversation it
    // has no id to open.
    final person = sponsorProfileModelToEntity(
      _model(
        person: SponsorPersonModel.fromJson(const {
          'nickname': 'A K',
          'role': 'OWNER',
        }),
      ),
    ).person!;

    expect(person.userId, isNull);
    expect(person.name, isNull);
    expect(person.acceptsMessages, isFalse);
    expect(person.role, SponsorRole.owner);
  });

  test('a role this build has never heard of degrades to unknown', () {
    final person = sponsorProfileModelToEntity(
      _model(
        person: SponsorPersonModel.fromJson(const {
          'nickname': 'm.lindqvist',
          'role': 'AMBASSADOR',
        }),
      ),
    ).person!;

    expect(person.role, SponsorRole.unknown);
  });

  test('an event carries when it ends and its winner\'s face', () {
    final event = sponsorProfileModelToEntity(
      _model(
        past: [
          SponsorEventModel.fromJson(
            _eventJson()
              ..['endsAt'] = 1780003600000
              ..['winnerAvatarUrl'] = 'https://cdn.example.com/w.png',
          ),
        ],
      ),
    ).past.single;

    expect(event.endsAt, DateTime.fromMillisecondsSinceEpoch(1780003600000));
    expect(event.winnerAvatarUrl, 'https://cdn.example.com/w.png');
  });

  test('an event from a server that predates the end time maps to null', () {
    final event = sponsorProfileModelToEntity(
      _model(past: [SponsorEventModel.fromJson(_eventJson())]),
    ).past.single;

    expect(event.endsAt, isNull);
    expect(event.winnerAvatarUrl, isNull);
  });

  test('the dashboard decodes under the names the server actually sends', () {
    // The keys are the `@param:JsonProperty` names on `SponsorDashboardDto`.
    // A rename on either side fails here rather than showing a brand a card of
    // zeroes.
    final model = BrandDashboardModel.fromJson(const {
      'pageOpens': 940,
      'perkCopies': 61,
      'playersReached': 8420,
      'tournamentJoins': 11300,
      'tournamentsFunded': 12,
      'spent': 24500.0,
      'costPerPlayer': 2.91,
      'dailyOpens': [4, 0, 19, 22, 8, 0, 31],
      'reasonNoRate': 'Nothing here counts a render.',
    });

    final dashboard = brandDashboardModelToEntity(model);

    expect(dashboard.pageOpens, 940);
    expect(dashboard.perkCopies, 61);
    expect(dashboard.playersReached, 8420);
    expect(dashboard.tournamentJoins, 11300);
    expect(dashboard.tournamentsFunded, 12);
    expect(dashboard.spent, 24500);
    expect(dashboard.costPerPlayer, 2.91);
    expect(dashboard.dailyOpens, [4, 0, 19, 22, 8, 0, 31]);
    expect(dashboard.reasonNoRate, 'Nothing here counts a render.');
  });

  test('a dashboard with nothing to divide keeps the cost per player null', () {
    // The server sends null rather than 0.00 on purpose; the mapper must not
    // helpfully turn it into a number.
    final dashboard = brandDashboardModelToEntity(
      BrandDashboardModel.fromJson(const {'playersReached': 40}),
    );

    expect(dashboard.costPerPlayer, isNull);
    expect(dashboard.dailyOpens, isEmpty);
  });

  test('a campaign decodes under the names the server sends', () {
    // The keys are the `@param:JsonProperty` names on `SponsorCampaignDto`;
    // `settled` is renamed to `isSettled` on the way in, because a bare
    // adjective reads as a predicate in Dart only once it is prefixed.
    final campaign = sponsorCampaignModelToEntity(
      SponsorCampaignModel.fromJson(const {
        'id': 7,
        'name': 'Spring arenas',
        'status': 'LIVE',
        'prizeBoostBudget': 20000.0,
        'committedBoost': 4800.0,
        'spentBoost': 3000.0,
        'refundedBoost': 200.0,
        'remainingBudget': 15200.0,
        'feeAmount': 2000.0,
        'editable': false,
        'fundedAt': 1780000000000,
        'events': [
          {
            'tournamentId': 'tourney000001',
            'boost': 500.0,
            'paidAmount': 500.0,
            'refundedAmount': 0.0,
            'settled': true,
          },
        ],
      }),
    );

    expect(campaign.id, 7);
    expect(campaign.status, SponsorCampaignStatus.live);
    expect(campaign.remainingBudget, 15200);
    expect(campaign.fundedAt?.millisecondsSinceEpoch, 1780000000000);
    expect(campaign.settledAt, isNull);
    expect(campaign.events.single.tournamentId, 'tourney000001');
    expect(campaign.events.single.isSettled, isTrue);
  });

  test('a campaign state this build predates renders rather than throwing', () {
    final campaign = sponsorCampaignModelToEntity(
      SponsorCampaignModel.fromJson(const {
        'id': 7,
        'name': 'Spring arenas',
        'status': 'PAUSED_PENDING_REVIEW',
      }),
    );

    expect(campaign.status, SponsorCampaignStatus.unknown);
    expect(campaign.status.takesEvents, isFalse);
    expect(campaign.status.isEditable, isFalse);
  });

  test('a campaign event carries its tournament across, status and all', () {
    final campaign = sponsorCampaignModelToEntity(
      SponsorCampaignModel.fromJson(const {
        'id': 7,
        'name': 'Spring arenas',
        'status': 'LIVE',
        'launchBlockers': ['NOT_DRAFT'],
        'closeBlockers': ['EVENTS_STILL_RUNNING', 'A_REFUSAL_FROM_THE_FUTURE'],
        'blockingTournamentIds': ['tourney000001'],
        'events': [
          {
            'tournamentId': 'tourney000001',
            'boost': 500.0,
            'paidAmount': 0.0,
            'refundedAmount': 0.0,
            'settled': false,
            'tournament': {
              'id': 'tourney000001',
              'name': 'Nordwing Weekly #12',
              'slug': 'nw12',
              'speed': 'BLITZ',
              'timeBaseMs': 180000,
              'timeIncrementMs': 0,
              'startsAt': 1780000000000,
              'status': 'RUNNING',
              'players': 118,
              'pool': 1350.0,
              'sponsorBoost': 500.0,
            },
          },
        ],
      }),
    );

    final event = campaign.events.single;

    expect(event.tournament?.name, 'Nordwing Weekly #12');
    expect(event.tournament?.status, SponsorEventStatus.running);
    expect(event.tournament?.status.isLive, isTrue);
    expect(event.tournament?.startsAt.millisecondsSinceEpoch, 1780000000000);

    expect(campaign.launchBlockers, [CampaignBlocker.notDraft]);
    expect(campaign.blockingTournamentIds, ['tourney000001']);

    // A refusal this build predates still says "not right now" rather than
    // leaving the button enabled.
    expect(campaign.closeBlockers, [
      CampaignBlocker.eventsStillRunning,
      CampaignBlocker.unknown,
    ]);
  });

  test('an event whose tournament is gone maps to a null, not a crash', () {
    final campaign = sponsorCampaignModelToEntity(
      SponsorCampaignModel.fromJson(const {
        'id': 7,
        'name': 'Spring arenas',
        'status': 'COMPLETED',
        'events': [
          {'tournamentId': 'gone01', 'boost': 300.0, 'settled': true},
        ],
      }),
    );

    expect(campaign.events.single.tournament, isNull);
    expect(campaign.events.single.boost, 300);
    expect(campaign.launchBlockers, isEmpty);
  });
}

/// The converter is registered on the mapper; this reaches it by name so the
/// degradation itself can be asserted rather than inferred.
GameSpeedClass speedFromModelForTest(SponsorModelSpeed speed) =>
    sponsorProfileModelToEntity(
      _model(
        past: [
          SponsorEventModel.fromJson(_eventJson()..['speed'] = speed.name),
        ],
      ),
    ).past.single.speed;

Map<String, dynamic> _eventJson() => <String, dynamic>{
  'id': 'tourney000001',
  'name': 'Nordwing Weekly Arena #11',
  'slug': 'nwa11',
  'speed': 'BLITZ',
  'timeBaseMs': 180000,
  'timeIncrementMs': 0,
  'startsAt': 1780000000000,
  'players': 743,
  'pool': 1500.0,
  'sponsorBoost': 500.0,
  'winnerNickname': 'dr_caro_kann',
};

SponsorProfileModel _model({
  int? sponsorSince,
  List<SponsorEventModel> past = const [],
  SponsorPersonModel? person,
}) => SponsorProfileModel(
  slug: 'nordwing',
  name: 'NORDWING',
  verified: true,
  categoryLabel: 'Aviation · travel',
  sponsorSince: sponsorSince,
  company: const SponsorCompanyModel(
    industry: 'Aviation · travel',
    verified: true,
  ),
  stats: const SponsorStatsModel(),
  past: past,
  person: person,
);
