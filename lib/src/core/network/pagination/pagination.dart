import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/core/network/pagination/page.dart';
import 'package:playchess2earn/src/core/network/pagination/pagination_mapper.dart';
import 'package:playchess2earn/src/features/lobby/data/models/lobby.dart';

part 'pagination.freezed.dart';
part 'pagination.g.dart';

PageModel<T> deserializePageModel<T>(Map<String, dynamic> json) =>
    PageModel<T>.fromJson(
      json,
      (switch (T) {
            GameModel _ => (Object? value) => deserializeGameModel(
              value as Map<String, dynamic>,
            ),
            _ => throw UnimplementedError(
              'No deserializer for ${T.runtimeType}',
            ),
          })
          as T Function(Object?),
    );

@Freezed(copyWith: false, equal: false)
abstract class SortModel with _$SortModel {
  const factory SortModel({
    required bool empty,
    required bool sorted,
    required bool unsorted,
  }) = _SortModel;

  factory SortModel.fromJson(Map<String, dynamic> json) =>
      _$SortModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PageableModel with _$PageableModel {
  const factory PageableModel({
    required int pageNumber,
    required int pageSize,
    required int offset,
    required bool paged,
    required bool unpaged,
    required SortModel sort,
  }) = _Pageable;

  factory PageableModel.fromJson(Map<String, dynamic> json) =>
      _$PageableModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, genericArgumentFactories: true)
abstract class PageModel<T> with _$PageModel<T> {
  factory PageModel({
    required int totalPages,
    required int totalElements,
    required List<T> content,
    required PageableModel pageable,
    required bool empty,
    required bool first,
    required bool last,
    required int number,
    required int numberOfElements,
    required int size,
    required SortModel sort,
  }) = _PageModel;

  PageModel._();

  factory PageModel.fromJson(
    Map<String, dynamic> json,
    T Function(Object?) fromJsonT,
  ) => _$PageModelFromJson<T>(json, fromJsonT);

  Page<E, S> toEntity<E, S>() =>
      PaginationMapper().convert<PageModel<T>, Page<E, S>>(this);
}
