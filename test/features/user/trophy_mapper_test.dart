import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/data/mappers/trophy_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/trophy.dart';
import 'package:playchess2earn/src/features/user/domain/entities/trophy.dart';

TrophyModel _model({
  TrophyKeyModel key = TrophyKeyModel.CLIMBER,
  String? rival,
  TrophyLockModel? lock,
}) => TrophyModel(
  key: key,
  category: TrophyCategoryModel.MASTERY,
  rarity: TrophyRarityModel.RARE,
  tiers: const [1500, 1700, 2000],
  xp: const [50, 120, 300],
  single: false,
  have: 1684,
  rival: rival,
  lock: lock,
);

void main() {
  group('decodeTrophyKey', () {
    test('maps every backend key to an entity key', () {
      final wire = TrophyKeyModel.values.where(
        (k) => k != TrophyKeyModel.UNKNOWN,
      );

      // Every key the backend can send must decode — a missing arm would throw
      // at runtime on a perfectly valid response.
      for (final key in wire) {
        expect(() => decodeTrophyKey(key), returnsNormally, reason: key.name);
      }
    });

    test('covers the whole entity enum, so no trophy is unreachable', () {
      final decoded = TrophyKeyModel.values
          .where((k) => k != TrophyKeyModel.UNKNOWN)
          .map(decodeTrophyKey)
          .toSet();

      expect(decoded, TrophyKey.values.toSet());
    });
  });

  group('decode — other enums', () {
    test('maps every category', () {
      expect(
        TrophyCategoryModel.values.map(decodeTrophyCategory).toSet(),
        TrophyCategory.values.toSet(),
      );
    });

    test('maps every rarity', () {
      expect(
        TrophyRarityModel.values.map(decodeTrophyRarity).toSet(),
        TrophyRarity.values.toSet(),
      );
    });

    test('maps every lock', () {
      expect(
        TrophyLockModel.values.map(decodeTrophyLock).toSet(),
        TrophyLock.values.toSet(),
      );
    });
  });

  group('isKnownTrophy', () {
    test('accepts a key this build knows', () {
      expect(isKnownTrophy(_model()), isTrue);
    });

    test('rejects a trophy added after this build shipped', () {
      // An unknown key has no name or description in our i18n. Dropping the one
      // row beats rendering it blank — and beats throwing, which would take the
      // whole tab down over a trophy the user has never heard of.
      expect(isKnownTrophy(_model(key: TrophyKeyModel.UNKNOWN)), isFalse);
    });
  });

  group('trophyModelToEntity', () {
    test('carries the rules and the progress across', () {
      final entity = trophyModelToEntity(_model());

      expect(entity.key, TrophyKey.climber);
      expect(entity.category, TrophyCategory.mastery);
      expect(entity.rarity, TrophyRarity.rare);
      expect(entity.tiers, [1500, 1700, 2000]);
      expect(entity.xp, [50, 120, 300]);
      expect(entity.have, 1684);
      expect(entity.single, isFalse);
    });

    test('keeps a null lock null rather than inventing one', () {
      expect(trophyModelToEntity(_model()).lock, isNull);
    });

    test('carries the lock when the backend sets one', () {
      final entity = trophyModelToEntity(
        _model(lock: TrophyLockModel.COMING_SOON),
      );

      expect(entity.lock, TrophyLock.comingSoon);
    });

    test('carries the rival nickname', () {
      expect(trophyModelToEntity(_model(rival: 'qwerty56')).rival, 'qwerty56');
    });
  });

  group('TrophyModel.fromJson', () {
    test('parses a backend payload', () {
      final model = TrophyModel.fromJson(const {
        'key': 'RIVALRY',
        'category': 'SOCIAL',
        'rarity': 'RARE',
        'tiers': [10, 25, 50],
        'xp': [40, 100, 220],
        'single': false,
        'have': 27,
        'rival': 'qwerty56',
        'lock': null,
      });

      expect(model.key, TrophyKeyModel.RIVALRY);
      expect(model.rival, 'qwerty56');
      expect(model.lock, isNull);
    });

    test('lands an unrecognised key on UNKNOWN instead of throwing', () {
      // This is the contract that lets the backend add a trophy without
      // breaking every client that has not updated yet.
      final model = TrophyModel.fromJson(const {
        'key': 'SOME_FUTURE_TROPHY',
        'category': 'MASTERY',
        'rarity': 'EPIC',
        'tiers': [1, 2, 3],
        'xp': [10, 20, 30],
        'single': false,
        'have': 0,
      });

      expect(model.key, TrophyKeyModel.UNKNOWN);
      expect(isKnownTrophy(model), isFalse);
    });
  });
}
