import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';

/// How far an arrow travels, as a share of the strip's own width.
const double _arrowStep = 0.8;

/// The width the content fades over at a cut edge.
const double _fadeWidth = 28;

/// A row of items that is wider than its box — and that a mouse can actually
/// reach the far end of.
///
/// A bare horizontal [SingleChildScrollView] cannot be, on any desktop:
///
/// * Flutter hands a horizontal [Scrollable] only `scrollDelta.dx`, and a
///   wheel without a horizontal tilt sends none, so turning it scrolls the
///   page behind the strip instead. Axes flip only while shift is held.
/// * The default `dragDevices` is the touch-like set, so the strip cannot be
///   dragged with a mouse either.
/// * [MaterialScrollBehavior] draws no scrollbar on a horizontal axis.
///
/// What was left was shift+wheel and a trackpad swipe, neither of which
/// anything on screen suggests — and the strip was cut mid-item with no sign
/// that there was more past the edge (EG-664). This widget supplies the four
/// things that were missing: the wheel mapping, mouse drag, a fade and an
/// arrow at each cut edge (on hover-capable hosts only, since touch never
/// fires `onEnter` and can swipe anyway), and bringing [selected] into view.
class HStrip extends HookWidget {
  const HStrip({
    super.key,
    required this._children,
    this._selected,
    this._padding = EdgeInsets.zero,
    this._spacing = 0,
  });

  final List<Widget> _children;

  /// Index of the selected item. When it changes, that item is brought into
  /// view — by the shortest move, so an item already on screen stays put.
  final int? _selected;

  /// Padding inside the scrolled content, so the first and last items clear
  /// the edges the way a card's own padding would.
  final EdgeInsets _padding;

  /// Gap between items.
  final double _spacing;

