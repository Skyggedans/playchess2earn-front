import 'package:playchess2earn/src/repositories/repositories.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'cookies.g.dart';

@riverpod
CookieRepository cookieRepository(CookieRepositoryRef ref) =>
    CookieRepository(ref);
