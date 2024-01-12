import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'page.freezed.dart';

@Freezed(
  fromJson: false,
  toJson: false,
  genericArgumentFactories: true,
)
class Page<T> with _$Page<T> {
  const factory Page({
    required IList<T> content,
    required int pageNumber,
    required int totalPages,
    required int totalElements,
    String? sorting,
  }) = _Page<T>;
}
