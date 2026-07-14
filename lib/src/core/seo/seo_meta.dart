import 'package:freezed_annotation/freezed_annotation.dart';

part 'seo_meta.freezed.dart';

/// Immutable per-route SEO metadata written into the web document head by
/// `applySeoMeta`. Pure data with no platform imports — safe to use anywhere
/// (resolver, tests, the web head writer).
@freezed
abstract class SeoMeta with _$SeoMeta {
  const factory SeoMeta({
    required String title,
    required String description,
    String? canonicalUrl,
    String? ogImageUrl,
    @Default('website') String ogType,
  }) = _SeoMeta;
}
