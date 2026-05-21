import 'package:dio/dio.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/notifications/data/datasources/notifications_realtime_datasource.dart';
import 'package:playchess2earn/src/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:playchess2earn/src/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

@riverpod
NotificationsRepository notificationsRepository(Ref ref) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return NotificationsRepositoryImpl(
    remoteDataSource: NotificationsRemoteDataSource(
      ref.read(restClientProvider(authorized: true)),
      cancelToken: cancelToken,
    ),
    realtimeDataSource: (userId) => NotificationsRealtimeDataSource(
      ref.watch(notificationsChannelProvider(userId)),
    ),
  );
}
