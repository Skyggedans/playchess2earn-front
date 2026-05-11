import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/models/models.dart';

import 'pagination.auto_mappr.dart';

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
