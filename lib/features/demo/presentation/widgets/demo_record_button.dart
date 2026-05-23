import 'package:flutter/material.dart';

/// Large gradient record button used on the demo idle screen.
///
/// Designed for visual parity with the AI Muhofiz home tile gradient
/// (`#6B46C1 → #3B82F6`). Renders a 132px outer ring + 108px solid disc
/// with a microphone icon. Disabled state mutes the gradient.
class DemoRecordButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool enabled;
  final String label;

  const DemoRecordButton({
    super.key,
    required this.onPressed,
    this.enabled = true,
    this.label = 'Boshlash',
  });

  static const LinearGradient _activeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6B46C1), Color(0xFF3B82F6)],
  );

  static const LinearGradient _disabledGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2A2F3A), Color(0xFF1E2D3D)],
  );

  @override
  Widget build(BuildContext context) {
    final gradient = enabled ? _activeGradient : _disabledGradient;
    return Semantics(
      label: 'Demoni boshlash',
      button: true,
      enabled: enabled,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: enabled ? onPressed : null,
            child: Container(
              width: 132,
              height: 132,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: gradient,
                boxShadow: enabled
                    ? const [
                        BoxShadow(
                          color: Color(0x553B82F6),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ]
                    : null,
              ),
              child: Container(
                width: 108,
                height: 108,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: gradient,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                    width: 1.5,
                  ),
                ),
                child: const Center(
                  child: Icon(
                    Icons.mic,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: TextStyle(
              color: enabled ? Colors.white : Colors.white38,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
