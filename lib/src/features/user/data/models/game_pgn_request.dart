import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_pgn_request.freezed.dart';
part 'game_pgn_request.g.dart';

/// Body model for `POST /game/pgn` — which games to export, by id.
///
/// Ids rather than filters. The games table filters, sorts and pages entirely
/// here, over the whole history, and two of the things it filters on (a
/// bookmark, a tournament) have no field on the wire at all. Sending the list
/// the table is showing makes the export honour those filters by construction,
/// and keeps it honest the next time a filter is added.
///
/// The server caps this at 500 and rejects an empty list.
@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class GamePgnRequestModel with _$GamePgnRequestModel {
  const factory GamePgnRequestModel({required List<String> gameIds}) =
      _GamePgnRequestModel;
}
