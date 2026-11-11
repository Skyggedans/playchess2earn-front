import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'session.dart';

const _baseUrl = String.fromEnvironment('baseUrl');

/// Black's e-mail; `tool/e2e_web.sh` passes it beside white's.
const blackEmail = String.fromEnvironment('E2E_BLACK_EMAIL');

/// One of the two seeded players, played from the test over HTTP — the way
/// black plays its side of a game in k6. For what a second person does to
/// the one in the browser: follow them, ask to be friends, challenge them.
class Actor {
  Actor._(this.email, this.id, this._token);

  final String email;
  final int id;
  final String _token;

  /// Signs [email] in with the players' password and reads their id.
  static Future<Actor> signIn(String email) async {
    final login = await http.post(
      Uri.parse('$_baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': email, 'password': password}),
    );

    expect(login.statusCode, 200, reason: 'POST /auth/login $email');

    final token =
        (jsonDecode(login.body) as Map<String, dynamic>)['accessToken']
            as String;

    final me = await http.get(
      Uri.parse('$_baseUrl/user/@me'),
      headers: {'Authorization': 'Bearer $token'},
    );

    expect(me.statusCode, 200, reason: 'GET /user/@me as $email');

    return Actor._(
      email,
      (jsonDecode(me.body) as Map<String, dynamic>)['id'] as int,
      token,
    );
  }

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $_token',
  };

  /// One request as this player; fails the test, naming the call, unless the
  /// answer is 2xx. Returns the decoded body, or null when there is none.
  Future<Object?> call(String method, String path, [Object? body]) async {
    final request = http.Request(method, Uri.parse('$_baseUrl$path'))
      ..headers.addAll(_headers);

    if (body != null) request.body = jsonEncode(body);

    final response = await http.Response.fromStream(await request.send());

    expect(
      response.statusCode,
      inInclusiveRange(200, 299),
      reason: '$method $path as $email: ${response.body}',
    );

    return response.body.isEmpty ? null : jsonDecode(response.body);
  }

  /// Posts a free 3+2 board: open to anyone, or a challenge to [challenge].
  /// Answers the board's id.
  Future<String> postBoard({String? challenge}) async {
    final board =
        await call('POST', '/lobby', {
              'bet': 0,
              'time': 180000,
              'timeIncrement': 2000,
              'timeLimit': 'LIMITED',
              'ratingRangeMin': -750,
              'ratingRangeMax': 750,
              'variant': 'CLASSIC',
              'recordable': false,
              'side': 'RANDOM',
              'type': challenge == null ? 'PUBLIC' : 'CHALLENGE',
              'nicknameToChallenge': ?challenge,
            })
            as Map<String, dynamic>;

    return board['id'] as String;
  }

  /// The id of this player's unread notification of [type], newest first.
  Future<int?> notificationOf(String type) async {
    final unread = await call('GET', '/notification/') as List<dynamic>;

    for (final row in unread.cast<Map<String, dynamic>>()) {
      if (row['type'] == type || row['t'] == type) return row['id'] as int;
    }

    return null;
  }
}
