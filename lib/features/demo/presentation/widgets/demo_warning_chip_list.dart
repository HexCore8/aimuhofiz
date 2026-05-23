import 'package:flutter/material.dart';

/// Horizontal wrap of server-emitted warning chips.
///
/// Shows up to [maxVisible] chips; any extras are folded into a single
/// "+N" overflow chip. Used in both the LIVE state (compact) and SUMMARY
/// (verbose, no overflow).
class DemoWarningChipList extends StatelessWidget {
  final Iterable<String> warnings;
  final int? maxVisible;
  final Color accent;

  const DemoWarningChipList({
    super.key,
    required this.warnings,
    this.maxVisible,
    this.accent = const Color(0xFFD32F2F),
  });

  @override
  Widget build(BuildContext context) {
    final list = warnings.toList(growable: false);
    if (list.isEmpty) {
      return Text(
        'Server ogohlantirishlari yo\'q',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.4),
          fontStyle: FontStyle.italic,
          fontSize: 12,
        ),
      );
    }

    final visible = maxVisible == null || list.length <= maxVisible!
        ? list
        : list.sublist(0, maxVisible!);
    final overflow = maxVisible != null && list.length > maxVisible!
        ? list.length - maxVisible!
        : 0;

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final w in visible) _chip(w, accent),
        if (overflow > 0) _chip('+$overflow', accent, isOverflow: true),
      ],
    );
  }

  Widget _chip(String label, Color color, {bool isOverflow = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2D3D),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isOverflow) ...[
            Icon(Icons.warning_amber_rounded, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
