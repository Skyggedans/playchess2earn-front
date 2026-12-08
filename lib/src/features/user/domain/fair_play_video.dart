/// The explainer at the top of `/fair-play` (EG-887): how money is held, how
/// cheating is fought and where that protection ends.
///
/// The backend's SSI head describes the same video as a schema.org
/// VideoObject (`FAIR_PLAY_VIDEO` in `SeoService.kt`); change the two together.
abstract final class FairPlayVideo {
  static const id = 'pwswQLXS2a8';

  /// The video's own title on YouTube — a name, so it is not translated.
  static const title =
      'How PlayInChess Works: Fair Play, Anti-Cheat & Payments';

  /// The running time as the poster shows it.
  static const duration = '3:59';

  static const thumbnailUrl = 'https://i.ytimg.com/vi/$id/maxresdefault.jpg';

  /// YouTube's privacy-enhanced host: no cookie until the visitor plays.
  static const embedUrl = 'https://www.youtube-nocookie.com/embed/$id';

  /// What the poster swaps in on a tap — the tap was the request to play.
  static const autoplayEmbedUrl = '$embedUrl?autoplay=1';

  static const watchUrl = 'https://www.youtube.com/watch?v=$id';
}
