import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/utils/platform.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/utils/platform_web.dart';
import 'package:playchess2earn/src/features/onboarding/data/api/onboarding_api.dart';
import 'package:playchess2earn/src/features/onboarding/data/models/onboarding_models.dart';

class OnboardingRemoteDataSource {
  OnboardingRemoteDataSource(this._api, {this._cancelToken});

  final OnboardingApi _api;
  final CancelToken? _cancelToken;

  Future<OnboardingStateModel> getState() =>
      _api.getState(cancelToken: _cancelToken);

  /// The full lichess link round-trip: ask the backend for the PKCE authorize
  /// URL, run the browser OAuth flow, then hand the returned code + state back
  /// to the backend, which does the token exchange and returns the verified
  /// account. The lichess token never reaches the client.
  Future<LinkedAccountModel> linkLichess() async {
    final redirectUri = _lichessRedirectUri();

    final start = await _api.startLichess(
      request: LichessStartRequest(redirectUri: redirectUri),
      cancelToken: _cancelToken,
    );

    final callback = await FlutterWebAuth2.authenticate(
      url: start.authorizeUrl,
      callbackUrlScheme: !kIsWeb ? AppConfig.callbackurlscheme : 'pc2e',
    );

    final params = Uri.parse(callback).queryParameters;
    final code = params['code'];
    final returnedState = params['state'];

    if (code == null || returnedState == null) {
      throw Exception('Lichess did not return an authorization code');
    }

    return _api.completeLichess(
      request: LichessCompleteRequest(code: code, state: returnedState),
      cancelToken: _cancelToken,
    );
  }

  Future<ChessComChallengeModel> startChessCom(String username) =>
      _api.startChessCom(
        request: ChessComStartRequest(username: username),
        cancelToken: _cancelToken,
      );

  Future<ChessComVerifyModel> verifyChessCom() =>
      _api.verifyChessCom(cancelToken: _cancelToken);

  Future<OnboardingStateModel> complete({
    String? selfAssessedLevel,
    required bool recordCamera,
    required bool recordScreen,
  }) => _api.complete(
    request: OnboardingCompleteRequest(
      selfAssessedLevel: selfAssessedLevel,
      recordCamera: recordCamera,
      recordScreen: recordScreen,
    ),
    cancelToken: _cancelToken,
  );

  String _lichessRedirectUri() {
    if (kIsWeb) {
      final origin = currentWebOrigin();

      return '${origin ?? ''}/auth.html';
    }

    return '${AppConfig.callbackurlscheme}://onboarding';
  }
}
