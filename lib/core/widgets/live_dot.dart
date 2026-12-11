import 'package:flutter/material.dart';

/// A small pulsing dot (the "LIVE" indicator).
class LiveDot extends StatefulWidget {
  const LiveDot({super.key, this.color = const Color(0xFF7CF2B8), this.size = 8});

  final Color color;
  final double size;

  @override
  State<LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<LiveDot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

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
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_controller.value);
          return Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              color: widget.color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: widget.color.withValues(alpha: 0.55 * (1 - t)),
                  blurRadius: 2 + 8 * t,
                  spreadRadius: 4 * t,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
