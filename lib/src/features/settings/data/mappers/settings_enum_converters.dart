import 'package:playchess2earn/src/features/settings/data/models/user_settings_model.dart';
import 'package:playchess2earn/src/features/settings/domain/enums/settings_enums.dart';

// Domain ↔ wire converters for the settings enums. Piece set / board theme
// travel as free-form chessground keys (strings); the others are enums. The
// extensions are for call sites; the top-level functions exist for AutoMappr
// `TypeConverter` lists, which are `const` and so can't tear off an extension
// method.

extension AudiencePolicyWire on AudiencePolicy {
  SettingsModelAudiencePolicy toModel() => switch (this) {
    .everyone => .EVERYONE,
    .friends => .FRIENDS,
    .nobody => .NOBODY,
  };
}

extension SettingsModelAudiencePolicyDomain on SettingsModelAudiencePolicy {
  AudiencePolicy toDomain() => switch (this) {
    .EVERYONE => .everyone,
    .FRIENDS => .friends,
    .NOBODY => .nobody,
  };
}

// Unknown keys fall back to the default set/theme (a catalog change never
// crashes deserialization).
ChessPieceSet decodePieceSet(String value) => ChessPieceSet.fromWireKey(value);

String encodePieceSet(ChessPieceSet value) => value.wireKey;

ChessBoardTheme decodeBoardTheme(String value) =>
    ChessBoardTheme.fromWireKey(value);

String encodeBoardTheme(ChessBoardTheme value) => value.wireKey;

AudiencePolicy decodeAudiencePolicy(SettingsModelAudiencePolicy value) =>
    value.toDomain();

SettingsModelAudiencePolicy encodeAudiencePolicy(AudiencePolicy value) =>
    value.toModel();
