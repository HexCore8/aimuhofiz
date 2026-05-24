import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/apk_protection_service.dart';
import '../../domain/entities/installed_app.dart';
import '../bloc/apk_protection_bloc.dart';
import '../widgets/unverified_app_card.dart';

/// Full-page view of the installed-app audit. Reachable from Settings and
/// from the bottom navigation bar ("Ilova Himoyasi" tab).
///
/// Phase 5 of the APK fraud-detection feature. Shows last-scan timestamp,
/// per-tier counts, the list of concerning apps, and a manual rescan button.
///
/// When [embedded] is true, the inner Scaffold/AppBar is omitted so a parent
/// navigation Scaffold can host this page as a tab body.
class ApkAuditPage extends StatefulWidget {
  final bool embedded;

  const ApkAuditPage({super.key, this.embedded = false});

  @override
  State<ApkAuditPage> createState() => _ApkAuditPageState();
}

class _ApkAuditPageState extends State<ApkAuditPage> {
  DateTime? _lastScanAt;

  @override
  void initState() {
    super.initState();
    _refreshLastScanAt();
  }

  Future<void> _refreshLastScanAt() async {
    final t = await ApkProtectionService().getLastScanAt();
    if (mounted) setState(() => _lastScanAt = t);
  }

  String _formatRelative(DateTime? when) {
    if (when == null) return 'Hech qachon';
    final diff = DateTime.now().difference(when);
    if (diff.inMinutes < 1) return 'Hozirgina';
    if (diff.inMinutes < 60) return '${diff.inMinutes} daqiqa oldin';
    if (diff.inHours < 24) return '${diff.inHours} soat oldin';
    if (diff.inDays < 30) return '${diff.inDays} kun oldin';
    return when.toIso8601String().split('T').first;
  }

  void _runScan(BuildContext context) {
    context.read<ApkProtectionBloc>().add(const ScanInstalledAppsEvent());
  }

  @override
  Widget build(BuildContext context) {
    final content = BlocConsumer<ApkProtectionBloc, ApkProtectionState>(
      listenWhen: (prev, curr) =>
          curr is ApkProtectionAllClear ||
          curr is ApkProtectionConcerned ||
          curr is ApkProtectionError ||
          curr is ApkProtectionUnavailable,
      listener: (ctx, _) => _refreshLastScanAt(),
      builder: (ctx, state) {
        return Column(
          children: [
            _buildHeader(state),
            const Divider(color: Colors.white12, height: 1),
            Expanded(child: _buildBody(state)),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: Text(
                      state is ApkProtectionScanning
                          ? 'Tekshirilmoqda...'
                          : 'Hozir tekshirish',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF3B82F6),
                    ),
                    onPressed: state is ApkProtectionScanning
                        ? null
                        : () => _runScan(ctx),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    if (widget.embedded) return content;

    return Scaffold(
      backgroundColor: const Color(0xFF0F1720),
      appBar: AppBar(
        title: const Text('Ilova Himoyasi'),
        backgroundColor: const Color(0xFF0F1720),
        elevation: 0,
      ),
      body: content,
    );
  }

  Widget _buildHeader(ApkProtectionState state) {
    int trustedCount = 0;
    int unverifiedCount = 0;
    int flaggedCount = 0;
    int totalScanned = 0;

    if (state is ApkProtectionConcerned) {
      trustedCount = state.result.trusted.length;
      unverifiedCount = state.result.unverified.length;
      flaggedCount = state.result.flagged.length;
      totalScanned = state.result.totalScanned;
    } else if (state is ApkProtectionAllClear) {
      totalScanned = state.totalScanned;
      trustedCount = state.totalScanned;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.schedule, color: Colors.white38, size: 16),
              const SizedBox(width: 6),
              Text(
                'Oxirgi tekshiruv: ${_formatRelative(_lastScanAt)}',
                style: const TextStyle(color: Colors.white54, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _stat(trustedCount, 'Ishonchli', const Color(0xFF2ECC71)),
              const SizedBox(width: 10),
              _stat(unverifiedCount, 'Tasdiqlanmagan', const Color(0xFFFFC107)),
              const SizedBox(width: 10),
              _stat(flaggedCount, 'Xavfli', const Color(0xFFD32F2F)),
            ],
          ),
          if (totalScanned > 0) ...[
            const SizedBox(height: 8),
            Text(
              "$totalScanned ta ilova tekshirildi",
              style: const TextStyle(color: Colors.white38, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _stat(int count, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            Text(
              count.toString(),
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(ApkProtectionState state) {
    if (state is ApkProtectionInitial || state is ApkProtectionScanning) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state is ApkProtectionAllClear) {
      return _buildEmpty(
        Icons.verified_user,
        const Color(0xFF2ECC71),
        "Barcha ilovalar tasdiqlangan",
        "Tekshirilgan ilovalar Play Store yoki tanilgan manbalardan.",
      );
    }
    if (state is ApkProtectionUnavailable) {
      return _buildEmpty(
        Icons.help_outline,
        Colors.white54,
        "Ilovalar roʻyxati olinmadi",
        "Qurilma yoki ruxsatlar bilan muammo boʻlishi mumkin.",
      );
    }
    if (state is ApkProtectionError) {
      return _buildEmpty(
        Icons.error_outline,
        const Color(0xFFD32F2F),
        "Tekshiruv xatosi",
        state.message,
      );
    }
    if (state is ApkProtectionConcerned) {
      final items = <InstalledApp>[
        ...state.result.flagged,
        ...state.result.unverified,
      ];
      if (items.isEmpty) {
        return _buildEmpty(
          Icons.verified_user,
          const Color(0xFF2ECC71),
          "Barcha ilovalar tasdiqlangan",
          "${state.result.trusted.length} ta ilova ishonchli manbalardan.",
        );
      }
      return ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: items.length,
        itemBuilder: (ctx, i) {
          final app = items[i];
          return UnverifiedAppCard(
            app: app,
            onMarkTrusted: () => ctx.read<ApkProtectionBloc>().add(
                  MarkAppTrustedEvent(packageId: app.packageName),
                ),
          );
        },
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildEmpty(IconData icon, Color color, String title, String body) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 56),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              body,
              style: const TextStyle(color: Colors.white54, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
