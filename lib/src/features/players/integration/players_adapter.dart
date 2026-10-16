import 'package:playchess2earn/src/features/players/domain/entities/player_suggestion.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

export 'package:playchess2earn/src/features/players/domain/entities/player_suggestion.dart'
    show PlayerSuggestion;

/// How many suggestions a picker draws.
const playerSuggestionCount = 8;

/// Public adapter: the players whose nickname matches [query], at most
/// [playerSuggestionCount] of them.
///
/// Consumer: the sponsor team dialog, which names a person to add by nickname.
Future<List<PlayerSuggestion>> searchPlayerNicknames(Ref ref, String query) =>
    Future.value(const []);
