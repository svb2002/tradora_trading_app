import 'package:flutter/material.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_colors.dart';

/// Briefly tints its background green (price rose) or red (price fell) whenever
/// [price] changes, then fades out.
///
/// The animation drives only a [DecoratedBox] behind a pre-built [child], inside
/// its own [RepaintBoundary]: a flash repaints one small rounded rectangle and
/// never re-lays-out or rebuilds the text.
class PriceFlash extends StatefulWidget {
  const PriceFlash({super.key, required this.price, required this.child, this.radius = 10});

  final Money price;
  final Widget child;
  final double radius;

  @override
  State<PriceFlash> createState() => _PriceFlashState();
}

class _PriceFlashState extends State<PriceFlash> with SingleTickerProviderStateMixin {
  // value == 1 means "idle / fully faded"; a new flash restarts from 0.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
    value: 1,
  );
  Color _tint = Colors.transparent;

  @override
  void didUpdateWidget(PriceFlash oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.price == oldWidget.price) return;
    _tint = widget.price > oldWidget.price ? AppColors.gain : AppColors.loss;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final strength = 1 - Curves.easeOutCubic.transform(_controller.value);
          return DecoratedBox(
            decoration: BoxDecoration(
              color: _tint.withValues(alpha: 0.30 * strength),
              borderRadius: BorderRadius.circular(widget.radius),
            ),
            child: child,
          );
        },
      ),
    );
  }
}
