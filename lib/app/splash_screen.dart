import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Shows the animated [SplashScreen] on launch, then reveals [child] beneath
/// it while the splash fades and scales away.
///
/// [child] is only built once the exit starts, so the market feed and storage
/// aren't touched during the intro.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.child});

  final Widget child;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> with TickerProviderStateMixin {
  late final AnimationController _intro =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));
  late final AnimationController _exit =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 550));

  bool _revealed = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    // Respect "reduce motion": show the finished logo briefly, no choreography.
    final reduce = WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    if (reduce) {
      _intro.value = 1;
      await Future<void>.delayed(const Duration(milliseconds: 500));
    } else {
      await _intro.forward().orCancel.catchError((_) {});
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    if (!mounted) return;
    setState(() => _revealed = true);
    await _exit.forward().orCancel.catchError((_) {});
    if (mounted) setState(() => _done = true);
  }

  @override
  void dispose() {
    _intro.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    final fade = CurvedAnimation(parent: _exit, curve: Curves.easeInCubic);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_revealed) widget.child,
        IgnorePointer(
          ignoring: _revealed,
          child: AnimatedBuilder(
            animation: fade,
            builder: (context, child) => Opacity(
              opacity: 1 - fade.value,
              child: Transform.scale(scale: 1 + 0.12 * fade.value, child: child),
            ),
            child: SplashScreen(progress: _intro),
          ),
        ),
      ],
    );
  }
}

/// Violet canvas, the logo draws itself (bar → stem → trend line → arrowhead),
/// then the name and tagline rise in.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, required this.progress});

  final Animation<double> progress;

  static Animation<double> _step(Animation<double> p, double from, double to, [Curve curve = Curves.easeOutCubic]) =>
      CurvedAnimation(parent: p, curve: Interval(from, to, curve: curve));

  @override
  Widget build(BuildContext context) {
    final glow = _step(progress, 0, 0.5);
    final name = _step(progress, 0.58, 0.82);
    final tagline = _step(progress, 0.70, 0.95);

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8E6FFF), AppColors.violet, Color(0xFF4A2CC8)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Soft breathing glow behind the logo.
          Center(
            child: AnimatedBuilder(
              animation: glow,
              builder: (context, _) => Container(
                width: 320 * (0.6 + 0.4 * glow.value),
                height: 320 * (0.6 + 0.4 * glow.value),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [Colors.white.withValues(alpha: 0.22 * glow.value), Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 168,
                  height: 168,
                  child: AnimatedBuilder(
                    animation: progress,
                    builder: (context, _) => CustomPaint(painter: _LogoPainter(progress.value)),
                  ),
                ),
                const SizedBox(height: 28),
                _Rise(
                  animation: name,
                  child: const Text(
                    'Tradora',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _Rise(
                  animation: tagline,
                  child: Text(
                    'TRADE THE PULSE',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 3,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Rise extends StatelessWidget {
  const _Rise({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: animation,
        builder: (context, child) => Opacity(
          opacity: animation.value,
          child: Transform.translate(offset: Offset(0, 14 * (1 - animation.value)), child: child),
        ),
        child: child,
      );
}

/// The app-icon mark, drawn progressively. Geometry mirrors the icon on a
/// 2048-unit grid, cropped to the logo's bounds.
class _LogoPainter extends CustomPainter {
  _LogoPainter(this.t);

  final double t;

  static const _bar = Rect.fromLTRB(420, 560, 1628, 790);
  static const _stem = Rect.fromLTRB(910, 560, 1138, 1560);
  static const _trend = [Offset(330, 1330), Offset(760, 980), Offset(1000, 1160), Offset(1560, 520)];
  static const _head = [Offset(1700, 400), Offset(1700, 760), Offset(1340, 400)];
  static const _bounds = Rect.fromLTRB(300, 380, 1740, 1580);

  double _seg(double from, double to, [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / _bounds.width, size.height / _bounds.height);
    canvas
      ..translate((size.width - _bounds.width * scale) / 2, (size.height - _bounds.height * scale) / 2)
      ..scale(scale)
      ..translate(-_bounds.left, -_bounds.top);

    final white = Paint()..color = Colors.white;
    const radius = Radius.circular(90);

    // 1. Top bar wipes in from the left.
    final bar = _seg(0.04, 0.30);
    if (bar > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(_bar.left, _bar.top, _bar.width * bar, _bar.height), radius),
        white,
      );
    }

    // 2. Stem grows downward.
    final stem = _seg(0.20, 0.48);
    if (stem > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(_stem.left, _stem.top, _stem.width, _stem.height * stem), radius),
        white,
      );
    }

    // 3. Trend line draws itself.
    final line = _seg(0.40, 0.84, Curves.easeInOutCubic);
    if (line > 0) {
      final path = Path()..moveTo(_trend.first.dx, _trend.first.dy);
      for (final p in _trend.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      final metric = path.computeMetrics().first;
      final yellow = Paint()
        ..color = AppColors.yellow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 120
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(metric.extractPath(0, metric.length * line), yellow);
    }

    // 4. Arrowhead pops in at the tip.
    final head = _seg(0.80, 1.0, Curves.easeOutBack);
    if (head > 0) {
      final c = Offset(
        _head.map((p) => p.dx).reduce((a, b) => a + b) / 3,
        _head.map((p) => p.dy).reduce((a, b) => a + b) / 3,
      );
      final tri = Path()
        ..addPolygon([for (final p in _head) c + (p - c) * head], true);
      canvas.drawPath(tri, Paint()..color = AppColors.yellow);
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.t != t;
}
