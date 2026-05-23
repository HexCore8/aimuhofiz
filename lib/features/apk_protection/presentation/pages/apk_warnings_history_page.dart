import 'package:flutter/material.dart';

import '../../../../core/services/apk_protection_service.dart';

/// List of historical APK-receipt warnings. Reachable from Settings and from
/// tapping a live banner.
class ApkWarningsHistoryPage extends StatefulWidget {
  const ApkWarningsHistoryPage({super.key});

  @override
  State<ApkWarningsHistoryPage> createState() => _ApkWarningsHistoryPageState();
}

class _ApkWarningsHistoryPageState extends State<ApkWarningsHistoryPage> {
  late Future<List<ApkWarning>> _futureWarnings;

  @override
  void initState() {
    super.initState();
    _futureWarnings = _load();
  }

  Future<List<ApkWarning>> _load() =>
      ApkProtectionService().getRecentApkWarnings();

  Future<void> _refresh() async {
    setState(() {
      _futureWarnings = _load();
    });
    await _futureWarnings;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1720),
      appBar: AppBar(
        title: const Text('APK ogohlantirishlari'),
        backgroundColor: const Color(0xFF0F1720),
        elevation: 0,
      ),
      body: FutureBuilder<List<ApkWarning>>(
        future: _futureWarnings,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data ?? const [];
          if (items.isEmpty) {
            return _buildEmpty();
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              itemBuilder: (ctx, i) => _buildTile(items[i]),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.shield_outlined,
              size: 64,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            const Text(
              "Hech qanday APK ogohlantirishlari yo'q",
              style: TextStyle(color: Colors.white70, fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              "Messenjerlardan APK fayl kelganda bu yerda korsatiladi.",
              style: TextStyle(color: Colors.white38, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTile(ApkWarning warning) {
    final isHigh = warning.severity == ApkWarningSeverity.high;
    final accent = isHigh ? const Color(0xFFD32F2F) : const Color(0xFFFFC107);
    final sender = warning.senderDisplayName?.trim() ?? "Noma'lum yuboruvchi";

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2D3D),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isHigh ? Icons.warning_amber_rounded : Icons.info_outline,
            color: accent,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sender,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  warning.sourcePackage,
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
                if (warning.detectedFilename != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    warning.detectedFilename!,
                    style: const TextStyle(
                      color: Color(0xFF9AB6E2),
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Row(
                  children: [
                    _pill(
                      warning.senderInContacts ? 'Kontaktdan' : 'Saqlanmagan',
                      warning.senderInContacts
                          ? const Color(0xFF2ECC71)
                          : const Color(0xFFD32F2F),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _formatTimestamp(warning.timestamp),
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime t) {
    final local = t.toLocal();
    final two = (int v) => v.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
  }
}
