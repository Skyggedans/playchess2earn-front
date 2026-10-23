/// The product's width ladder, lifted from the design mockups in `design/`.
///
/// Every structural layout decision in the app picks one of these — the sin the
/// ladder exists to prevent is the *same* decision being made with three
/// different numbers (the shell collapsing at one width, the body splitting at
/// another, the marketing bands at a third).
///
/// **Comparison convention** mirrors CSS `@media (max-width: …)`: a breakpoint
/// names the widest viewport that still gets the *narrower* treatment, so the
/// test is `width <= Breakpoints.x`.
///
/// **Which width to compare** — see the source rule:
/// * Window ([MediaQuery.sizeOf]) only for shell / page-tier decisions, where
///   the question really is "what kind of device is this".
/// * Otherwise the widget's own area ([LayoutBuilder] — `AdaptiveArea`,
///   `AdaptiveColumns`), so a block nested in a narrow pane behaves by its
///   place rather than by the window around it.
///
/// The rungs are stated in viewport terms, the way the mockups' media queries
/// are. Comparing one against a content area shifts it by the page gutter — a
/// deliberate trade: behaving by your own room is worth more than matching the
/// mockup's arithmetic to the pixel, and the shift is smaller than the snapping
/// tolerance below.
///
/// Mockup values that fall between two rungs (640, 820, 880, 1080, 1100…) snap
/// to the nearest one. Where snapping would visibly hurt, keep a documented
/// local constant instead of bending the ladder.
abstract final class Breakpoints {
  /// Smallest phones. Optional glyphs, captions and secondary tiles drop out,
  /// grids fall to a single column. (mockups: 430 / 460)
  static const double tinyPhone = 460;

  /// Phone chrome tightens: inner rows stack, dense clusters shrink.
  /// (mockups: 520 / 560)
  static const double smallPhone = 560;

  /// The phone tier itself — page-level tab bars, single-column pages.
  /// (mockups: 680 / 700 / 720)
  static const double phone = 720;

  /// Tablet: dense tables reflow to cards, 2-up grids fall to one column.
  /// (mockups: 820 / 860 / 880)
  static const double tablet = 860;

  /// Content stops stacking and goes side by side. (mockups: 980)
  static const double laptop = 980;

  /// The desktop tier of the game page. (mockups: 1000 / 1024 / 1100)
  static const double desktop = 1024;

  /// Wide desktop: 3-up grids earn their third column, and shell navigation
  /// goes inline — above this rung the app bar carries the main menu, below it
  /// a burger and a drawer. The menu moved up from [desktop] once the bar was
  /// measured: it wants 1106 logical px with nothing shrunk (EG-91).
  /// (mockups: 1080 / 1140 / 1180 / 1240)
  static const double wide = 1180;
}
