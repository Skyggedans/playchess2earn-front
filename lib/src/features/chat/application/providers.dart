import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/chat/data/datasources/chat_realtime_datasource.dart';
import 'package:playchess2earn/src/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:playchess2earn/src/features/chat/domain/repositories/chat_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

@riverpod
ChatRepository chatRepository(Ref ref, String? gameId, int? currentUserId) {
  return ChatRepositoryImpl(
    realtimeDataSource: ChatRealtimeDataSource(
      ref.watch(
        authorizedStompChannelProvider(
          gameId != null
              ? '/topic/game/$gameId/chat'
              : '/user/$currentUserId/chat',
        ),
      ),
    ),
    gameId: gameId,
    currentUserId: currentUserId,
  );
}
