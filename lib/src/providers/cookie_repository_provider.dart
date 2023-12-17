import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/repositories/repositories.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'cookie_repository_provider.g.dart';

@riverpod
CookieRepository cookieRepository(CookieRepositoryRef ref) {
  final sharedPrefs = ref.watch(sharedPreferencesProvider);

  return switch (sharedPrefs) {
    AsyncData(:final value) => CookieRepository(value),
    _ => throw Exception('No shared prefs'),
  };
}
