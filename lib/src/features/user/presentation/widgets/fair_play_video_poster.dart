import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/domain/fair_play_video.dart';
import 'package:playchess2earn/src/features/user/presentation/widgets/fair_play_video_frame.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/features/user/presentation/widgets/fair_play_video_frame_web.dart';
import 'package:url_launcher/url_launcher.dart';

/// The fair-play explainer video (EG-887) as a poster: YouTube's thumbnail at
/// 16:9 under a play button and a "Play video · 3:59" label, with the video's
/// title and a line on what it covers below.
///
/// Nothing of YouTube's player loads until the visitor taps. On the web the
/// tap swaps the poster for the player from youtube-nocookie.com, set to
/// autoplay because the tap was the request to play; off the web it opens the
/// watch page through [openWatchPage].
class FairPlayVideoPoster extends HookWidget {
  const FairPlayVideoPoster({
    super.key,
    this.isWeb = kIsWeb,
    this.openWatchPage = _openExternally,
  });

  /// Which half runs — a parameter so a VM test can drive the web one.
  final bool isWeb;

  final Future<void> Function(Uri uri) openWatchPage;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.fairPlayPage.video;
    final isPlaying = useState(false);

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        ClipRRect(
          borderRadius: AppRadii.brLg,
          child: isPlaying.value
              ? const AspectRatio(
                  key: E2eKeys.fairPlayVideoPlayer,
                  aspectRatio: 16 / 9,
                  child: FairPlayVideoFrame(
                    src: FairPlayVideo.autoplayEmbedUrl,
                  ),
                )
              : _Poster(
                  label: t.play(duration: FairPlayVideo.duration),
                  onTap: () {
                    if (isWeb) {
                      isPlaying.value = true;

                      return;
                    }

                    openWatchPage(Uri.parse(FairPlayVideo.watchUrl));
                  },
                ),
        ),
        const SizedBox(height: 12),
        Text(FairPlayVideo.title, style: AppText.bodyBold),
        const SizedBox(height: 4),
        Text(t.caption, style: AppText.caption.copyWith(height: 1.45)),
      ],
    );
  }
}

Future<void> _openExternally(Uri uri) async {
  await launchUrl(uri, mode: .externalApplication);
}

/// The thumbnail under a dimming wash, a play button and the label — one tap
/// target.
class _Poster extends StatelessWidget {
  const _Poster({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      key: E2eKeys.fairPlayVideoPoster,
      aspectRatio: 16 / 9,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: Palette.navy2,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              fit: .expand,
              children: [
                Image.network(
                  FairPlayVideo.thumbnailUrl,
                  fit: .cover,
                  // i.ytimg.com is another origin, and under CanvasKit
                  // `Image.network` fetches bytes and needs a CORS header; an
                  // <img> element needs none.
                  webHtmlElementStrategy: .fallback,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
                // The page's own navy, so the button reads on any frame.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Palette.navy1.withValues(alpha: 0.2),
                        Palette.navy1.withValues(alpha: 0.6),
                      ],
                    ),
                  ),
                ),
                Column(
                  mainAxisAlignment: .center,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: Palette.yellow,
                        shape: .circle,
                        boxShadow: [
                          BoxShadow(color: Palette.yellowGlow, blurRadius: 24),
                        ],
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        size: 40,
                        color: Palette.onPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        label,
                        textAlign: .center,
                        style: AppText.captionStrong.copyWith(
                          color: Palette.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
