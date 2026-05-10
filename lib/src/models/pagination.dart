import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/models/lobby.dart';

import 'pagination.auto_mappr.dart';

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

@AutoMappr([
  MapType<PageModel<GameModel>, Page<Game, LobbySorting>>(
    fields: [
      Field(
        'content',
        custom: PaginationMapper.mapGameModelContentToGameContent,
      ),
    ],
  ),
])
class PaginationMapper extends $PaginationMapper {
  static IList<Game> mapGameModelContentToGameContent(
    PageModel<GameModel> model,
  ) => model.content.map((gameModel) => gameModel.toEntity()).toIList();
}
