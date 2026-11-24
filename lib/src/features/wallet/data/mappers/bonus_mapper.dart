import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/wallet/data/models/bonus.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/bonus.dart';

import 'bonus_mapper.auto_mappr.dart';

@AutoMappr(
  [
    MapType<BonusGrantModel, BonusGrant>(),
    MapType<BonusBalanceModel, BonusBalance>(),
  ],
  converters: [
    TypeConverter<String, BonusGrantStatus>(bonusStatusFromWire),
    TypeConverter<int?, DateTime?>(bonusEpochToDateTime),
  ],
)
class BonusMapper extends $BonusMapper {}

/// A status the server grew after this build reads as unknown, not a crash.
BonusGrantStatus bonusStatusFromWire(String source) => switch (source) {
  'ACTIVE' => .active,
  'CONVERTED' => .converted,
  'EXPIRED' => .expired,
  _ => .unknown,
};

DateTime? bonusEpochToDateTime(int? source) => source == null
    ? null
    : DateTime.fromMillisecondsSinceEpoch(source, isUtc: true);

BonusBalance bonusBalanceModelToEntity(BonusBalanceModel source) =>
    BonusMapper().convert<BonusBalanceModel, BonusBalance>(source);
