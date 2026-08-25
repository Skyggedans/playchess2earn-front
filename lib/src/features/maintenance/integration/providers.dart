// The maintenance feature's cross-feature surface.
//
// The router's `MaintenanceGate` reads these; nothing else should need to know
// the platform is down, because the gate replaces everything that would.
export 'package:playchess2earn/src/features/maintenance/application/maintenance_provider.dart'
    show maintenanceSignalProvider, maintenanceStatusProvider;
export 'package:playchess2earn/src/features/maintenance/domain/entities/maintenance_status.dart'
    show
        MaintenanceKind,
        MaintenancePausedGame,
        MaintenanceSignal,
        MaintenanceStatus;
