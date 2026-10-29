/// The app's baked-in UI zoom, as a number the ladder can be written against.
///
/// The app wraps its whole tree in a `GlobalUiScale` that lays the layout out
/// in a space divided by this and scales the result back up to fill the window
/// — a browser zoom, applied once, to text, icons, fixed sizes and the board
/// alike. Everything downstream therefore measures the *shrunken* space: a 390
/// phone reaches a widget as 325 logical pixels, a 1440 desktop as 1200.
///
/// It lives here, in the package that owns the width ladder, because the ladder
/// is the thing that has to agree with it. [Breakpoints] states each rung as
/// the mockup's real-pixel number divided by this constant, so changing the
/// zoom moves every rung with it and the two cannot drift apart — which is the
/// failure this constant exists to make impossible. `GlobalUiScale.factor`
/// reads it rather than keeping a second copy.
const double uiZoom = 1.2;

/// The logical width a layout sees when the window is [windowWidth] wide.
double logicalWidth(double windowWidth) => windowWidth / uiZoom;
