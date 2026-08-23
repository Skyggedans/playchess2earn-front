import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/data/mappers/game_enum_converters.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/watch/data/models/watch_highlights.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_highlights.dart';

import 'watch_mapper.auto_mappr.dart';

@AutoMappr(
  [
    MapType<WatchHighlightsModel, WatchHighlights>(),
    MapType<WatchPoolRowModel, WatchPoolRow>(
      fields: [Field('isLive', from: 'live')],
    ),
    MapType<WatchEarnerRowModel, WatchEarnerRow>(),
  ],
  converters: [TypeConverter<GameModelVariant, GameVariant>(decodeGameVariant)],
)
class WatchMapper extends $WatchMapper {
  const WatchMapper();
}

WatchHighlights watchHighlightsModelToWatchHighlights(
  WatchHighlightsModel source,
) => const WatchMapper().convert<WatchHighlightsModel, WatchHighlights>(source);
