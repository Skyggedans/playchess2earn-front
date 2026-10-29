import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/matchmaking/application/providers.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/matchmaking_repository.dart';
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/fake_capture.dart';

const _me = User(id: 7, nickname: 'creator');

/// Who is signed in, switchable mid-test the way a sign-out switches it.
class _Session extends Notifier<User?> {
  @override
  User? build() => _me;

  void signOut() => state = null;
}

final _sessionProvider = NotifierProvider<_Session, User?>(_Session.new);

/// Requests held until their gate opens, and dropped when the repository they
/// went out on is disposed first — as a real repository's cancel token drops
/// the request in flight.
class _Requests {
  _Requests([this._gate]);

  final Completer<void>? _gate;
  final Set<Completer<void>> _open = {};

  /// How many requests a dispose dropped.
  int dropped = 0;

  Future<void> send() async {
    final gate = _gate;

    if (gate == null) return;

    final request = Completer<void>();

    _open.add(request);
    unawaited(gate.future.then((_) => _answer(request)));

    try {
      await request.future;
    } finally {
      _open.remove(request);
    }
  }

  void dropAll() {
    for (final request in [..._open]) {
      if (request.isCompleted) continue;

      dropped++;
      request.completeError(
        DioException.requestCancelled(
          requestOptions: RequestOptions(),
          reason: 'the repository was disposed',
        ),
      );
    }
  }

  static void _answer(Completer<void> request) {
    if (!request.isCompleted) request.complete();
  }
}

/// The lobby as far as a held grant asks it: what became of a game, and the
/// cancel that withdraws one. Anything else is a miswiring.
class _Lobby implements LobbyRepository {
  _Lobby({
    this.isCancelRefused = false,
    Completer<void>? cancelGate,
    Completer<void>? statusGate,
  }) : _cancels = _Requests(cancelGate),
       _statusReads = _Requests(statusGate);

  /// The server refuses every cancel, as it does once the game has started.
  final bool isCancelRefused;

  final _Requests _cancels;
  final _Requests _statusReads;

  final List<String> cancelled = [];

  /// What the server says of each game. A game left out is still waiting; a
  /// null is a 404 — the server no longer knows it.
  final Map<String, LobbyStatus?> statuses = {};

  /// How many times the server was asked what became of a game.
  int statusReads = 0;

  /// How many requests disposing the repository dropped mid-flight.
  int get dropped => _cancels.dropped + _statusReads.dropped;

  /// Nothing listens to the repository any more, and riverpod lets it go.
  void dispose() {
    _cancels.dropAll();
    _statusReads.dropAll();
  }

  @override
  Future<void> cancelGame(String id) async {
    cancelled.add(id);

    await _cancels.send();

    if (isCancelRefused) throw Exception('the game has already started');
  }

  @override
  Future<Game> getGameById(String id) async {
    statusReads++;

    await _statusReads.send();

    if (!statuses.containsKey(id)) return _game(id, .waiting);

    final status = statuses[id];

    if (status == null) throw _notFound(id);

    return _game(id, status);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName} is out of scope here');
}

/// The search as far as a held grant leaves it.
class _Matchmaking implements MatchmakingRepository {
  _Matchmaking({Completer<void>? cancelGate})
    : _cancels = _Requests(cancelGate);

  final _Requests _cancels;

  int cancels = 0;

  /// How many requests disposing the repository dropped mid-flight.
  int get dropped => _cancels.dropped;

  /// Nothing listens to the repository any more, and riverpod lets it go.
  void dispose() => _cancels.dropAll();

  @override
  Future<MatchmakingState> cancelSearch() async {
    cancels++;

    await _cancels.send();

    return MatchmakingState.idle;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName} is out of scope here');
}

Game _game(String id, LobbyStatus status) =>
    Game.defaults().copyWith(id: id, status: status);

