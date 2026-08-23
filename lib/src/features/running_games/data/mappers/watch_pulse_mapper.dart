import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/running_games/data/models/watch_pulse.dart';
import 'package:playchess2earn/src/features/running_games/domain/entities/watch_pulse.dart';

import 'watch_pulse_mapper.auto_mappr.dart';

@AutoMappr([MapType<WatchPulseModel, WatchPulse>()])
class WatchPulseMapper extends $WatchPulseMapper {
  const WatchPulseMapper();
}

WatchPulse watchPulseModelToWatchPulse(WatchPulseModel source) =>
    const WatchPulseMapper().convert<WatchPulseModel, WatchPulse>(source);
