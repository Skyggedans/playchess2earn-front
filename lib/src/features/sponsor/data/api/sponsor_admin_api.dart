import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';
import 'package:retrofit/retrofit.dart';

part 'sponsor_admin_api.g.dart';

/// The platform reviewers' side of sponsorship: brands and quizzes waiting for
/// a person to read them. ADMIN only on the server; every call answers 403 to
/// anyone else, so nothing here relies on the client having hidden the page.
/// The writes answer with the updated record, which nothing reads: the page
/// asks for the queue again instead.
@RestApi(parser: .FlutterCompute)
abstract class SponsorAdminApi {
  factory SponsorAdminApi(Dio dio, {String baseUrl}) = _SponsorAdminApi;

  /// Oldest submission first.
  @GET('/admin/sponsors/pending')
  Future<List<SponsorPendingBrandModel>> pendingBrands({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/admin/sponsors/{slug}/verify')
  Future<void> verifyBrand({
    @Path() required String slug,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/admin/sponsors/{slug}/reject')
  Future<void> rejectBrand({
    @Path() required String slug,
    @Body() required BrandRejectRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Carries the answer key and, here only, the brand that wrote each quiz.
  @GET('/admin/sponsors/quizzes/pending')
  Future<List<SponsorQuizModel>> pendingQuizzes({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/admin/sponsors/quizzes/{missionId}/approve')
  Future<void> approveQuiz({
    @Path() required int missionId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/admin/sponsors/quizzes/{missionId}/reject')
  Future<void> rejectQuiz({
    @Path() required int missionId,
    @Body() required QuizRejectRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });
}
