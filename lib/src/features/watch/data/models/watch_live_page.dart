import 'package:freezed_annotation/freezed_annotation.dart';

part 'watch_live_page.freezed.dart';
part 'watch_live_page.g.dart';

/// One page of live boards.
///
/// [items] stays raw JSON on purpose: the rows are the same frames the live
/// topic publishes, so they are decoded by the same adapter rather than by a
/// second model that would have to be kept in step with it.
@Freezed(copyWith: false, equal: false)
abstract class WatchLivePageModel with _$WatchLivePageModel {
  const factory WatchLivePageModel({
    @Default(<Map<String, dynamic>>[]) List<Map<String, dynamic>> items,
    @Default(0) int total,
    @Default(0) int page,
    @Default(0) int size,
  }) = _WatchLivePageModel;

  factory WatchLivePageModel.fromJson(Map<String, dynamic> json) =>
      _$WatchLivePageModelFromJson(json);
}
