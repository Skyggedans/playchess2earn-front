import 'package:pc2e_responsive/ui_zoom.dart';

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
///
/// ## Every rung here is a LOGICAL width. Its real-pixel twin is 1.2x it.
///
/// Do not "restore" these to the round CSS numbers in the comments — that is
/// the bug this ladder was fixed for (EG-375 / EG-632), not a typo. The app
/// lays out inside a [uiZoom] zoom, so what a widget measures is the window
/// divided by 1.2: an 834 iPad arrives as 695, a 1440 desktop as 1200. A rung
/// written as the mockup's own number therefore fired 1.2x too late in real
/// pixels — the burger at a real 1229 rather than the designed 1024, two
/// columns at 1176 rather than 980 — and an iPad took the *phone* treatment.
///
/// So each rung is written as the mockup's real-pixel number over [uiZoom],
/// which keeps the CSS value legible in the source and still hands the
/// comparison a logical one — every rung but [wide], which was never a mockup
/// number and is documented on the spot. Compare them against a logical width — a
/// `MediaQuery.sizeOf` or a `LayoutBuilder` inside the app — never against a
/// raw window width you measured yourself.
///
/// A local constant taken straight from a CSS rule needs the same division; a
/// handful of them in `features/home` do it, and are marked. Caps are *not*
/// rungs and are not divided: `AppLayout.contentMaxWidth` and the home
/// column's 680 say how wide content may grow, and narrowing those is a
/// redesign rather than an alignment.
abstract final class Breakpoints {
  /// Smallest phones. Optional glyphs, captions and secondary tiles drop out,
  /// grids fall to a single column. (mockups: 430 / 460)
  static const double tinyPhone = 460 / uiZoom;

  /// Phone chrome tightens: inner rows stack, dense clusters shrink.
  /// (mockups: 520 / 560)
  static const double smallPhone = 560 / uiZoom;

  /// The phone tier itself — page-level tab bars, single-column pages.
  /// (mockups: 680 / 700 / 720)
  static const double phone = 720 / uiZoom;

  /// Tablet: dense tables reflow to cards, 2-up grids fall to one column.
  /// (mockups: 820 / 860 / 880)
  static const double tablet = 860 / uiZoom;

  /// Content stops stacking and goes side by side. (mockups: 980)
  static const double laptop = 980 / uiZoom;

  /// The desktop tier of the game page. (mockups: 1000 / 1024 / 1100)
  static const double desktop = 1024 / uiZoom;

  /// Wide desktop: 3-up grids earn their third column, and shell navigation
  /// goes inline — above this rung the app bar carries the main menu, below it
  /// a burger and a drawer. The menu moved up from [desktop] once the bar was
  /// measured: it wants 1106 logical px with nothing shrunk (EG-91).
  /// (mockups: 1080 / 1140 / 1180 / 1240)
  ///
  /// ## The one rung NOT divided by [uiZoom]. Do not "finish the job" here.
  ///
  /// Every other rung is a mockup number in real pixels, so dividing it is
  /// what makes it fire where the design says. This one is **already a
  /// logical measurement**: EG-91 measured the bar itself and found it wants
  /// 1106 logical px. `1180 / 1.2` is 983, below that — dividing it hands the
  /// inline nav less room than it needs, the bar's `FittedBox` swallows the
  /// shortfall, and the brand is scaled down to pay for the links. That is
  /// precisely the defect EG-91 fixed, and `main_scaffold_header_fit_test`
  /// catches it by measuring the drawn `BrandPawn` rather than by looking for
  /// an overflow there is none of. The game page's three-column grid wants
  /// this width for the same kind of reason: two 300-logical rails and the
  /// wide info bar do not fit in 983.
  ///
  /// The cost is known and accepted (EG-632): the burger gives way to the
  /// inline nav at a real ~1416 rather than the designed 1180, so the shell's
  /// own rung keeps the gap EG-375 describes while every other rung closes
  /// it. Closing this one means making the bar and that grid fit in 983
  /// logical first — a design change, not an alignment.
  static const double wide = 1180;
}
