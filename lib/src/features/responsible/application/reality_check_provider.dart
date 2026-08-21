import 'package:playchess2earn/src/features/responsible/application/responsible_provider.dart';
import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'reality_check_provider.g.dart';

/// Where this sitting started, and when it was last spoken about.
typedef RealityCheckSession = ({DateTime? startedAt, DateTime? lastShownAt});

/// The clock behind "remind me how long I've been playing".
///
/// keepAlive: the anchor has to survive every route change, and an autoDispose
/// notifier would restart the clock each time the player left the board — which
/// is exactly the moment the reminder is allowed to appear.
///
/// The anchor is set on the first money game OBSERVED, not on app start: a tab
/// left open overnight has not been playing, and saying it has is the fastest
/// way to have the reminder switched off. It is persisted, so a web reload does
/// not hand the player a fresh two hours either.
@Riverpod(keepAlive: true)
class RealityCheckSessionNotifier extends _$RealityCheckSessionNotifier {
  static const _startedAtKey = 'responsible_session_started_at';

  /// A gap this long with nothing running means the sitting is over, and the
  /// next game starts a new one.
  static const idleGap = Duration(minutes: 30);

  @override
  RealityCheckSession build() {
    _restore();

    return (startedAt: null, lastShownAt: null);
  }

  /// Called while a money game is running. Starts the sitting, or keeps it.
  Future<void> observePlay() async {
    final now = DateTime.now();
    final startedAt = state.startedAt;

    if (startedAt != null &&
        now.difference(startedAt) < const Duration(days: 1)) {
      return;
    }

    state = (startedAt: now, lastShownAt: state.lastShownAt);

    final preferences = await SharedPreferences.getInstance();

    await preferences.setInt(_startedAtKey, now.millisecondsSinceEpoch);
  }

  void markShown() =>
      state = (startedAt: state.startedAt, lastShownAt: DateTime.now());

  /// Clears the clock — after a break, and on the way out.
  Future<void> reset() async {
    state = (startedAt: null, lastShownAt: null);

    final preferences = await SharedPreferences.getInstance();

    await preferences.remove(_startedAtKey);
  }

  Future<void> _restore() async {
    final preferences = await SharedPreferences.getInstance();
    final stored = preferences.getInt(_startedAtKey);

    if (stored == null) return;

    final startedAt = DateTime.fromMillisecondsSinceEpoch(stored);

    // A sitting from yesterday is not this one.
    if (DateTime.now().difference(startedAt) > const Duration(hours: 12)) {
      await preferences.remove(_startedAtKey);

      return;
    }

    state = (startedAt: startedAt, lastShownAt: state.lastShownAt);
  }
}

/// Whether the reminder is due right now.
///
/// Only the arithmetic. WHERE it may appear — never during a game — is the
/// host's decision, because that is a question about the screen, not the clock.
@riverpod
bool isRealityCheckDue(Ref ref) {
  final minutes = ref.watch(responsibleProvider).value?.realityCheckMinutes;

  if (minutes == null) return false;

  final session = ref.watch(realityCheckSessionProvider);
  final startedAt = session.startedAt;

  if (startedAt == null) return false;

  final interval = Duration(minutes: minutes);
  final since = session.lastShownAt ?? startedAt;

  return DateTime.now().difference(since) >= interval;
}

/// The numbers the reminder prints, measured from the client's own anchor.
@riverpod
Future<ResponsibleSessionPulse?> realityCheckPulse(Ref ref) async {
  final startedAt = ref.watch(realityCheckSessionProvider).startedAt;

  if (startedAt == null) return null;

  return ref
      .read(getResponsibleSessionPulseUseCaseProvider)
      .call(since: startedAt);
}
