import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/sponsor/data/mappers/sponsor_mapper.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';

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
);
