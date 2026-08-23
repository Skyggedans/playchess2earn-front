import 'package:playchess2earn/src/features/watch/domain/entities/watch_highlights.dart';

abstract interface class WatchRepository {
  /// Today's biggest pools and biggest winners — the hub's side rail.
  Future<WatchHighlights> getHighlights();
}