  @override
  Widget build(BuildContext context) {
    final controller = useScrollController();
    final selectedKey = useMemoized(GlobalKey.new);
    final edges = useState(const (hasBefore: false, hasAfter: false));
    final hasHover = useHasHover();
    final inherited = ScrollConfiguration.of(context);

    // Scrolling a strip of tabs by dragging is what a mouse user reaches for
    // first, and nothing here is selectable text to conflict with it.
    //
    // Memoised because `Scrollable` rebuilds its `ScrollPosition` whenever the
    // inherited behaviour changes identity — and a `copyWith` per build is a
    // new object every time, which detaches the controller mid-animation and
    // left every programmatic scroll finishing where it started.
    final behavior = useMemoized(
      () => inherited.copyWith(dragDevices: PointerDeviceKind.values.toSet()),
      [inherited],
    );

    void syncEdges() {
      if (!controller.hasClients) return;

      final position = controller.position;

      final next = (
        hasBefore: position.extentBefore > 0.5,
        hasAfter: position.extentAfter > 0.5,
      );

      if (next != edges.value) edges.value = next;
    }

    // The metrics are only known after the first layout, and change again with
    // every resize — both arrive as notifications below, but the very first
    // frame of a strip nobody has touched needs this.
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) => syncEdges());

      return null;
    }, const []);

    useEffect(() {
      if (_selected == null) return null;

      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _reveal(controller, selectedKey),
      );

      return null;
    }, [_selected]);

    final scroller = Listener(
      onPointerSignal: (event) => _onPointerSignal(event, controller),
      child: ScrollConfiguration(
        behavior: behavior,
        child: SingleChildScrollView(
          controller: controller,
          scrollDirection: .horizontal,
          padding: _padding,
          child: Row(
            spacing: _spacing,
            children: _children.indexed
                .map(
                  (item) => item.$1 == _selected
                      ? KeyedSubtree(key: selectedKey, child: item.$2)
                      : item.$2,
                )
                .toList(),
          ),
        ),
      ),
    );

    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (_) {
        syncEdges();

        return false;
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (_) {
          syncEdges();

          return false;
        },
        child: Stack(
          children: [
            _Faded(
              hasBefore: edges.value.hasBefore,
              hasAfter: edges.value.hasAfter,
              child: scroller,
            ),
            if (hasHover && edges.value.hasBefore)
              _Arrow(
                icon: Icons.chevron_left,
                alignment: .centerLeft,
                padding: _padding,
                onTap: () => _step(controller, isForward: false),
              ),
            if (hasHover && edges.value.hasAfter)
              _Arrow(
                icon: Icons.chevron_right,
                alignment: .centerRight,
                padding: _padding,
                onTap: () => _step(controller, isForward: true),
              ),
          ],
        ),
      ),
    );
  }

  /// Turns a wheel that only reports a vertical delta into sideways travel.
  ///
  /// The event is claimed through the pointer-signal resolver rather than
  /// handled outright: the page behind the strip registers for the same event,
  /// and the resolver gives it to whoever asked first — the strip, being the
  /// deeper hit. It deliberately does not ask when it has nowhere left to go,
  /// so reaching the end of the strip goes on scrolling the page.
  void _onPointerSignal(PointerSignalEvent event, ScrollController controller) {
    if (event is! PointerScrollEvent || !controller.hasClients) return;

    // A horizontal wheel or a trackpad swipe: the Scrollable already has it.
    if (event.scrollDelta.dx != 0) return;

    final position = controller.position;

    final target = (position.pixels + event.scrollDelta.dy).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );

    if (target == position.pixels) return;

    GestureBinding.instance.pointerSignalResolver.register(event, (claimed) {
      position.pointerScroll((claimed as PointerScrollEvent).scrollDelta.dy);

      // On the web the browser would otherwise scroll the page as well.
      claimed.respond(allowPlatformDefault: false);
    });
  }

  void _step(ScrollController controller, {required bool isForward}) {
    if (!controller.hasClients) return;

    final position = controller.position;

    final step = position.viewportDimension * _arrowStep;

    controller.animateTo(
      (position.pixels + (isForward ? step : -step)).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  /// Brings the item behind [key] into view by the smallest move that does it.
  ///
  /// [Scrollable.ensureVisible] always aligns, so selecting the second of
  /// three visible tabs would shunt the strip sideways under the user's hand.
  void _reveal(ScrollController controller, GlobalKey key) {
    final box = key.currentContext?.findRenderObject();

    if (box is! RenderBox || !box.attached || !controller.hasClients) return;

    final viewport = RenderAbstractViewport.maybeOf(box);

    if (viewport == null) return;

    final position = controller.position;

    // The offsets that put the item's leading edge against the viewport's and
    // its trailing edge against the far one: between them it is wholly shown.
    final leading = viewport.getOffsetToReveal(box, 0).offset;
    final trailing = viewport.getOffsetToReveal(box, 1).offset;

    final shown = position.pixels.clamp(
      math.min(leading, trailing),
      math.max(leading, trailing),
    );

    final target = shown
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();

    if ((target - position.pixels).abs() < 0.5) return;

    controller.animateTo(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }
}

/// Fades the content out at whichever edge it is cut on, so the cut reads as
/// "there is more" rather than as a rendering fault.
///
/// The mask is always in the tree, opaque end to end when nothing is cut.
/// Dropping it when there is nothing to fade would change the shape of the
/// tree above the scroll view, which re-inflates it — a fresh [ScrollPosition]
/// every time an edge appears, and every programmatic scroll cancelled by the
/// notification its own first frame sends.
class _Faded extends StatelessWidget {
  const _Faded({
    required this.hasBefore,
    required this.hasAfter,
    required this.child,
  });

  final bool hasBefore;
  final bool hasAfter;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: .dstIn,
      shaderCallback: (rect) {
        final fade = (_fadeWidth / rect.width).clamp(0.0, 0.5);

        return LinearGradient(
          begin: .centerLeft,
          end: .centerRight,
          colors: [
            hasBefore ? Colors.transparent : Colors.black,
            Colors.black,
            Colors.black,
            hasAfter ? Colors.transparent : Colors.black,
          ],
          stops: [0, fade, 1 - fade, 1],
        ).createShader(rect);
      },
      child: child,
    );
  }
}

/// The hover-only nudge at a cut edge. Positioned over the fade, inside the
/// strip's own padding so it lines up with the items rather than with the box.
class _Arrow extends StatelessWidget {
  const _Arrow({
    required this.icon,
    required this.alignment,
    required this.padding,
    required this.onTap,
  });

  final IconData icon;
  final AlignmentGeometry alignment;
  final EdgeInsets padding;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: padding.top,
      bottom: padding.bottom,
      left: 0,
      right: 0,
      child: Align(
        alignment: alignment,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              width: 26,
              height: 26,
              alignment: .center,
              decoration: BoxDecoration(
                color: Palette.navy3,
                shape: .circle,
                border: Border.all(color: Palette.lineStrong),
              ),
              child: Icon(icon, size: 18, color: Palette.ink),
            ),
          ),
        ),
      ),
    );
  }
}
