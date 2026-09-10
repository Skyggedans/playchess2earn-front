import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/game/data/models/complaint.dart';
import 'package:playchess2earn/src/features/game/domain/entities/dispute.dart';

import 'complaint_mapper.auto_mappr.dart';

@AutoMappr([MapType<Dispute, ComplaintCreateModel>()])
class ComplaintMapper extends $ComplaintMapper {}

ComplaintCreateModel disputeToCreateModel(Dispute source) =>
    ComplaintMapper().convert<Dispute, ComplaintCreateModel>(source);
