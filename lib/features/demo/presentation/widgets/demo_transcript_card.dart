import 'package:flutter/material.dart';

/// Card that shows the live transcript during a demo.
///
/// Auto-scrolls to the latest content when [transcript] grows. A small pulsing
/// dot in the header indicates that the local speech recognizer is active.
class DemoTranscriptCard extends StatefulWidget {
  final String transcript;
  final bool isSpeechActive;

  /// Maximum height of the scrollable area. The demo summary uses a larger
  /// value than the live view.
  final double height;

  /// Optional placeholder shown when [transcript] is empty.
  final String placeholder;

  const DemoTranscriptCard({
    super.key,
    required this.transcript,
    required this.isSpeechActive,
    this.height = 200,
    this.placeholder = "So'zlashni boshlang...",
  });

  @override
  State<DemoTranscriptCard> createState() => _DemoTranscriptCardState();
}

class _DemoTranscriptCardState extends State<DemoTranscriptCard>
    with SingleTickerProviderStateMixin {
  late final ScrollController _scrollController;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant DemoTranscriptCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.transcript != widget.transcript) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scrollController.hasClients) return;
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasText = widget.transcript.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF131d2b),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.short_text,
                  size: 16, color: Colors.white54),
              const SizedBox(width: 6),
              const Text(
                'Transkript',
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              if (widget.isSpeechActive)
                FadeTransition(
                  opacity: _pulseController.drive(
                    Tween<double>(begin: 0.3, end: 1.0),
                  ),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFF2ECC71),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: widget.height,
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(),
              child: hasText
                  ? Text(
                      widget.transcript,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    )
                  : Text(
                      widget.placeholder,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.4),
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
