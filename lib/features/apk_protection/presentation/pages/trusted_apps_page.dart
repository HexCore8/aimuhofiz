import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/apk_protection_service.dart';
import '../../../../core/services/package_legitimacy_service.dart';
import '../bloc/apk_protection_bloc.dart';

/// Lists every package the user has explicitly marked as trusted, with an
/// action to revoke. Reachable from Settings → APK Himoyasi.
class TrustedAppsPage extends StatefulWidget {
  const TrustedAppsPage({super.key});

  @override
  State<TrustedAppsPage> createState() => _TrustedAppsPageState();
}

class _TrustedAppsPageState extends State<TrustedAppsPage> {
  late Future<List<UserTrustedEntry>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApkProtectionService().listUserTrusted();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = ApkProtectionService().listUserTrusted();
    });
    await _future;
  }

  Future<void> _revoke(BuildContext context, UserTrustedEntry entry) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E2D3D),
        title: const Text(
          'Ishonchni bekor qilishmi?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          "${entry.packageId} ilovasi qaytadan tekshiriladi. Agar Play Store "
          "yoki ishonchli manbada topilmasa, u tasdiqlanmagan deb belgilanadi.",
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Bekor qilish',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD32F2F),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              "Ha, bekor qilish",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    context
        .read<ApkProtectionBloc>()
        .add(RevokeAppTrustEvent(packageId: entry.packageId));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1720),
      appBar: AppBar(
        title: const Text('Ishonchli ilovalar'),
        backgroundColor: const Color(0xFF0F1720),
        elevation: 0,
      ),
      body: FutureBuilder<List<UserTrustedEntry>>(
        future: _future,
        builder: (ctx, snap) {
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
              itemBuilder: (c, i) => _buildTile(c, items[i]),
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
              Icons.verified_user_outlined,
              size: 56,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            const Text(
              "Hech qanday qoʻlda belgilangan ilova yoʻq",
              style: TextStyle(color: Colors.white70, fontSize: 15),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              "Tekshiruv ekrandagi ilova kartochkalarida yashil tugmani "
              "bosing va ilovani ishonchli deb belgilang.",
              style: TextStyle(color: Colors.white38, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTile(BuildContext context, UserTrustedEntry entry) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2D3D),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF2ECC71).withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.verified_user,
            color: Color(0xFF2ECC71),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.packageId,
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'monospace',
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Belgilangan: ${_format(entry.markedAt)}",
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _revoke(context, entry),
            child: const Text(
              'Bekor qilish',
              style: TextStyle(color: Color(0xFFD32F2F)),
            ),
          ),
        ],
      ),
    );
  }

  String _format(DateTime t) {
    final local = t.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)}';
  }
}
