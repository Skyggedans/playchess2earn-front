import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/sponsor/data/mappers/sponsor_enum_converters.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';

import 'sponsor_mapper.auto_mappr.dart';

/// Wire shapes to entities.
///
/// Timestamps cross as epoch milliseconds, so each one needs a custom field —
/// the same shape `ResponsibleMapper` uses. The `verified` / `featured` /
/// `selfServe` booleans are renamed on the way in, because a bare adjective on
/// the wire reads as a predicate in Dart only once it is prefixed.
@AutoMappr([
  MapType<SponsorCompanyModel, SponsorCompany>(
    fields: [Field('isVerified', from: 'verified')],
  ),
  MapType<SponsorPerkModel, SponsorPerk>(
    fields: [Field('validUntil', custom: SponsorMapper.validUntil)],
  ),
  MapType<SponsorStatsModel, SponsorStats>(),
  MapType<SponsorEventModel, SponsorEvent>(
    fields: [Field('startsAt', custom: SponsorMapper.startsAt)],
  ),
  MapType<SponsorPersonModel, SponsorPerson>(),
  MapType<SponsorProfileModel, SponsorProfile>(
    fields: [
      Field('isVerified', from: 'verified'),
      Field('sponsorSince', custom: SponsorMapper.sponsorSince),
    ],
  ),
  MapType<SponsorListingModel, SponsorListing>(),
  MapType<SponsorPackageModel, SponsorPackage>(
    fields: [
      Field('isFeatured', from: 'featured'),
      Field('isSelfServe', from: 'selfServe'),
    ],
  ),
], converters: _sponsorConverters)
class SponsorMapper extends $SponsorMapper {
  const SponsorMapper();

  static DateTime startsAt(SponsorEventModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.startsAt);

  static DateTime? sponsorSince(SponsorProfileModel model) =>
      _at(model.sponsorSince);

  static DateTime? validUntil(SponsorPerkModel model) => _at(model.validUntil);

  static DateTime? _at(int? epochMs) =>
      epochMs == null ? null : DateTime.fromMillisecondsSinceEpoch(epochMs);
}

const _sponsorConverters = [
  ...coreConverters,
  TypeConverter<SponsorModelSpeed, GameSpeedClass>(speedFromModel),
];

/// The public entry points. Nothing outside this file builds a mapper.
SponsorProfile sponsorProfileModelToEntity(SponsorProfileModel source) =>
    const SponsorMapper().convert<SponsorProfileModel, SponsorProfile>(source);

SponsorListing sponsorListingModelToEntity(SponsorListingModel source) =>
    const SponsorMapper().convert<SponsorListingModel, SponsorListing>(source);

SponsorPackage sponsorPackageModelToEntity(SponsorPackageModel source) =>
    const SponsorMapper().convert<SponsorPackageModel, SponsorPackage>(source);
