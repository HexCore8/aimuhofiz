import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/services/audio_recording_service.dart';

/// Live recording hero rendered while the demo is in progress.
///
/// Renders:
/// * Three concentric "breathing" rings whose scale is driven by the
///   microphone amplitude. Stays animated even in silence so the UI feels
///   alive while a phrase is being processed.
/// * A central solid disc that doubles as the STOP button — tapping it stops
///   the demo. The disc gradient interpolates blue → amber → red based on the
///   current fraud [score], so the user *sees* the risk climbing in real time.
/// * The numeric score (0-100) overlaid in the disc.
class LiveRecordingHero extends StatefulWidget {
  /// 0..100 fraud score. Drives the colour ramp and inner glow.
  final double score;

  /// Called when the user taps the central disc to stop recording.
  final VoidCallback onStop;

  /// Optional override for the amplitude stream — tests inject a controlled
  /// stream; production pulls from the singleton [AudioRecordingService].
  final Stream<double>? amplitudeStreamOverride;

  /// Outer ring diameter. Default sized for phone portrait.
  final double size;

  const LiveRecordingHero({
    super.key,
    required this.score,
    required this.onStop,
    this.amplitudeStreamOverride,
    this.size = 240,
  });

  @override
  State<LiveRecordingHero> createState() => _LiveRecordingHeroState();
}

class _LiveRecordingHeroState extends State<LiveRecordingHero>
    with TickerProviderStateMixin {
  late final AnimationController _ringController;
  late final AnimationController _pulseController;
  StreamSubscription<double>? _amplitudeSub;

  /// Current smoothed mic amplitude (0..1).
  double _amplitude = 0;

  @override
  void initState() {
    super.initState();
    // Continuous outward-radiating ring animation. 2.4s feels organic — too
    // fast looks frantic, too slow looks dead.
    _ringController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    // Slower pulse for the central disc glow.
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    final ampStream =
        widget.amplitudeStreamOverride ?? AudioRecordingService().amplitudeStream;
    _amplitudeSub = ampStream.listen((amp) {
      if (!mounted) return;
      setState(() => _amplitude = amp);
    });
  }

  @override
  void dispose() {
    _ringController.dispose();
    _pulseController.dispose();
    _amplitudeSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = riskColor(widget.score);
    final scoreLabel = widget.score.round();

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Animated rings (purely visual, drawn behind the disc).
          AnimatedBuilder(
            animation: Listenable.merge([_ringController, _pulseController]),
            builder: (context, _) {
              return CustomPaint(
                size: Size.square(widget.size),
                painter: _RingsPainter(
                  progress: _ringController.value,
                  pulse: _pulseController.value,
                  amplitude: _amplitude,
                  color: color,
                ),
              );
            },
          ),

          // Central STOP button. Big enough to be the obvious tap target.
          _StopDisc(
            color: color,
            score: scoreLabel,
            amplitude: _amplitude,
            pulseValue: _pulseController.value,
            pulseListenable: _pulseController,
            onTap: () {
              HapticFeedback.mediumImpact();
              widget.onStop();
            },
            diameter: widget.size * 0.46,
          ),
        ],
      ),
    );
  }
}

/// Interpolate the brand colour ramp.
///
/// 0   blue    (#3B82F6) — calm / monitoring
/// 30  yellow  (#FFD54F) — caution
/// 50  amber   (#FF9800) — warning
/// 70  red     (#D32F2F) — danger
///
/// Exposed top-level so the page background can match.
Color riskColor(double score) {
  const safe = Color(0xFF3B82F6);
  const caution = Color(0xFFFFD54F);
  const warning = Color(0xFFFF9800);
  const danger = Color(0xFFD32F2F);

  if (score <= 0) return safe;
  if (score >= 100) return danger;

  if (score < 30) {
    return Color.lerp(safe, caution, score / 30)!;
  }
  if (score < 50) {
    return Color.lerp(caution, warning, (score - 30) / 20)!;
  }
  if (score < 70) {
    return Color.lerp(warning, danger, (score - 50) / 20)!;
  }
  // 70..100 stays in red but darkens slightly as score climbs.
  return Color.lerp(danger, const Color(0xFFB71C1C), (score - 70) / 30)!;
}

