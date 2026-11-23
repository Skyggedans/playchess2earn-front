import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/wallet/data/models/analysis_credits.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/analysis_credits.dart';

import 'analysis_credits_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<AnalysisCreditPackModel, AnalysisCreditPack>(),
  MapType<AnalysisCreditsModel, AnalysisCredits>(),
  MapType<AnalysisCreditPurchaseModel, AnalysisCreditPurchase>(
    fields: [Field('isReplayed', from: 'replayed')],
  ),
])
class AnalysisCreditsMapper extends $AnalysisCreditsMapper {}

AnalysisCredits analysisCreditsModelToEntity(AnalysisCreditsModel source) =>
    AnalysisCreditsMapper().convert<AnalysisCreditsModel, AnalysisCredits>(
      source,
    );

AnalysisCreditPurchase analysisCreditPurchaseModelToEntity(
  AnalysisCreditPurchaseModel source,
) => AnalysisCreditsMapper()
    .convert<AnalysisCreditPurchaseModel, AnalysisCreditPurchase>(source);
