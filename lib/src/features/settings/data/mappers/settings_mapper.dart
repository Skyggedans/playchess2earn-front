import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/settings/data/mappers/settings_enum_converters.dart';
import 'package:playchess2earn/src/features/settings/data/models/user_settings_model.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/user_settings.dart';
import 'package:playchess2earn/src/features/settings/domain/enums/settings_enums.dart';

import 'settings_mapper.auto_mappr.dart';

@AutoMappr(
  [
    MapType<UserSettingsModel, UserSettings>(),
    MapType<UserSettings, UserSettingsModel>(),
    MapType<NotificationPrefsModel, NotificationPrefs>(),
    MapType<NotificationPrefs, NotificationPrefsModel>(),
    MapType<ChannelPrefsModel, ChannelPrefs>(),
    MapType<ChannelPrefs, ChannelPrefsModel>(),
  ],
  converters: [
    TypeConverter<String, ChessPieceSet>(decodePieceSet),
    TypeConverter<ChessPieceSet, String>(encodePieceSet),
    TypeConverter<String, ChessBoardTheme>(decodeBoardTheme),
    TypeConverter<ChessBoardTheme, String>(encodeBoardTheme),
    TypeConverter<SettingsModelAudiencePolicy, AudiencePolicy>(
      decodeAudiencePolicy,
    ),
    TypeConverter<AudiencePolicy, SettingsModelAudiencePolicy>(
      encodeAudiencePolicy,
    ),
  ],
)
class SettingsMapper extends $SettingsMapper {}

UserSettings userSettingsModelToUserSettings(UserSettingsModel source) =>
    SettingsMapper().convert<UserSettingsModel, UserSettings>(source);

UserSettingsModel userSettingsToUserSettingsModel(UserSettings source) =>
    SettingsMapper().convert<UserSettings, UserSettingsModel>(source);
