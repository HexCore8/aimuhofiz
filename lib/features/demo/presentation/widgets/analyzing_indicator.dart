import 'package:flutter/material.dart';

/// Animated "label · · ·" indicator. The three dots scale in sequence so the
/// user perceives constant activity even when no fraud result has arrived yet.
///
/// Use during the LIVE state to convey "we ARE listening, we ARE analyzing —
/// keep talking". Replaces the static "Tahlil boshlanmoqda..." text.
class AnalyzingIndicator extends StatefulWidget {
  final String label;
  final Color color;

  const AnalyzingIndicator({
    super.key,
    required this.label,
    this.color = Colors.white70,
  });

  @override
  State<AnalyzingIndicator> createState() => _AnalyzingIndicatorState();
}

class _AnalyzingIndicatorState extends State<AnalyzingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            widget.label,
            style: TextStyle(
              color: widget.color,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 6),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                // Each dot peaks at a different phase of the loop.
                final offset = i / 3;
                final raw = (_controller.value - offset) % 1.0;
                // Bell-shaped opacity around 0.3 of the cycle.
                final t = raw < 0.5 ? raw * 2 : (1 - raw) * 2;
                final opacity = 0.25 + 0.75 * t;
                final scale = 0.7 + 0.3 * t;
                return Padding(
                  padding: EdgeInsets.only(left: i == 0 ? 0 : 4),
                  child: Transform.scale(
                    scale: scale,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: widget.color.withValues(alpha: opacity),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                );
              }),
            );
          },
        ),
      ],
    );
  }
}
