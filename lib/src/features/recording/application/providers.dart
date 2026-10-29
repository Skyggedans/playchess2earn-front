import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/recording/data/api/recording_api.dart';
import 'package:playchess2earn/src/features/recording/data/datasources/recording_remote_datasource.dart';
import 'package:playchess2earn/src/features/recording/data/datasources/spectator_access_local_datasource.dart';
import 'package:playchess2earn/src/features/recording/data/repositories/capture_devices_repository_impl.dart';
import 'package:playchess2earn/src/features/recording/data/repositories/recording_repository_impl.dart';
import 'package:playchess2earn/src/features/recording/data/repositories/spectator_access_repository_impl.dart';
import 'package:playchess2earn/src/features/recording/domain/repositories/capture_devices_repository.dart';
import 'package:playchess2earn/src/features/recording/domain/repositories/recording_repository.dart';
import 'package:playchess2earn/src/features/recording/domain/repositories/spectator_access_repository.dart';
import 'package:playchess2earn/src/features/recording/domain/usecases/get_recording_room_token_use_case.dart';
import 'package:playchess2earn/src/features/recording/domain/usecases/get_spectator_access_use_case.dart';
import 'package:playchess2earn/src/features/recording/domain/usecases/request_capture_grant_use_case.dart';
import 'package:playchess2earn/src/features/recording/domain/usecases/restore_capture_use_case.dart';
import 'package:playchess2earn/src/features/recording/domain/usecases/save_spectator_access_use_case.dart';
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

/// The browser's camera, microphone and screen.
///
/// Kept alive because it is stateless and app-wide: the grant it feeds is held
/// for the whole app, from the click that asked until a game's room takes it.
@Riverpod(keepAlive: true)
CaptureDevicesRepository captureDevicesRepository(Ref ref) {
  return const CaptureDevicesRepositoryImpl();
}

@riverpod
RequestCaptureGrantUseCase requestCaptureGrantUseCase(Ref ref) {
  return RequestCaptureGrantUseCase(
    repository: ref.watch(captureDevicesRepositoryProvider),
  );
}

@riverpod
RestoreCaptureUseCase restoreCaptureUseCase(Ref ref) {
  return RestoreCaptureUseCase(
    repository: ref.watch(captureDevicesRepositoryProvider),
  );
}

/// Whether this browser can share a whole screen — what a Full seat declares
/// as `screenCapable`, and whether Full draws the screen glyph.
@Riverpod(keepAlive: true)
bool isScreenCaptureSupported(Ref ref) {
  return ref.watch(captureDevicesRepositoryProvider).isScreenCaptureSupported;
}

/// Whether spectators may see this player in a game, as chosen during it.
@riverpod
SpectatorAccessRepository spectatorAccessRepository(Ref ref) {
  return const SpectatorAccessRepositoryImpl(
    localDataSource: SpectatorAccessLocalDataSource(),
  );
}

@riverpod
GetSpectatorAccessUseCase getSpectatorAccessUseCase(Ref ref) {
  return GetSpectatorAccessUseCase(
    repository: ref.watch(spectatorAccessRepositoryProvider),
  );
}

@riverpod
SaveSpectatorAccessUseCase saveSpectatorAccessUseCase(Ref ref) {
  return SaveSpectatorAccessUseCase(
    repository: ref.watch(spectatorAccessRepositoryProvider),
  );
}

/// The LiveKit signalling URL, as a provider so a test can point the room at
/// one: the dart-define is empty under `flutter test`.
@riverpod
String liveKitUrl(Ref ref) => AppConfig.livekiturl;
