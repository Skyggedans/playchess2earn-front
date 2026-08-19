import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'home_marketing_provider.g.dart';

/// Whether the home page shows its marketing sections (why-play, stats,
/// mission). The live-games block and the footer are never hidden: the first is
/// live content and the second carries navigation and legal links.
///
/// Kept alive so the choice survives leaving the page, and deliberately not
/// persisted — a reload starts from the full page again.
@Riverpod(keepAlive: true)
class MarketingSectionsExpanded extends _$MarketingSectionsExpanded {
  @override
  bool build() => true;

  void toggle() {
    state = !state;
  }
}
