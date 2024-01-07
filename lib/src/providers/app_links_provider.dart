import 'package:app_links/app_links.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_links_provider.g.dart';

@riverpod
Stream<Uri> appLinks(AppLinksRef ref) {
  return AppLinks().uriLinkStream;
}
