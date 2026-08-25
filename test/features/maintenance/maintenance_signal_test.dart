import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/maintenance/application/maintenance_provider.dart';
import 'package:playchess2earn/src/features/maintenance/domain/entities/maintenance_status.dart';
import 'package:playchess2earn/src/features/maintenance/domain/repositories/maintenance_repository.dart';

/// Stands in for the one endpoint that survives an outage.
class _FakeRepository implements MaintenanceRepository {
  _FakeRepository({this.answer, this.isReachable = true});

  final MaintenanceStatus? answer;
  final bool isReachable;
  int calls = 0;

  @override
  Future<MaintenanceStatus> status() async {
    calls++;

    if (!isReachable) throw Exception('unreachable');

    return answer ?? const MaintenanceStatus(enabled: false);
  }
}

({ProviderContainer container, _FakeRepository repository}) _harness({
  MaintenanceStatus? answer,
  bool isReachable = true,
}) {
  final repository = _FakeRepository(answer: answer, isReachable: isReachable);

  final container = ProviderContainer(
    overrides: [maintenanceRepositoryProvider.overrideWithValue(repository)],
  );

  addTearDown(container.dispose);

  return (container: container, repository: repository);
}

void main() {
  /// A dropped request is ordinary on a phone changing networks, and the price
  /// of guessing wrong is the whole app disappearing.
  test('a few failures are not an outage', () async {
    final h = _harness(isReachable: false);
    final notifier = h.container.read(maintenanceSignalProvider.notifier);

    for (var i = 0; i < 3; i++) {
      notifier.reportFailure();
    }

    await Future<void>.delayed(Duration.zero);

    expect(h.container.read(maintenanceSignalProvider).isDown, isFalse);
    expect(h.repository.calls, 0, reason: 'nothing worth asking about yet');
  });

  test('four in a row is, once the status endpoint agrees', () async {
    final h = _harness(isReachable: false);
    final notifier = h.container.read(maintenanceSignalProvider.notifier);

    for (var i = 0; i < 4; i++) {
      notifier.reportFailure();
    }

    await Future<void>.delayed(Duration.zero);

    expect(h.repository.calls, 1, reason: 'it asks before believing it');
    expect(
      h.container.read(maintenanceSignalProvider).kind,
      MaintenanceKind.unreachable,
    );
  });

  /// The probe is what separates "the platform is gone" from "one endpoint is
  /// broken". If it answers, the failures were something else.
  test('a platform that still answers raises no wall', () async {
    final h = _harness();
    final notifier = h.container.read(maintenanceSignalProvider.notifier);

    for (var i = 0; i < 4; i++) {
      notifier.reportFailure();
    }

    await Future<void>.delayed(Duration.zero);

    expect(h.repository.calls, 1);
    expect(h.container.read(maintenanceSignalProvider).isDown, isFalse);
  });

  test(
    'a platform that answers "I am down" gives the scheduled wall',
    () async {
      final h = _harness(
        answer: const MaintenanceStatus(enabled: true, etaMinutes: 25),
      );

      final notifier = h.container.read(maintenanceSignalProvider.notifier);

      for (var i = 0; i < 4; i++) {
        notifier.reportFailure();
      }

      await Future<void>.delayed(Duration.zero);

      final signal = h.container.read(maintenanceSignalProvider);

      expect(signal.kind, MaintenanceKind.scheduled);
      expect(signal.status?.etaMinutes, 25);
    },
  );

  test('any answer resets the count', () async {
    final h = _harness(isReachable: false);
    final notifier = h.container.read(maintenanceSignalProvider.notifier);

    notifier.reportFailure();
    notifier.reportFailure();
    notifier.reportFailure();
    notifier.reportSuccess();
    notifier.reportFailure();

    await Future<void>.delayed(Duration.zero);

    expect(h.container.read(maintenanceSignalProvider).isDown, isFalse);
    expect(h.repository.calls, 0);
  });

  test('a declared outage needs no counting at all', () async {
    final h = _harness(
      answer: const MaintenanceStatus(enabled: true, etaMinutes: 5),
    );

    final notifier = h.container.read(maintenanceSignalProvider.notifier);

    notifier.reportDeclared();

    expect(
      h.container.read(maintenanceSignalProvider).kind,
      MaintenanceKind.scheduled,
      reason: 'the wall goes up at once; the ETA arrives after',
    );

    await Future<void>.delayed(Duration.zero);

    expect(h.container.read(maintenanceSignalProvider).status?.etaMinutes, 5);
  });

  /// A declared outage must NOT be withdrawn just because the status endpoint
  /// answered — answering throughout is exactly what it is for.
  test('a success does not take down a declared wall', () async {
    final h = _harness(answer: const MaintenanceStatus(enabled: true));
    final notifier = h.container.read(maintenanceSignalProvider.notifier);

    notifier.reportDeclared();
    await Future<void>.delayed(Duration.zero);

    notifier.reportSuccess();

    expect(
      h.container.read(maintenanceSignalProvider).kind,
      MaintenanceKind.scheduled,
    );
  });

  test('but it does take down an unreachable one', () async {
    final h = _harness(isReachable: false);
    final notifier = h.container.read(maintenanceSignalProvider.notifier);

    for (var i = 0; i < 4; i++) {
      notifier.reportFailure();
    }

    await Future<void>.delayed(Duration.zero);
    expect(h.container.read(maintenanceSignalProvider).isDown, isTrue);

    notifier.reportSuccess();

    expect(h.container.read(maintenanceSignalProvider).isDown, isFalse);
  });
}
