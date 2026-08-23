import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/watch/domain/watch_filter.dart';

part 'watch_query.freezed.dart';

/// A page of live boards, as the server is asked for it.
///
/// A value type because it keys the provider: two identical queries must be the
/// same request, not two.
@Freezed(toJson: false, fromJson: false)
abstract class WatchQuery with _$WatchQuery {
  const factory WatchQuery({
    GameVariant? variant,
    @Default(WatchPool.any) WatchPool pool,
    @Default(WatchRating.any) WatchRating rating,
    @Default(0) int page,
    @Default(24) int size,
  }) = _WatchQuery;

  const WatchQuery._();

  /// Nothing is being asked for that the live snapshot cannot answer itself.
  ///
  /// The hub's default view rides that snapshot: it is already open, it costs
  /// no request, and it is fresher than any page could be. Only a *filter*
  /// needs the server, because the snapshot is a fixed top-30 by stake and
  /// narrowing it on the client can only ever find matches inside those thirty.
  bool get isDefault =>
      variant == null && pool == .any && rating == .any && page == 0;
}
