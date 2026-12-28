import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Shared timing for the app's animations: calm, short and consistent.
abstract final class Motion {
  static const short = Duration(milliseconds: 200);
  static const medium = Duration(milliseconds: 350);
  static const long = Duration(milliseconds: 500);

  static const enter = Curves.easeOutCubic;
  static const exit = Curves.easeInCubic;

  /// Whether the user asked the system for less motion.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [duration], or nothing when motion is reduced.
  static Duration of(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;
}

/// Page transition: the new screen fades in while rising and growing
/// slightly; the old one fades back a little.
class CalmPageTransitionsBuilder extends PageTransitionsBuilder {
  const CalmPageTransitionsBuilder();

  @override
  Duration get transitionDuration => Motion.long;

  @override
  Duration get reverseTransitionDuration => Motion.medium;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (Motion.reduced(context)) return child;
    final enter = CurvedAnimation(
      parent: animation,
      curve: Motion.enter,
      reverseCurve: Motion.exit,
    );
    final leave = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Motion.enter,
    );
    return FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0.6).animate(leave),
      child: ScaleTransition(
        scale: Tween<double>(begin: 1, end: 0.98).animate(leave),
        child: FadeTransition(
          opacity: enter,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(enter),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.98, end: 1).animate(enter),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Cross-fades between children with a short slide in [direction]: the new
/// child comes in from that side, the old one leaves to the other.
///
/// Children must have distinct keys.
class FadeSlideSwitcher extends StatelessWidget {
  const FadeSlideSwitcher({
    required this.child,
    this.direction = AxisDirection.left,
    this.distance = 0.08,
    this.duration = Motion.medium,
    this.alignment = Alignment.topCenter,
    super.key,
  });

  final Widget child;

  /// The way content moves: [AxisDirection.left] brings the new child in
  /// from the right, [AxisDirection.up] from below.
  final AxisDirection direction;

  /// How far it moves, as a fraction of its size.
  final double distance;
  final Duration duration;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final offset = switch (direction) {
      AxisDirection.left => Offset(distance, 0),
      AxisDirection.right => Offset(-distance, 0),
      AxisDirection.up => Offset(0, distance),
      AxisDirection.down => Offset(0, -distance),
    };
    final current = child.key;
    return AnimatedSwitcher(
      duration: Motion.of(context, duration),
      switchInCurve: Motion.enter,
      switchOutCurve: Motion.exit,
      layoutBuilder: (current, previous) =>
          Stack(alignment: alignment, children: [...previous, ?current]),
      transitionBuilder: (child, animation) {
        // The outgoing child runs the animation backwards, so it needs the
        // opposite offset to leave the other way.
        final incoming = child.key == current;
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(
              begin: incoming ? offset : -offset,
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Fades and slides [child] in once, after [delay]: for staggered entrances.
class Entrance extends StatefulWidget {
  const Entrance({
    required this.child,
    this.delay = Duration.zero,
    this.offset = const Offset(0, 0.25),
    this.duration = Motion.long,
    super.key,
  });

  final Widget child;
  final Duration delay;

  /// Starting offset, as a fraction of the child's size.
  final Offset offset;
  final Duration duration;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  // The delay is the start of the curve rather than a timer, so nothing is
  // left pending when the widget goes away.
  late final _controller = AnimationController(
    vsync: this,
    duration: widget.delay + widget.duration,
  );
  late final _curve = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      widget.delay.inMicroseconds /
          (widget.delay + widget.duration).inMicroseconds,
      1,
      curve: Motion.enter,
    ),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (Motion.reduced(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _curve,
    child: SlideTransition(
      position: Tween(begin: widget.offset, end: Offset.zero).animate(_curve),
      child: widget.child,
    ),
  );
}

/// Scales [child] in with a small overshoot whenever [trigger] changes, e.g.
/// a dot that fills or an icon that appears.
class Pop extends StatelessWidget {
  const Pop({required this.child, required this.trigger, super.key});

  final Widget child;
  final Object? trigger;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(trigger),
    tween: Tween(begin: Motion.reduced(context) ? 1 : 0.6, end: 1),
    duration: Motion.medium,
    curve: Curves.easeOutBack,
    builder: (context, scale, child) =>
        Transform.scale(scale: scale, child: child),
    child: child,
  );
}

/// Rebuilds with a value that swings between 1 and 0 for as long as [active],
/// to draw attention to something. It starts at 1, and starts over whenever
/// [trigger] changes, so a new thing stands out right away.
///
/// The value stays 0 when not active, and 1 when motion is reduced.
class Pulsating extends StatefulWidget {
  const Pulsating({
    required this.active,
    required this.builder,
    this.trigger,
    super.key,
  });

  final bool active;
  final Object? trigger;
  final Widget Function(BuildContext context, double value) builder;

  @override
  State<Pulsating> createState() => _PulsatingState();
}

class _PulsatingState extends State<Pulsating>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  void _restart() {
    _controller.value = 0;
    if (widget.active && !Motion.reduced(context)) _controller.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _restart();
  }

  @override
  void didUpdateWidget(Pulsating old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active || old.trigger != widget.trigger) {
      _restart();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => widget.builder(
        context,
        widget.active ? (1 + math.cos(_controller.value * 2 * math.pi)) / 2 : 0,
      ),
    ),
  );
}
