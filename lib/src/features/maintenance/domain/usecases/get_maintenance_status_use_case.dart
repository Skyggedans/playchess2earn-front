import 'package:playchess2earn/src/features/maintenance/domain/entities/maintenance_status.dart';
import 'package:playchess2earn/src/features/maintenance/domain/repositories/maintenance_repository.dart';

class GetMaintenanceStatusUseCase {
  const GetMaintenanceStatusUseCase({required this._maintenanceRepository});

  final MaintenanceRepository _maintenanceRepository;

  Future<MaintenanceStatus> call() => _maintenanceRepository.status();
}
