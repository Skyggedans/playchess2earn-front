import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/analysis/data/models/analysis_unlock_model.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/analysis_unlock.dart';

import 'analysis_unlock_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<AnalysisUnlockModel, AnalysisUnlock>(
    fields: [Field('isUnlocked', from: 'unlocked')],
  ),
])
class AnalysisUnlockMapper extends $AnalysisUnlockMapper {}

AnalysisUnlock analysisUnlockModelToAnalysisUnlock(
  AnalysisUnlockModel source,
) =>
    AnalysisUnlockMapper().convert<AnalysisUnlockModel, AnalysisUnlock>(source);