DioException _notFound(String id) {
  final request = RequestOptions(path: '/lobby/$id');

  return DioException(
    requestOptions: request,
    type: .badResponse,
    response: Response<dynamic>(requestOptions: request, statusCode: 404),
  );
}

/// One app: the capture devices, the lobby and the search behind a container
/// with a signed-in player.
///
/// The lobby and the search repositories are built and disposed as riverpod
/// builds and disposes them, so a request whose repository nothing holds up is
/// dropped at the next frame, as the real ones' cancel tokens drop it.
class _App {
  _App({
    required this.devices,
    required this.lobby,
    required this.matchmaking,
  }) {
    container = ProviderContainer(
      overrides: [
        captureDevicesRepositoryProvider.overrideWithValue(devices),
        lobbyRepositoryProvider.overrideWith((ref) {
          ref.onDispose(lobby.dispose);

          return lobby;
        }),
        matchmakingRepositoryProvider.overrideWith((ref) {
          ref.onDispose(matchmaking.dispose);

          return matchmaking;
        }),
        currentUserProvider.overrideWith(
          (ref) async => ref.watch(_sessionProvider),
        ),
      ],
    );

    addTearDown(container.dispose);

    // Listened for the whole test, as bootstrap's eager initialization keeps
    // it in the app: riverpod pauses the listeners of a provider nobody
    // listens to, and the grant's own listener is how a sign-out is heard.
    container.listen(captureGrantProvider, (_, _) {});
  }

  final FakeCaptureDevices devices;
  final _Lobby lobby;
  final _Matchmaking matchmaking;

  late final ProviderContainer container;

  /// The signed-in player is known before anything is asked, as in the app.
  Future<void> start() async {
    await container.read(currentUserProvider.future);
    await pumpEventQueue();
  }

  CaptureGrantNotifier get notifier =>
      container.read(captureGrantProvider.notifier);

  CaptureGrant? get grant => container.read(captureGrantProvider);

  CaptureWithdrawal? get withdrawn => container.read(captureWithdrawnProvider);

  /// Asks in a click and returns the grant, failing the test on a refusal.
  Future<CaptureGrant> granted() async => _granted(await notifier.request());

  void signOut() => container.read(_sessionProvider.notifier).signOut();
}

Future<_App> _app({
  FakeCaptureDevices? devices,
  _Lobby? lobby,
  _Matchmaking? matchmaking,
}) async {
  final app = _App(
    devices: devices ?? FakeCaptureDevices(),
    lobby: lobby ?? _Lobby(),
    matchmaking: matchmaking ?? _Matchmaking(),
  );

  await app.start();

  return app;
}

CaptureGrant _granted(CaptureGrantOutcome outcome) => switch (outcome) {
  CaptureGranted(:final grant) => grant,
  CaptureRefused(:final refusal) => fail('expected a grant, got $refusal'),
};

CaptureRefusal _refused(CaptureGrantOutcome outcome) => switch (outcome) {
  CaptureRefused(:final refusal) => refusal,
  CaptureGranted(:final grant) => fail('expected a refusal, got $grant'),
};

/// The tracks [grant] still carries: a waiting seat or a search holds only the
/// screen.
List<LocalTrack> _tracksOf(CaptureGrant grant) => [
  ?grant.camera,
  ?grant.microphone,
  ?grant.screen,
];

