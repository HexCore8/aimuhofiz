import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

import '../../../../core/services/fraud_detector.dart';

/// Floating overlay shown over other apps when a call's fraud score crosses
/// the alert threshold.
///
/// Runs in the secondary Flutter engine launched by the
/// `flutter_overlay_window` plugin. The main app pushes updates via
/// `FlutterOverlayWindow.shareData(...)`; we listen on
/// `FlutterOverlayWindow.overlayListener` for that stream.
///
/// Rewritten from scratch (2026-05-25). The previous implementation read
/// from SharedPreferences on init (race-prone), used many nested
/// containers, and grew to 300+ lines. This version:
///   * Listens only to the shareData stream (single source of truth)
///   * Renders a compact card with an animated circular risk gauge
///   * Tween animates score changes for smooth visual feedback
///   * Auto-pulses harder as the score climbs into danger territory
class ThreatOverlayWidget extends StatefulWidget {
  const ThreatOverlayWidget({super.key});

  @override
  State<ThreatOverlayWidget> createState() => _ThreatOverlayWidgetState();
}

class _ThreatOverlayWidgetState extends State<ThreatOverlayWidget>
    with SingleTickerProviderStateMixin {
  StreamSubscription<dynamic>? _sub;
  late final AnimationController _pulse;

  FraudResult? _result;
  String? _phoneNumber;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _sub = FlutterOverlayWindow.overlayListener.listen(_onData);
  }

  void _onData(dynamic raw) {
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw.toString());
      if (decoded is! Map) return;
      final fraud = decoded['fraud_result'];
      if (fraud is! Map) return;
      if (!mounted) return;
      setState(() {
        _result = FraudResult.fromJson(Map<String, dynamic>.from(fraud));
        _phoneNumber = decoded['phone_number'] as String?;
      });
    } catch (e) {
      debugPrint('ThreatOverlayWidget: bad payload: $e');
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _dismiss() async {
    HapticFeedback.lightImpact();
    try {
      await FlutterOverlayWindow.closeOverlay();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    if (result == null) {
      return const SizedBox.shrink(); // nothing to show yet
    }

    final score = result.score.clamp(0.0, 100.0);
    final tier = _tierFromScore(score);
    final pulseStrength = score >= 70 ? 1.0 : (score >= 30 ? 0.6 : 0.3);

    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            // Outer glow that breathes with score tier.
            final t = _pulse.value;
            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: tier.color.withValues(
                      alpha: (0.25 + 0.20 * t) * pulseStrength,
                    ),
                    blurRadius: 18 + 8 * t,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: child,
            );
          },
          child: _Card(
            tier: tier,
            score: score,
            phoneNumber: _phoneNumber,
            warning: result.warningMessage,
            onClose: _dismiss,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Risk tier + colors
// ---------------------------------------------------------------------------

enum _RiskTier { safe, suspicious, warning, danger }

extension on _RiskTier {
  Color get color {
    switch (this) {
      case _RiskTier.safe:
        return const Color(0xFF2ECC71);
      case _RiskTier.suspicious:
        return const Color(0xFFFFC107);
      case _RiskTier.warning:
        return const Color(0xFFFF9800);
      case _RiskTier.danger:
        return const Color(0xFFD32F2F);
    }
  }

  String get uzbekLabel {
    switch (this) {
      case _RiskTier.safe:
        return 'Xavfsiz';
      case _RiskTier.suspicious:
        return 'Shubhali';
      case _RiskTier.warning:
        return 'Ogohlantirish';
      case _RiskTier.danger:
        return 'Xavfli';
    }
  }
}

_RiskTier _tierFromScore(double score) {
  if (score >= 70) return _RiskTier.danger;
  if (score >= 50) return _RiskTier.warning;
  if (score >= 30) return _RiskTier.suspicious;
  return _RiskTier.safe;
}

// ---------------------------------------------------------------------------
// Card
// ---------------------------------------------------------------------------

class _Card extends StatelessWidget {
  final _RiskTier tier;
  final double score;
  final String? phoneNumber;
  final String warning;
  final VoidCallback onClose;

  const _Card({
    required this.tier,
    required this.score,
    required this.phoneNumber,
    required this.warning,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F1720),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tier.color.withValues(alpha: 0.5), width: 1.5),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Animated circular risk gauge.
          _RiskGauge(score: score, tier: tier),
          const SizedBox(width: 14),
          Expanded(child: _Content(tier: tier, score: score, phoneNumber: phoneNumber, warning: warning)),
          // Close button — tight tap target.
          InkResponse(
            onTap: onClose,
            radius: 22,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, color: Colors.white70, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _Content extends StatelessWidget {
  final _RiskTier tier;
  final double score;
  final String? phoneNumber;
  final String warning;

  const _Content({
    required this.tier,
    required this.score,
    required this.phoneNumber,
    required this.warning,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: tier.color.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: tier.color.withValues(alpha: 0.55)),
              ),
              child: Text(
                tier.uzbekLabel.toUpperCase(),
                style: TextStyle(
                  color: tier.color,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'AI Muhofiz',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          warning.isNotEmpty ? warning : "Qo'ng'iroq tahlil qilinmoqda",
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            height: 1.3,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (phoneNumber != null && phoneNumber!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            phoneNumber!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 11,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Circular risk gauge — animated arc + score label
// ---------------------------------------------------------------------------

class _RiskGauge extends StatelessWidget {
  static const double _diameter = 56;

  final double score;
  final _RiskTier tier;

  const _RiskGauge({required this.score, required this.tier});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: score),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOut,
      builder: (context, animated, _) {
        final scoreLabel = animated.round();
        return SizedBox(
          width: _diameter,
          height: _diameter,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size.square(_diameter),
                painter: _GaugePainter(score: animated, color: tier.color),
              ),
              Text(
                '$scoreLabel',
                style: TextStyle(
                  color: tier.color,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double score; // 0..100
  final Color color;

  _GaugePainter({required this.score, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3.5;

    // Background ring.
    final bg = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(centre, radius, bg);

    // Score arc — starts at top (-π/2) and goes clockwise.
    if (score > 0) {
      final sweep = (score / 100) * 2 * math.pi;
      final fg = Paint()
        ..shader = SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: -math.pi / 2 + sweep,
          colors: [
            color.withValues(alpha: 0.55),
            color,
          ],
          transform: GradientRotation(-math.pi / 2),
        ).createShader(Rect.fromCircle(center: centre, radius: radius))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: centre, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        fg,
      );
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.score != score || old.color != color;
}
