import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/recording/data/api/recording_api.dart';
import 'package:playchess2earn/src/features/recording/data/datasources/recording_remote_datasource.dart';
import 'package:playchess2earn/src/features/recording/data/repositories/recording_repository_impl.dart';
import 'package:playchess2earn/src/features/recording/domain/repositories/recording_repository.dart';
import 'package:playchess2earn/src/features/recording/domain/usecases/get_recording_room_token_use_case.dart';
import 'package:playchess2earn/src/features/recording/domain/usecases/probe_media_devices_use_case.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

@riverpod
RecordingRepository recordingRepository(Ref ref) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return RecordingRepositoryImpl(
    remoteDataSource: RecordingRemoteDataSource(
      RecordingApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
      cancelToken: cancelToken,
    ),
  );
}

@riverpod
GetRecordingRoomTokenUseCase getRecordingRoomTokenUseCase(Ref ref) {
  return GetRecordingRoomTokenUseCase(
    recordingRepository: ref.watch(recordingRepositoryProvider),
  );
}

@riverpod
ProbeMediaDevicesUseCase probeMediaDevicesUseCase(Ref ref) {
  return const ProbeMediaDevicesUseCase();
}

/// The LiveKit signalling URL, as a provider so a test can point the room at
/// one: the dart-define is empty under `flutter test`.
@riverpod
String liveKitUrl(Ref ref) => AppConfig.livekiturl;