void main() {
  test('a grant asked in the click is held, not released', () async {
    final app = await _app();

    final grant = await app.granted();

    await pumpEventQueue();

    expect(app.grant, grant);
    expect(app.grant?.seat, const CaptureSeat.pending());
    expect(_tracksOf(grant).where(app.devices.isStopped), isEmpty);
  });

  test('a second request while one is pending asks nothing more', () async {
    final app = await _app();

    final first = await app.granted();
    final second = await app.granted();

    expect(app.devices.asked, hasLength(3));
    expect(second, first);
  });

  test(
    'a second request while the first is still in the prompts opens no second picker',
    () async {
      final gate = Completer<void>();
      final app = await _app(devices: FakeCaptureDevices(screenGate: gate));

      final first = app.notifier.request();
      final second = app.notifier.request();

      expect(identical(first, second), isTrue);

      gate.complete();

      _granted(await first);

      expect(app.devices.asked, hasLength(3));
    },
  );

  test(
    'a pending grant whose screen was lost is not handed out again',
    () async {
      final app = await _app();

      final first = await app.granted();

      app.devices.endScreen();
      await pumpEventQueue();

      expect(app.grant?.isScreenLost, isTrue);

      final second = await app.granted();

      await pumpEventQueue();

      expect(_tracksOf(first).every(app.devices.isStopped), isTrue);
      expect(app.devices.asked, hasLength(6));
      expect(second.camera, isNot(same(first.camera)));
      expect(second.isScreenLost, isFalse);
    },
  );

  test(
    'a request while a grant belongs to another table is refused as held',
    () async {
      final app = await _app();

      await app.granted();

      app.notifier.holdFor(const .waiting('g1'));

      final refusal = _refused(await app.notifier.request());

      await pumpEventQueue();

      expect(refusal.isTableHeld, isTrue);
      expect(app.devices.asked, hasLength(3));
      expect(app.grant?.seat, const CaptureSeat.waiting('g1'));
      expect(_tracksOf(app.grant!).where(app.devices.isStopped), isEmpty);
    },
  );

  test('an unrecorded seat asks for nothing and holds nothing', () async {
    final app = await _app();
    bool? declared = true;

    final seating = await app.notifier.seat<String>(
      isRecordable: false,
      call: (screenCapable) async {
        declared = screenCapable;

        return 'g1';
      },
      seatOf: CaptureSeat.waiting,
    );

    expect(
      seating,
      isA<CaptureSeated<String>>().having((s) => s.result, 'result', 'g1'),
    );
    expect(declared, isNull);
    expect(app.grant, isNull);
    expect(app.devices.asked, isEmpty);
  });

  test('a refused grant never makes the call', () async {
    final app = await _app(devices: FakeCaptureDevices(isCameraGranted: false));
    var calls = 0;

    final seating = await app.notifier.seat<String>(
      isRecordable: true,
      call: (_) async {
        calls++;

        return 'g1';
      },
      seatOf: CaptureSeat.waiting,
    );

    expect(
      seating,
      isA<CaptureSeatRefused<String>>().having(
        (s) => s.refusal.missing,
        'missing',
        {CaptureSource.camera},
      ),
    );
    expect(calls, 0);
    expect(app.grant, isNull);
  });

  test('the seat the server took holds the grant', () async {
    final app = await _app();
    bool? declared;

    final seating = await app.notifier.seat<String>(
      isRecordable: true,
      call: (screenCapable) async {
        declared = screenCapable;

        return 'g2';
      },
      seatOf: CaptureSeat.waiting,
    );

    expect(
      seating,
      isA<CaptureSeated<String>>().having((s) => s.result, 'result', 'g2'),
    );
    expect(declared, isTrue);
    expect(app.grant?.seat, const CaptureSeat.waiting('g2'));
    expect(_tracksOf(app.grant!).where(app.devices.isStopped), isEmpty);
  });

  test('a seat the server refused lets a pending grant go', () async {
    final app = await _app();

    await expectLater(
      app.notifier.seat<String>(
        isRecordable: true,
        call: (_) => Future.error(fullTableHeldError()),
        seatOf: CaptureSeat.waiting,
      ),
      throwsA(isA<DioException>()),
    );
    await pumpEventQueue();

    expect(app.devices.opened.values.every(app.devices.isStopped), isTrue);
    expect(app.devices.opened, hasLength(3));
    expect(app.grant, isNull);
  });

  test(
    'a call that throws after its page is gone still lets the grant go',
    () async {
      final app = await _app();

      await expectLater(
        app.notifier.seat<String>(
          isRecordable: true,
          call: (_) async => throw StateError('ref disposed'),
          seatOf: CaptureSeat.waiting,
        ),
        throwsStateError,
      );
      await pumpEventQueue();

      expect(app.devices.opened.values.every(app.devices.isStopped), isTrue);
      expect(app.grant, isNull);
    },
  );

  test(
    "the held game's room takes the tracks, once, without stopping them",
    () async {
      final app = await _app();

      await app.granted();
      app.notifier.holdFor(const .seated('g1'));

      final held = app.grant;
      final handed = app.notifier.handOver('g1');

      await pumpEventQueue();

      expect(handed, isNotNull);
      expect(handed, held);
      expect(app.grant, isNull);
      expect(app.notifier.handOver('g1'), isNull);
      expect(_tracksOf(handed!).where(app.devices.isStopped), isEmpty);
    },
  );

  test("another game's room takes nothing", () async {
    final app = await _app();

    await app.granted();
    app.notifier.holdFor(const .seated('g1'));

    final held = app.grant;

    expect(app.notifier.handOver('g9'), isNull);
    expect(app.grant, held);
  });

  test(
    'a creator who stops sharing while waiting has the game withdrawn and is told',
    () async {
      final app = await _app();

      final grant = await app.granted();

      app.notifier.holdFor(const .waiting('g1'));
      app.devices.endScreen();
      await pumpEventQueue();

      expect(app.lobby.cancelled, ['g1']);
      expect(app.withdrawn, CaptureWithdrawal.lobbyGame);
      expect(app.devices.isStopped(grant.camera!), isTrue);
      expect(app.devices.isStopped(grant.microphone!), isTrue);
      expect(app.grant, isNull);
    },
  );

  test(
    'a screen that stops before the server answers withdraws the seat it is then held for',
    () async {
      final app = await _app();

      await app.granted();

      app.devices.endScreen();
      await pumpEventQueue();

      expect(app.lobby.cancelled, isEmpty);

      app.notifier.holdFor(const .waiting('g1'));
      await pumpEventQueue();

      expect(app.lobby.cancelled, ['g1']);
      expect(app.withdrawn, CaptureWithdrawal.lobbyGame);
      expect(app.grant, isNull);
    },
  );

  test(
    'a screen the browser ended while the camera was asked for is refused as missing, and nothing is held',
    () async {
      final app = await _app(
        devices: FakeCaptureDevices(isScreenEndedInPrompts: true),
      );

      final refusal = _refused(await app.notifier.request());

      await pumpEventQueue();

      expect(refusal.missing, {CaptureSource.screen});
      expect(refusal.isTableHeld, isFalse);
      expect(app.grant, isNull);
      expect(app.devices.opened, hasLength(3));
      expect(app.devices.opened.values.every(app.devices.isStopped), isTrue);

      // Nothing is held, so the next press asks again rather than being
      // refused as held.
      _refused(await app.notifier.request());

      expect(app.devices.asked, hasLength(6));
    },
  );

  test(
    'a waiting table whose screen ended in the prompts is refused before the server is asked',
    () async {
      final app = await _app(
        devices: FakeCaptureDevices(isScreenEndedInPrompts: true),
      );
      var calls = 0;

      final seating = await app.notifier.seat<String>(
        isRecordable: true,
        call: (_) async {
          calls++;

          return 'g1';
        },
        seatOf: CaptureSeat.waiting,
      );

      await pumpEventQueue();

      expect(
        seating,
        isA<CaptureSeatRefused<String>>().having(
          (s) => s.refusal.missing,
          'missing',
          {CaptureSource.screen},
        ),
      );
      expect(calls, 0);
      expect(app.lobby.cancelled, isEmpty);
      expect(app.withdrawn, isNull);
      expect(app.grant, isNull);
      expect(app.devices.opened.values.every(app.devices.isStopped), isTrue);
    },
  );

  test(
    'a Join whose screen ended in the prompts is refused, so no started game is sat at declared screen-capable without a screen',
    () async {
      final app = await _app(
        devices: FakeCaptureDevices(isScreenEndedInPrompts: true),
      );
      final declared = <bool?>[];

      final seating = await app.notifier.seat<String>(
        isRecordable: true,
        call: (screenCapable) async {
          declared.add(screenCapable);

          return 'g1';
        },
        seatOf: CaptureSeat.seated,
      );

      await pumpEventQueue();

      expect(
        seating,
        isA<CaptureSeatRefused<String>>().having(
          (s) => s.refusal.missing,
          'missing',
          {CaptureSource.screen},
        ),
      );
      expect(declared, isEmpty);
      expect(app.grant, isNull);
      expect(app.notifier.handOver('g1'), isNull);
      expect(app.devices.opened.values.every(app.devices.isStopped), isTrue);
    },
  );

  test(
    'a withdrawal that answers after its grant was replaced leaves the new grant alone',
    () async {
      final cancelGate = Completer<void>();
      final app = await _app(lobby: _Lobby(cancelGate: cancelGate));

      await app.granted();
      app.notifier.holdFor(const .waiting('g1'));
      app.devices.endScreen();
      await pumpEventQueue();
      await app.notifier.releaseFor('g1');

      final replacement = await app.granted();

      cancelGate.complete();
      await pumpEventQueue();

      expect(app.withdrawn, CaptureWithdrawal.lobbyGame);
      expect(app.grant, replacement);
      expect(_tracksOf(replacement).where(app.devices.isStopped), isEmpty);
    },
  );

  test('a withdrawal the server refuses announces nothing', () async {
    final app = await _app(lobby: _Lobby(isCancelRefused: true));

    await app.granted();

    app.notifier.holdFor(const .waiting('g1'));
    app.devices.endScreen();
    await pumpEventQueue();

    expect(app.lobby.cancelled, ['g1']);
    expect(app.withdrawn, isNull);
    expect(app.grant, isNull);
  });

  test('a search that loses its screen is left and the player told', () async {
    final app = await _app();

    final grant = await app.granted();

    app.notifier.holdFor(const .searching());
    app.devices.endScreen();
    await pumpEventQueue();

    expect(app.matchmaking.cancels, 1);
    expect(app.withdrawn, CaptureWithdrawal.search);
    expect(_tracksOf(grant).every(app.devices.isStopped), isTrue);
    expect(app.grant, isNull);
  });

  test('releasing for a game the grant is not held for keeps it', () async {
    final app = await _app();

    await app.granted();

    app.notifier.holdFor(const .waiting('g1'));

    final held = app.grant;

    await app.notifier.releaseFor('g9');
    await pumpEventQueue();

    expect(app.grant, held);
    expect(_tracksOf(held!).where(app.devices.isStopped), isEmpty);
  });

  test('a waiting seat whose game was cancelled elsewhere is let go', () async {
    final app = await _app();

    app.lobby.statuses['g1'] = .canceled;

    final grant = await app.granted();

    app.notifier.holdFor(const .waiting('g1'));
    await app.notifier.recheckWaiting();
    await pumpEventQueue();

    expect(_tracksOf(grant).every(app.devices.isStopped), isTrue);
    expect(app.grant, isNull);
    expect(app.withdrawn, isNull);
    expect(app.lobby.cancelled, isEmpty);
  });

  test('a waiting seat whose game started is kept for its room', () async {
    final app = await _app();

    app.lobby.statuses['g1'] = .accepted;

    await app.granted();

    app.notifier.holdFor(const .waiting('g1'));

    final held = app.grant;

    await app.notifier.recheckWaiting();
    await pumpEventQueue();

    expect(app.grant, held);
    expect(_tracksOf(held!).where(app.devices.isStopped), isEmpty);
  });

  test('a held-table refusal re-checks the table it is held for', () async {
    final app = await _app();

    app.lobby.statuses['g1'] = null;

    final grant = await app.granted();

    app.notifier.holdFor(const .waiting('g1'));

    final refusal = _refused(await app.notifier.request());

    expect(refusal.isTableHeld, isTrue);

    await pumpEventQueue();

    expect(app.grant, isNull);
    expect(_tracksOf(grant).every(app.devices.isStopped), isTrue);

    await app.granted();

    expect(app.devices.asked, hasLength(6));
  });

  test('signing out lets the grant go', () async {
    final app = await _app();

    final grant = await app.granted();

    app.notifier.holdFor(const .waiting('g1'));
    app.signOut();
    await pumpEventQueue();

    expect(_tracksOf(grant).every(app.devices.isStopped), isTrue);
    expect(app.grant, isNull);
  });

  test(
    'the cancel that withdraws a table is not dropped when nothing else keeps the lobby up',
    () async {
      final cancelGate = Completer<void>();
      final app = await _app(lobby: _Lobby(cancelGate: cancelGate));

      await app.granted();
      app.notifier.holdFor(const .waiting('g1'));
      app.devices.endScreen();

      // The frames in which a repository nothing listens to is disposed.
      await pumpEventQueue();

      expect(app.lobby.cancelled, ['g1']);

      cancelGate.complete();
      await pumpEventQueue();

      expect(app.lobby.dropped, 0);
      expect(app.withdrawn, CaptureWithdrawal.lobbyGame);
      expect(app.grant, isNull);
    },
  );

  test(
    'leaving a search is not dropped when nothing else keeps matchmaking up',
    () async {
      final cancelGate = Completer<void>();
      final app = await _app(matchmaking: _Matchmaking(cancelGate: cancelGate));

      await app.granted();
      app.notifier.holdFor(const .searching());
      app.devices.endScreen();
      await pumpEventQueue();

      expect(app.matchmaking.cancels, 1);

      cancelGate.complete();
      await pumpEventQueue();

      expect(app.matchmaking.dropped, 0);
      expect(app.withdrawn, CaptureWithdrawal.search);
      expect(app.grant, isNull);
    },
  );

  test(
    'a re-check is not dropped when nothing else keeps the lobby up',
    () async {
      final statusGate = Completer<void>();
      final app = await _app(lobby: _Lobby(statusGate: statusGate));

      app.lobby.statuses['g1'] = .canceled;

      final grant = await app.granted();

      app.notifier.holdFor(const .waiting('g1'));

      final recheck = app.notifier.recheckWaiting();

      await pumpEventQueue();
      statusGate.complete();
      await recheck;
      await pumpEventQueue();

      expect(app.lobby.dropped, 0);
      expect(app.grant, isNull);
      expect(_tracksOf(grant).every(app.devices.isStopped), isTrue);
    },
  );

  testWidgets(
    'a waiting table is asked about every minute, and one cancelled elsewhere is let go within the minute',
    (tester) async {
      final app = _App(
        devices: FakeCaptureDevices(),
        lobby: _Lobby(),
        matchmaking: _Matchmaking(),
      );

      // Not through _app(): its pumpEventQueue waits on a clock that a widget
      // test only moves through pump.
      await app.container.read(currentUserProvider.future);

      final grant = _granted(await app.notifier.request());

      app.notifier.holdFor(const .waiting('g1'));
      await tester.pump(const Duration(seconds: 60));
      await tester.pump();

      expect(app.lobby.statusReads, 1);
      expect(app.grant?.seat, const CaptureSeat.waiting('g1'));

      app.lobby.statuses['g1'] = .canceled;
      await tester.pump(const Duration(seconds: 59));

      expect(app.lobby.statusReads, 1);
      expect(app.grant?.seat, const CaptureSeat.waiting('g1'));

      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      expect(app.lobby.statusReads, 2);
      expect(app.grant, isNull);
      expect(_tracksOf(grant).every(app.devices.isStopped), isTrue);
    },
  );

  testWidgets(
    'a waiting table whose game started is kept and asked about no more',
    (tester) async {
      final app = _App(
        devices: FakeCaptureDevices(),
        lobby: _Lobby(),
        matchmaking: _Matchmaking(),
      );

      // Not through _app(), as in the minute's re-check above.
      await app.container.read(currentUserProvider.future);

      app.lobby.statuses['g1'] = .accepted;

      _granted(await app.notifier.request());

      app.notifier.holdFor(const .waiting('g1'));
      await tester.pump(const Duration(seconds: 60));
      await tester.pump();

      expect(app.lobby.statusReads, 1);
      expect(app.grant?.seat, const CaptureSeat.waiting('g1'));

      // A started game reads as accepted for good: another minute asks
      // nothing new.
      await tester.pump(const Duration(seconds: 60));
      await tester.pump();

      expect(app.lobby.statusReads, 1);
      expect(app.grant?.seat, const CaptureSeat.waiting('g1'));
      expect(_tracksOf(app.grant!).where(app.devices.isStopped), isEmpty);
    },
  );

  test(
    'a seat asked for while another is with the server is refused as held, and the first keeps its grant',
    () async {
      final app = await _app();
      final answer = Completer<String>();
      var secondCalls = 0;

      final first = app.notifier.seat<String>(
        isRecordable: true,
        call: (_) => answer.future,
        seatOf: CaptureSeat.waiting,
      );

      await pumpEventQueue();

      // The bell's Accept, pressed while Start the battle's create is still in
      // flight: were it handed the same grant, its 409 would let the grant go
      // under the table the create is about to seat.
      final second = await app.notifier.seat<String>(
        isRecordable: true,
        call: (_) async {
          secondCalls++;

          throw fullTableHeldError();
        },
        seatOf: CaptureSeat.seated,
      );

      answer.complete('g1');
      await first;
      await pumpEventQueue();

      expect(
        second,
        isA<CaptureSeatRefused<String>>().having(
          (s) => s.refusal.isTableHeld,
          'isTableHeld',
          isTrue,
        ),
      );
      expect(secondCalls, 0);
      expect(app.devices.asked, hasLength(3));
      expect(app.grant?.seat, const CaptureSeat.waiting('g1'));
      expect(_tracksOf(app.grant!).where(app.devices.isStopped), isEmpty);
    },
  );

  test(
    'a request while a seat is with the server is refused as held',
    () async {
      final app = await _app();
      final answer = Completer<String>();

      final seating = app.notifier.seat<String>(
        isRecordable: true,
        call: (_) => answer.future,
        seatOf: CaptureSeat.waiting,
      );

      await pumpEventQueue();

      final refusal = _refused(await app.notifier.request());

      answer.complete('g1');
      await seating;

      expect(refusal.isTableHeld, isTrue);
      expect(app.devices.asked, hasLength(3));
      expect(app.grant?.seat, const CaptureSeat.waiting('g1'));
    },
  );

  test(
    'a second seat while the screen picker is still open opens nothing and is refused as held',
    () async {
      final gate = Completer<void>();
      final app = await _app(devices: FakeCaptureDevices(screenGate: gate));
      var secondCalls = 0;

      final first = app.notifier.seat<String>(
        isRecordable: true,
        call: (_) async => 'g1',
        seatOf: CaptureSeat.waiting,
      );

      final second = app.notifier.seat<String>(
        isRecordable: true,
        call: (_) async {
          secondCalls++;

          return 'g2';
        },
        seatOf: CaptureSeat.waiting,
      );

      expect(app.devices.asked, [CaptureSource.screen]);

      gate.complete();
      await first;

      expect(
        await second,
        isA<CaptureSeatRefused<String>>().having(
          (s) => s.refusal.isTableHeld,
          'isTableHeld',
          isTrue,
        ),
      );
      expect(secondCalls, 0);
      expect(app.devices.asked, hasLength(3));
      expect(app.grant?.seat, const CaptureSeat.waiting('g1'));
    },
  );

  test('a seat the server refused leaves the next one free to ask', () async {
    final app = await _app();

    await expectLater(
      app.notifier.seat<String>(
        isRecordable: true,
        call: (_) => Future.error(fullTableHeldError()),
        seatOf: CaptureSeat.waiting,
      ),
      throwsA(isA<DioException>()),
    );

    final seating = await app.notifier.seat<String>(
      isRecordable: true,
      call: (_) async => 'g2',
      seatOf: CaptureSeat.waiting,
    );

    expect(seating, isA<CaptureSeated<String>>());
    expect(app.devices.asked, hasLength(6));
    expect(app.grant?.seat, const CaptureSeat.waiting('g2'));
  });

  test(
    'a grant a seat is taking is not let go by an abandon from elsewhere',
    () async {
      final app = await _app();
      final answer = Completer<String>();

      // Asked outside any seat, then taken up by one.
      await app.granted();

      final seating = app.notifier.seat<String>(
        isRecordable: true,
        call: (_) => answer.future,
        seatOf: CaptureSeat.waiting,
      );

      await pumpEventQueue();
      await app.notifier.abandon();

      answer.complete('g1');
      await seating;
      await pumpEventQueue();

      expect(app.devices.asked, hasLength(3));
      expect(app.grant?.seat, const CaptureSeat.waiting('g1'));
      expect(_tracksOf(app.grant!).where(app.devices.isStopped), isEmpty);
    },
  );

  test(
    'a waiting seat keeps only the screen — camera and microphone stop at once',
    () async {
      final app = await _app();

      await app.granted();
      app.notifier.holdFor(const .waiting('g1'));
      await pumpEventQueue();

      final camera = app.devices.opened[CaptureSource.camera]!;
      final microphone = app.devices.opened[CaptureSource.microphone]!;
      final screen = app.devices.opened[CaptureSource.screen]!;

      expect(app.devices.isStopped(camera), isTrue);
      expect(app.devices.isStopped(microphone), isTrue);
      expect(app.devices.isStopped(screen), isFalse);
      expect(app.grant?.seat, const CaptureSeat.waiting('g1'));

      // Its room is handed only what is still live: the screen. The room
      // opens the camera and the microphone itself when the game starts.
      final handed = app.notifier.handOver('g1');

      expect(handed?.screen, same(screen));
      expect(handed?.isScreenCapable, isTrue);
      expect(_tracksOf(handed!), [screen]);
    },
  );

  test('a search keeps only the screen', () async {
    final app = await _app();

    await app.granted();
    app.notifier.holdFor(const .searching());
    await pumpEventQueue();

    final camera = app.devices.opened[CaptureSource.camera]!;
    final microphone = app.devices.opened[CaptureSource.microphone]!;
    final screen = app.devices.opened[CaptureSource.screen]!;

    expect(app.devices.isStopped(camera), isTrue);
    expect(app.devices.isStopped(microphone), isTrue);
    expect(app.devices.isStopped(screen), isFalse);
    expect(app.grant?.seat, const CaptureSeat.searching());
    expect(_tracksOf(app.grant!), [screen]);
  });

  test('a seated grant keeps all three for its room', () async {
    final app = await _app();

    await app.granted();
    app.notifier.holdFor(const .seated('g1'));
    await pumpEventQueue();

    final handed = app.notifier.handOver('g1');

    expect(app.devices.opened.values.where(app.devices.isStopped), isEmpty);
    expect(handed?.camera, same(app.devices.opened[CaptureSource.camera]));
    expect(
      handed?.microphone,
      same(app.devices.opened[CaptureSource.microphone]),
    );
    expect(handed?.screen, same(app.devices.opened[CaptureSource.screen]));
  });
}
