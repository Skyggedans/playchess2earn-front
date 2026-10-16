import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/brand_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/mission_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/repositories/sponsor_repository_impl.dart';

/// Answers every request with a brand that has two members, and remembers each.
class _BrandAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);

    return ResponseBody.fromString(
      jsonEncode({
        'id': 42,
        'slug': 'nordwing',
        'name': 'NORDWING',
        'categoryPolicy': 'ALLOWED',
        'status': 'VERIFIED',
        'myRole': 'OWNER',
        'members': [
          {
            'userId': 1,
            'nickname': 'm.lindqvist',
            'role': 'OWNER',
            'isBilling': false,
          },
          {
            'userId': 2,
            'nickname': 'a.berg',
            'role': 'FINANCE',
            'isBilling': true,
          },
        ],
      }),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _BrandAdapter adapter;
  late SponsorRepositoryImpl repository;

  setUp(() {
    adapter = _BrandAdapter();

    final dio = Dio()..httpClientAdapter = adapter;

    repository = SponsorRepositoryImpl(
      api: SponsorApi(dio, baseUrl: 'https://api.example.com'),
      brandApi: BrandApi(dio, baseUrl: 'https://api.example.com'),
      missionApi: MissionApi(dio, baseUrl: 'https://api.example.com'),
    );
  });

  test('adding a member posts the nickname and the role word', () async {
    final brand = await repository.addMember('nordwing', 'a.berg', .finance);

    final request = adapter.requests.single;

    expect(request.method, 'POST');
    expect(request.uri.path, '/brands/nordwing/members');
    expect(request.data, {'nickname': 'a.berg', 'role': 'FINANCE'});
    expect(brand.members.map((m) => m.nickname), ['m.lindqvist', 'a.berg']);
    expect(brand.members.last.role.name, 'finance');
  });

  test('changing a role puts the role word on that member', () async {
    await repository.changeMemberRole('nordwing', 2, .manager);

    final request = adapter.requests.single;

    expect(request.method, 'PUT');
    expect(request.uri.path, '/brands/nordwing/members/2');
    expect(request.data, {'role': 'MANAGER'});
  });

  test('removing a member deletes that member and answers the brand', () async {
    final brand = await repository.removeMember('nordwing', 2);

    final request = adapter.requests.single;

    expect(request.method, 'DELETE');
    expect(request.uri.path, '/brands/nordwing/members/2');
    expect(brand.slug, 'nordwing');
  });

  test(
    'making a member billing posts to that member\'s billing path',
    () async {
      final brand = await repository.setBillingMember('nordwing', 2);

      final request = adapter.requests.single;

      expect(request.method, 'POST');
      expect(request.uri.path, '/brands/nordwing/members/2/billing');
      expect(brand.billingMember?.nickname, 'a.berg');
    },
  );
}
