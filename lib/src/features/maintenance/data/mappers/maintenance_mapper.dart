import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/maintenance/data/models/maintenance.dart';
import 'package:playchess2earn/src/features/maintenance/domain/entities/maintenance_status.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_side.dart';

import 'maintenance_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<MaintenanceStatusModel, MaintenanceStatus>(
    fields: [Field('backAt', custom: MaintenanceMapper.backAt)],
  ),
  MapType<MaintenancePausedGameModel, MaintenancePausedGame>(
    fields: [Field('viewerSide', custom: MaintenanceMapper.viewerSide)],
  ),
])
class MaintenanceMapper extends $MaintenanceMapper {
  const MaintenanceMapper();

  /// An unparseable instant reads as "no estimate".
  ///
  /// The wall degrades to the honest version of itself rather than throwing —
  /// this payload is the last thing that still works, and it must not be the
  /// thing that stops the screen from rendering.
  static DateTime? backAt(MaintenanceStatusModel model) {
    final raw = model.backAt;

    if (raw == null) return null;

    return DateTime.tryParse(raw)?.toLocal();
  }

  /// Null for anything unrecognised: the board simply draws white-side-up,
  /// which is the ordinary default, rather than the screen failing.
  static GameSide? viewerSide(MaintenancePausedGameModel model) =>
      switch (model.viewerSide) {
        'WHITE' => .white,
        'BLACK' => .black,
        _ => null,
      };
}
