import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';
import 'package:retrofit/retrofit.dart';

part 'brand_api.g.dart';

/// The private side of a brand: registering one, editing it, staffing it.
///
/// Separate from `SponsorApi` because the two sit on different sides of the
/// auth line — everything here goes through the authorized `dio` and every path
/// is guarded server-side by the caller's role on the brand.
@RestApi(parser: .FlutterCompute)
abstract class BrandApi {
  factory BrandApi(Dio dio, {String baseUrl}) = _BrandApi;

  @GET('/brands')
  Future<List<BrandSummaryModel>> myBrands({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/brands')
  Future<BrandModel> register({
    @Body() required BrandCreateRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/brands/{slug}')
  Future<BrandModel> brand({
    @Path() required String slug,
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/brands/{slug}')
  Future<BrandModel> update({
    @Path() required String slug,
    @Body() required BrandUpdateRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/brands/{slug}/submit')
  Future<BrandModel> submit({
    @Path() required String slug,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/brands/{slug}/dashboard')
  Future<BrandDashboardModel> dashboard({
    @Path() required String slug,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/brands/{slug}/budget')
  Future<BrandBudgetModel> budget({
    @Path() required String slug,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Multipart, like the avatar endpoint. Bytes rather than a `File` because
  /// `dart:io` does not exist on the web, which is where most of this runs.
  @POST('/brands/{slug}/logo')
  @MultiPart()
  Future<BrandModel> uploadLogo({
    @Path() required String slug,
    @Part(name: 'file') required List<int> file,
    @CancelRequest() CancelToken? cancelToken,
  });
}
