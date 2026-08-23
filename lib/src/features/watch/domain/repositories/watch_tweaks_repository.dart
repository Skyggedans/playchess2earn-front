import 'package:playchess2earn/src/features/watch/domain/entities/watch_tweaks.dart';

abstract interface class WatchTweaksRepository {
  Future<WatchTweaks> read();

  Future<void> write(WatchTweaks tweaks);
}
