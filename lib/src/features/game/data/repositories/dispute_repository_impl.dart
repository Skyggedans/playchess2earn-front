import 'package:playchess2earn/src/features/game/data/api/complaint_api.dart';
import 'package:playchess2earn/src/features/game/data/mappers/complaint_mapper.dart';
import 'package:playchess2earn/src/features/game/domain/entities/dispute.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/dispute_repository.dart';

class DisputeRepositoryImpl implements DisputeRepository {
  const DisputeRepositoryImpl({required this._api});

  final ComplaintApi _api;

  @override
  Future<void> file(Dispute dispute) =>
      _api.create(request: disputeToCreateModel(dispute));
}
