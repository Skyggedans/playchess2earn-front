import 'package:chessground/chessground.dart' as cg;
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/domain/enums/settings_enums.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'board_appearance_provider.g.dart';

/// The piece assets + colour scheme a board should render with.
typedef BoardAppearance = ({
  cg.PieceAssets pieceAssets,
  cg.ChessboardColorScheme colorScheme,
});

/// The board appearance derived from the signed-in user's settings. Falls back
/// to chessground's defaults (cburnett / brown) while settings load, on error,
/// or for signed-out spectators — so every board still renders, and anonymous
/// viewers never trigger the authenticated settings fetch.
@riverpod
BoardAppearance boardAppearance(Ref ref) {
  final user = ref.watch(currentUserProvider).value;

  final settings = user == null ? null : ref.watch(userSettingsProvider).value;

  final pieceSet = settings?.pieceSet ?? ChessPieceSet.defaultSet;
  final theme = settings?.boardTheme ?? ChessBoardTheme.defaultTheme;

  return (pieceAssets: pieceSet.assets, colorScheme: theme.colorScheme);
}
