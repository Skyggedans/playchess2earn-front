import 'dart:async';

import 'package:chessground/chessground.dart' as cg;
import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/features/settings/integration/board_appearance.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'board_images.g.dart';

/// The signed-in player's board images, decoded ahead of the first board that
/// needs them (EG-810).
///
/// A chessground board draws a piece only once its image is in
/// [cg.ChessgroundImages], and loads what is missing when it is first built.
/// The "My games" popover builds its thumbnail during its own 200 ms open, so a
/// session that had shown no board yet fetched and decoded the whole piece set
/// right then — on the web, on the main thread — and the menu came up with
/// empty squares and a stutter. Watched for the whole session, so the pieces,
/// the highlight images and a textured theme's background are decoded once,
/// as soon as the player and their settings are known, and again only when
/// the player picks another set or theme.
///
/// A failed load is no failure here: the board still loads what it is missing
/// itself, as it did before.
@Riverpod(keepAlive: true)
Future<void> runningGamesBoardImages(Ref ref) async {
  final user = ref.watch(currentUserProvider).value;

  if (user == null) return;

  final appearance = ref.watch(boardAppearanceProvider);

  try {
    await _load(appearance);
  } catch (_) {
    // The board falls back to its own loading.
  }
}

Future<void> _load(BoardAppearance appearance) {
  final dpr =
      WidgetsBinding.instance.platformDispatcher.implicitView?.devicePixelRatio;

  final scheme = appearance.colorScheme;
  final images = cg.ChessgroundImages.instance;

  return Future.wait<void>([
    images.loadAll(appearance.pieceAssets, devicePixelRatio: dpr),
    for (final highlight in [scheme.lastMove.image, scheme.selected.image])
      if (highlight != null) images.load(highlight, devicePixelRatio: dpr),
    if (scheme.background case cg.ImageChessboardBackground(:final image))
      _precache(image, dpr),
  ]);
}

/// [precacheImage] without a context: a textured background is an ordinary
/// [Image], so it is drawn from the [ImageCache] rather than chessground's.
Future<void> _precache(ImageProvider image, double? dpr) {
  final completer = Completer<void>();
  final stream = image.resolve(ImageConfiguration(devicePixelRatio: dpr));

  late final ImageStreamListener listener;

  listener = ImageStreamListener(
    (_, _) {
      completer.complete();
      stream.removeListener(listener);
    },
    onError: (_, _) {
      completer.complete();
      stream.removeListener(listener);
    },
  );

  stream.addListener(listener);

  return completer.future;
}
