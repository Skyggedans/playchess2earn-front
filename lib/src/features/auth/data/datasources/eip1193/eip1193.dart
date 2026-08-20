import 'package:playchess2earn/src/features/auth/domain/errors/auth_exception.dart';

/// EIP-1193 (`window.ethereum`) access — the native/no-op default.
///
/// There is no injected provider off the web, and there never will be, so this
/// reports unavailable rather than pretending. The web implementation lives in
/// `eip1193_web.dart` and is selected via a conditional import
/// (`if (dart.library.js_interop)`), mirroring `core/seo/seo_head.dart`.
bool hasInjectedProvider() => false;

Future<String> requestAccount() => throw const WalletUnavailableException();

Future<String> personalSign({
  required String message,
  required String address,
}) => throw const WalletUnavailableException();
