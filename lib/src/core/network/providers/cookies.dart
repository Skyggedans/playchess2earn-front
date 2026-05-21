import 'package:playchess2earn/src/core/network/cookie_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'cookies.g.dart';

@riverpod
CookieRepository cookieRepository(Ref ref) => CookieRepository(ref);
