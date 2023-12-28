import 'package:playchess2earn/src/repositories/repositories.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'cookie_repository_provider.g.dart';

@riverpod
CookieRepository cookieRepository(CookieRepositoryRef ref) {
  return CookieRepository(ref);
}
