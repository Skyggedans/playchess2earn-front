import 'package:playchess2earn/src/features/maintenance/data/api/maintenance_api.dart';
import 'package:playchess2earn/src/features/maintenance/data/mappers/maintenance_mapper.dart';
import 'package:playchess2earn/src/features/maintenance/data/models/maintenance.dart';
import 'package:playchess2earn/src/features/maintenance/domain/entities/maintenance_status.dart';
import 'package:playchess2earn/src/features/maintenance/domain/repositories/maintenance_repository.dart';

class MaintenanceRepositoryImpl implements MaintenanceRepository {
  const MaintenanceRepositoryImpl(this._maintenanceApi, this._mapper);

  final MaintenanceApi _maintenanceApi;
  final MaintenanceMapper _mapper;

  /// How long the app waits before deciding it has no answer.
  ///
  /// Short on purpose: this call runs at startup on the happy path, where a
  /// healthy platform answers in milliseconds. A long timeout would only slow
  /// down the case where the platform is fine.
  static const _statusTimeout = Duration(seconds: 5);

  @override
  Future<MaintenanceStatus> status() async =>
      _mapper.convert<MaintenanceStatusModel, MaintenanceStatus>(
        await _maintenanceApi.status().timeout(_statusTimeout),
      );
}