/// Painter that draws three radiating rings and an amplitude-driven outer
/// halo. Each ring is at a different phase so they're staggered visually.
class _RingsPainter extends CustomPainter {
  final double progress; // 0..1, continuously repeating
  final double pulse; // 0..1 reversing
  final double amplitude; // 0..1
  final Color color;

  _RingsPainter({
    required this.progress,
    required this.pulse,
    required this.amplitude,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final maxRadius = math.min(size.width, size.height) / 2;
    final discRadius = maxRadius * 0.46;

    // Background radial halo — grows with amplitude, gives the impression
    // the voice is "filling" the screen.
    final haloRadius = discRadius +
        (maxRadius - discRadius) * (0.55 + amplitude * 0.45);
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: 0.22 + amplitude * 0.18),
          color.withValues(alpha: 0.0),
        ],
        stops: const [0.5, 1.0],
      ).createShader(Rect.fromCircle(center: centre, radius: haloRadius));
    canvas.drawCircle(centre, haloRadius, haloPaint);

    // Three radiating rings. Each one is on its own phase offset.
    for (int i = 0; i < 3; i++) {
      final phase = (progress + i / 3) % 1.0;
      // Ring radius travels from discRadius to maxRadius * 1.05.
      final ringRadius = discRadius +
          (maxRadius * 1.05 - discRadius) *
              (phase * (0.55 + amplitude * 0.45));
      // Opacity fades from 0.45 → 0 over the phase, modulated by amplitude.
      final alpha = (1.0 - phase) * (0.30 + amplitude * 0.55);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 + amplitude * 2.4
        ..color = color.withValues(alpha: alpha.clamp(0.0, 0.85));
      canvas.drawCircle(centre, ringRadius, paint);
    }

    // Disc rim — gentle pulse independent of amplitude so it breathes even in
    // silence.
    final rimRadius = discRadius * (1.0 + 0.04 * pulse);
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = color.withValues(alpha: 0.55 + pulse * 0.25);
    canvas.drawCircle(centre, rimRadius, rimPaint);
  }

  @override
  bool shouldRepaint(_RingsPainter old) =>
      old.progress != progress ||
      old.pulse != pulse ||
      old.amplitude != amplitude ||
      old.color != color;
}

/// Central stop button. Scales slightly with the pulse + amplitude so the
/// whole hero feels alive even when nothing is being said.
class _StopDisc extends StatelessWidget {
  final Color color;
  final int score;
  final double amplitude;
  final double pulseValue;
  final Listenable pulseListenable;
  final VoidCallback onTap;
  final double diameter;

  const _StopDisc({
    required this.color,
    required this.score,
    required this.amplitude,
    required this.pulseValue,
    required this.pulseListenable,
    required this.onTap,
    required this.diameter,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulseListenable,
      builder: (context, _) {
        final scale = 1.0 + (0.03 * pulseValue) + (0.05 * amplitude);
        return Transform.scale(
          scale: scale,
          child: Semantics(
            button: true,
            label: "Yozuvni to'xtatish",
            child: Material(
              type: MaterialType.transparency,
              child: InkResponse(
                onTap: onTap,
                radius: diameter / 2,
                customBorder: const CircleBorder(),
                child: Container(
                  width: diameter,
                  height: diameter,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        color,
                        Color.lerp(color, Colors.black, 0.25)!,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.55),
                        blurRadius: 24 + amplitude * 14,
                        spreadRadius: 1 + amplitude * 4,
                      ),
                    ],
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.stop_rounded,
                        color: Colors.white,
                        size: 38,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$score',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'XAVF',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 9,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w600,
                          height: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
