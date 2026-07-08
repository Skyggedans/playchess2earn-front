import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/settings/data/mappers/settings_enum_converters.dart';
import 'package:playchess2earn/src/features/settings/domain/enums/settings_enums.dart';

void main() {
  group('ChessPieceSet', () {
    test('wireKey is the enum name and round-trips via fromWireKey', () {
      for (final set in ChessPieceSet.values) {
        expect(set.wireKey, set.name);
        expect(ChessPieceSet.fromWireKey(set.wireKey), set);
      }
    });

    test('an unknown key falls back to the default set', () {
      expect(ChessPieceSet.defaultSet, ChessPieceSet.cburnett);
      expect(ChessPieceSet.fromWireKey('not-a-set'), ChessPieceSet.cburnett);
    });

    test('every set maps to chessground piece assets', () {
      for (final set in ChessPieceSet.values) {
        expect(set.assets.isNotEmpty, isTrue);
      }
    });
  });

  group('ChessBoardTheme', () {
    test('wireKey is the enum name and round-trips via fromWireKey', () {
      for (final theme in ChessBoardTheme.values) {
        expect(theme.wireKey, theme.name);
        expect(ChessBoardTheme.fromWireKey(theme.wireKey), theme);
      }
    });

    test('an unknown key falls back to the default theme', () {
      expect(ChessBoardTheme.defaultTheme, ChessBoardTheme.brown);
      expect(ChessBoardTheme.fromWireKey('not-a-theme'), ChessBoardTheme.brown);
    });

    test('every theme maps to a distinct chessground colour scheme', () {
      final schemes = ChessBoardTheme.values.map((t) => t.colorScheme).toSet();

      expect(schemes.length, ChessBoardTheme.values.length);
    });
  });

  group('settings wire converters', () {
    test('piece set encode/decode round-trips; unknown decodes to default', () {
      for (final set in ChessPieceSet.values) {
        expect(decodePieceSet(encodePieceSet(set)), set);
      }

      expect(decodePieceSet('bogus'), ChessPieceSet.defaultSet);
    });

    test(
      'board theme encode/decode round-trips; unknown decodes to default',
      () {
        for (final theme in ChessBoardTheme.values) {
          expect(decodeBoardTheme(encodeBoardTheme(theme)), theme);
        }

        expect(decodeBoardTheme('bogus'), ChessBoardTheme.defaultTheme);
      },
    );

    test('audience policy round-trips through the wire model', () {
      for (final policy in AudiencePolicy.values) {
        expect(decodeAudiencePolicy(encodeAudiencePolicy(policy)), policy);
      }
    });
  });
}
