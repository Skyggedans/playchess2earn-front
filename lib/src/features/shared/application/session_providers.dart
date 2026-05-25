import 'package:playchess2earn/src/features/shared/domain/session/session_gateway.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'session_providers.g.dart';

/// Abstract session gateway. The composition root (main.dart) overrides this
/// with a concrete implementation provided by the auth feature.
@Riverpod(keepAlive: true)
SessionGateway sessionGateway(Ref ref) => throw UnimplementedError(
  'sessionGatewayProvider has no default implementation. '
  'Override it in main.dart by delegating to an auth-provided gateway.',
);

/// Reactive token snapshot used only by transports that must reconnect when
/// the active session changes.
@riverpod
String? sessionAccessToken(Ref ref) => throw UnimplementedError(
  'sessionAccessTokenProvider has no default implementation. '
  'Override it in main.dart by delegating to an auth-provided token snapshot.',
);
