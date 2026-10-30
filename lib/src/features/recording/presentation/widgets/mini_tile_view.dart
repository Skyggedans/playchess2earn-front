import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/mini_tile_state.dart';

/// `.mgh-vid` — one player's square camera tile on the compact tiers, drawn
/// from its [state] alone so every state can be seen without a LiveKit room.
///
/// The mockup draws the hidden and camera-off tiles with a dashed edge; this
/// one is solid in the same colours, as nothing else in the app dashes.
class MiniTileView extends StatelessWidget {
  const MiniTileView({
    super.key,
    required this.state,
    required this.name,
    required this.size,
    this.badgeSize = 14,
    this.isMicOn = true,
    this.isSpeaking = false,
    this.video,
    this.onTap,
    this.onShow,
  });

  final MiniTileState state;

  /// Whose tile this is: the initials when there is no feed to show.
  final String name;

  final double size;

  /// The microphone badge's edge: the mockup's 14, 18 on a tablet.
  final double badgeSize;

  final bool isMicOn;

  /// The green ring, while the player is talking.
  final bool isSpeaking;

  /// The camera itself, for a [MiniTileState.live] tile; a spinner stands in
  /// while the subscription has no track yet.
  final Widget? video;

  /// A tap on a live tile.
  final VoidCallback? onTap;

  /// A tap on a tile this viewer hid: brings the feeds back.
  final VoidCallback? onShow;

  @override
  Widget build(BuildContext context) {
    final isLive = state == .live;

    final tile = Container(
      width: size,
      height: size,
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(
        color: Palette.navyVideoTile,
        border: Border.all(
          color: state == .cameraOff
              ? Palette.red.withValues(alpha: 0.4)
              : Palette.lineStrong,
        ),
        borderRadius: BorderRadius.circular(9),
        boxShadow: isLive && isSpeaking
            ? [
                const BoxShadow(color: Palette.green, spreadRadius: 2),
                BoxShadow(
                  color: Palette.green.withValues(alpha: 0.7),
                  blurRadius: 9,
                  spreadRadius: -1,
                ),
              ]
            : null,
      ),
      child: switch (state) {
        .live => Stack(
          fit: .expand,
          children: [
            video ?? _Spinner(size: size),
            Positioned(
              left: 2,
              bottom: 2,
              child: _MicBadge(isOn: isMicOn, size: badgeSize),
            ),
          ],
        ),
        .cameraOff => _Eye(size: size, color: Palette.red),
        .hiddenByMe => _Eye(size: size, color: Palette.inkFaint),
        .keptPrivate => _Lock(size: size),
        .unavailable => _Initials(name: name),
        .connecting => _Spinner(size: size),
      },
    );

    final onPressed = switch (state) {
      .live => onTap,
      .hiddenByMe => onShow,
      _ => null,
    };

    if (onPressed == null) return tile;

    return GestureDetector(onTap: onPressed, behavior: .opaque, child: tile);
  }
}

class _Eye extends StatelessWidget {
  const _Eye({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Icon(
        Icons.visibility_off_outlined,
        size: size * 0.42,
        color: color,
      ),
    );
  }
}

/// A player who keeps their video from spectators: a lock, with the reason
/// in its tooltip, since the tile has no room for the sentence.
class _Lock extends StatelessWidget {
  const _Lock({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: context.t.recording.videoPanel.keptPrivate,
      child: Center(
        child: Icon(
          Icons.lock_outline,
          size: size * 0.42,
          color: Palette.inkFaint,
        ),
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: size * 0.4,
        height: size * 0.4,
        child: const CircularProgressIndicator(
          strokeWidth: 2,
          color: Palette.inkDim,
        ),
      ),
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        name.isEmpty ? '' : name.characters.first.toUpperCase(),
        style: AppText.captionStrong.copyWith(color: Palette.inkDim),
      ),
    );
  }
}

/// The microphone's state in the tile's corner: red when it is off.
class _MicBadge extends StatelessWidget {
  const _MicBadge({required this.isOn, required this.size});

  final bool isOn;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isOn ? Palette.navy1.withValues(alpha: 0.8) : Palette.red,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Icon(
        isOn ? Icons.mic : Icons.mic_off,
        size: size * 0.64,
        color: Colors.white,
      ),
    );
  }
}
