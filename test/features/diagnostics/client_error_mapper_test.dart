import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/features/diagnostics/data/mappers/client_error_mapper.dart';
import 'package:playchess2earn/src/features/diagnostics/data/models/client_error_models.dart';
import 'package:playchess2earn/src/features/diagnostics/domain/entities/client_error_batch.dart';

const _mapper = ClientErrorMapper();

final _occurredAt = DateTime.utc(2026, 9, 17, 12, 30, 45, 123);

ClientErrorReport _report({ClientErrorKind kind = .network}) =>
    ClientErrorReport(
      kind: kind,
      message: 'HTTP 503 APPEAL_NO_REVIEWERS',
      errorType: 'badResponse',
      stackTrace: '#0 main (file.dart:1:1)',
      source: 'GET /user/{id}/ratings',
      httpMethod: 'GET',
      httpStatus: 503,
      route: '/@:nickname',
      occurredAt: _occurredAt,
      fingerprint: 'deadbeef',
    );

void main() {
  group('report → model', () {
    test('carries every field and the timestamp as epoch millis', () {
      final json = _mapper
          .convert<ClientErrorReport, ClientErrorReportModel>(_report())
          .toJson();

      expect(json, {
        'kind': 'NETWORK',
        'message': 'HTTP 503 APPEAL_NO_REVIEWERS',
        'errorType': 'badResponse',
        'stackTrace': '#0 main (file.dart:1:1)',
        'source': 'GET /user/{id}/ratings',
        'httpMethod': 'GET',
        'httpStatus': 503,
        'route': '/@:nickname',
        'fingerprint': 'deadbeef',
        'occurredAt': _occurredAt.millisecondsSinceEpoch,
      });
    });

    /// The server whitelists these six; an unknown one is filed as OTHER,
    /// which is a row nobody can group.
    test('spells every kind the way the server does', () {
      final wire = {
        for (final kind in ClientErrorKind.values)
          kind: _mapper
              .convert<ClientErrorReport, ClientErrorReportModel>(
                _report(kind: kind),
              )
              .kind
              .name,
      };

      expect(wire, {
        ClientErrorKind.uncaught: 'UNCAUGHT',
        ClientErrorKind.flutter: 'FLUTTER',
        ClientErrorKind.provider: 'PROVIDER',
        ClientErrorKind.network: 'NETWORK',
        ClientErrorKind.realtime: 'REALTIME',
        ClientErrorKind.log: 'LOG',
      });
    });
  });

  group('batch → request', () {
    test('serialises to the envelope the endpoint takes', () {
      final request = _mapper
          .convert<ClientErrorBatch, ClientErrorBatchRequest>(
            ClientErrorBatch(
              reports: [
                _report(),
                _report(kind: .flutter),
              ],
              buildId: 'abc1234',
              platform: 'web',
            ),
          );

      // Through jsonEncode, the way Dio sends it: the nested models are
      // objects until then.
      final json =
          jsonDecode(jsonEncode(serializeClientErrorBatchRequest(request)))
              as Map<String, dynamic>;

      expect(json['buildId'], 'abc1234');
      expect(json['platform'], 'web');

      final reports = json['reports'] as List<dynamic>;

      expect(reports, hasLength(2));
      expect((reports.first as Map<String, dynamic>)['kind'], 'NETWORK');
      expect((reports.last as Map<String, dynamic>)['kind'], 'FLUTTER');
      expect(
        (reports.first as Map<String, dynamic>)['occurredAt'],
        _occurredAt.millisecondsSinceEpoch,
      );
    });
  });
}
