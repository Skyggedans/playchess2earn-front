import 'dart:js_interop';

import 'package:playchess2earn/src/features/auth/domain/errors/auth_exception.dart';

/// EIP-1193 (`window.ethereum`) access on the web.
///
/// Hand-written interop rather than a wallet SDK: the whole flow is two RPC
/// calls, and the alternative is a large dependency with its own project id and
/// build story.
@JS('window.ethereum')
external JSObject? get _ethereum;

extension type _Eip1193Provider._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> request(_RequestArgs args);
}

extension type _RequestArgs._(JSObject _) implements JSObject {
  external factory _RequestArgs({
    required String method,
    JSArray<JSAny?>? params,
  });
}

/// EIP-1193 `ProviderRpcError`. `code` is the part that matters — 4001 is the
/// user declining, which must never surface as an error.
extension type _ProviderRpcError._(JSObject _) implements JSObject {
  external int? get code;
  external String? get message;
}

bool hasInjectedProvider() => _ethereum != null;

Future<String> requestAccount() async {
  final result = await _call('eth_requestAccounts');
  final accounts = (result as JSArray<JSAny?>?)?.toDart ?? const <JSAny?>[];

  if (accounts.isEmpty) throw const WalletNoAccountException();

  return (accounts.first! as JSString).toDart;
}

/// Signs [message] as UTF-8 text, exactly as the server minted it.
///
/// `personal_sign` takes `[message, address]` — the reverse of `eth_sign`, and
/// getting it backwards fails with an opaque wallet error. Passing the text (not
/// hex) is what makes the wallet render it readably in its dialog, which is the
/// whole point of EIP-4361.
Future<String> personalSign({
  required String message,
  required String address,
}) async {
  final result = await _call(
    'personal_sign',
    <JSAny?>[message.toJS, address.toJS].toJS,
  );

  return (result! as JSString).toDart;
}

Future<JSAny?> _call(String method, [JSArray<JSAny?>? params]) async {
  final provider = _ethereum as _Eip1193Provider?;

  if (provider == null) throw const WalletUnavailableException();

  try {
    return await provider
        .request(_RequestArgs(method: method, params: params))
        .toDart;
  } catch (error) {
    // A rejected EIP-1193 request arrives as a JS `ProviderRpcError`; anything
    // else is a genuine Dart bug and must keep its stack.
    //
    // The analyzer flags Dart-vs-JS type checks as platform-inconsistent, and it
    // is right in general — but this file is the web half of a conditional
    // import and is only ever compiled for the web, where the check is exact.
    // ignore: invalid_runtime_check_with_js_interop_types
    if (error is! JSObject) rethrow;

    final rpc = error as _ProviderRpcError;

    return switch (rpc.code) {
      // "User rejected the request" — a decision, reported as one.
      4001 => throw const WalletSignatureRejectedException(),
      // "Resource unavailable": a prompt is already open, often behind
      // another window, and a retry would silently do nothing.
      -32002 => throw const WalletRequestPendingException(),
      _ => throw WalletProviderException(
        rpc.message ?? 'Wallet request failed',
      ),
    };
  }
}
