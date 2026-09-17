import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/diagnostics/application/providers.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/shared/domain/session/session_gateway.dart';

class _SignedOutGateway implements SessionGateway {
  @override
  String? get accessToken => null;

  @override
  Future<String?> readAccessToken() async => null;

  @override
  Future<String?> refreshAccessToken() async => null;

  @override
  Future<String?> refreshIfExpired() async => null;

  @override
  Future<void> clearSession() async {}
}

ProviderContainer _container() {
  final container = ProviderContainer(
    overrides: [sessionGatewayProvider.overrideWithValue(_SignedOutGateway())],
  );

  addTearDown(container.dispose);

  return container;
}

/// Nothing listens to these: the reporter only ever `ref.read`s them from a
/// flush. An autoDispose provider would be torn down after each read and
/// rebuilt on the next — a fresh Dio per flush, and on native a fresh
/// HttpClient nobody closes.
void main() {
  test('the repository survives between flushes', () async {
    final container = _container();
    final first = container.read(clientErrorRepositoryProvider);

    await Future<void>.delayed(Duration.zero);

    expect(container.read(clientErrorRepositoryProvider), same(first));
  });

  test('the use case survives between flushes', () async {
    final container = _container();
    final first = container.read(sendClientErrorsUseCaseProvider);

    await Future<void>.delayed(Duration.zero);

    expect(container.read(sendClientErrorsUseCaseProvider), same(first));
  });
}
