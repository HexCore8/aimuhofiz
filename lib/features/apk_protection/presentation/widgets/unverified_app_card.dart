import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/services/installed_apps_service.dart';
import '../../data/models/legitimacy_verdict.dart';
import '../../domain/entities/installed_app.dart';

/// Single-row card representing one app surfaced by the audit.
class UnverifiedAppCard extends StatefulWidget {
  final InstalledApp app;
  final VoidCallback? onTap;

  /// Called when the user requests to mark this app as trusted. Only shown
  /// for [LegitimacyVerdict.unverified]; the card itself never shows the
  /// action for [LegitimacyVerdict.flagged] (R5: never let user trust a
  /// known-bad app).
  final VoidCallback? onMarkTrusted;

  const UnverifiedAppCard({
    super.key,
    required this.app,
    this.onTap,
    this.onMarkTrusted,
  });

  @override
  State<UnverifiedAppCard> createState() => _UnverifiedAppCardState();
}

class _UnverifiedAppCardState extends State<UnverifiedAppCard> {
  String? _iconBase64;

  @override
  void initState() {
    super.initState();
    _loadIcon();
  }

  Future<void> _loadIcon() async {
    final icon = await InstalledAppsService().getAppIcon(widget.app.packageName);
    if (mounted && icon != null) {
      setState(() => _iconBase64 = icon);
    }
  }

  /// Extract the top server-provided reasons from the cached scan payload.
  /// Returns at most 3 reasons (already Uzbek). Empty when there's nothing
  /// to show — caller decides whether to render a section at all.
  List<String> get _serverReasons {
    final raw = widget.app.scanSignalsJson;
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const [];
      final perm = decoded['permission_risk'];
      if (perm is! Map) return const [];
      final reasons = perm['reasons'];
      if (reasons is! List) return const [];
      return reasons
          .whereType<String>()
          .where((r) => r.trim().isNotEmpty)
          .take(3)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFlagged = widget.app.verdict == LegitimacyVerdict.flagged;
    final pillColor =
        isFlagged ? const Color(0xFFD32F2F) : const Color(0xFFFFC107);
    final pillTextColor = isFlagged ? Colors.white : Colors.black87;
    final publisher = widget.app.publisher;
    final hasPlayStoreLink = widget.app.playStoreUrl != null &&
        widget.app.playStoreUrl!.isNotEmpty;
    final reasons = _serverReasons;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2D3D),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isFlagged
              ? const Color(0xFFD32F2F).withValues(alpha: 0.5)
              : Colors.white12,
        ),
      ),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildIcon(),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.app.appLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.app.packageName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 11,
                    ),
                  ),
                  if (publisher != null && publisher.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      publisher,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF9AB6E2),
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                  if (reasons.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    ...reasons.map((r) => Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '• ',
                                style: TextStyle(
                                  color: isFlagged
                                      ? const Color(0xFFFF6B6B)
                                      : const Color(0xFFFFC107),
                                  fontSize: 12,
                                  height: 1.3,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  r,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.82),
                                    fontSize: 12,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )),
                  ],
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: pillColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      widget.app.verdict.uzbekLabel,
                      style: TextStyle(
                        color: pillTextColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (hasPlayStoreLink)
              IconButton(
                tooltip: 'Play Store',
                icon: const Icon(
                  Icons.shop_outlined,
                  color: Color(0xFF9AB6E2),
                  size: 22,
                ),
                onPressed: () => InstalledAppsService()
                    .openPlayStorePage(widget.app.packageName),
              ),
            if (widget.onMarkTrusted != null &&
                widget.app.verdict == LegitimacyVerdict.unverified)
              IconButton(
                tooltip: 'Ishonchli deb belgilash',
                icon: const Icon(
                  Icons.verified_user_outlined,
                  color: Color(0xFF2ECC71),
                  size: 22,
                ),
                onPressed: () => _confirmMarkTrusted(context),
              ),
            const Icon(Icons.chevron_right, color: Colors.white38),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmMarkTrusted(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E2D3D),
        title: const Text(
          'Ishonchli deb belgilashmi?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          "${widget.app.appLabel} ilovasini ishonchli deb belgilamoqchimisiz? "
          "Bu ilova keyingi tekshiruvlarda ogohlantirishlarsiz oʻtkaziladi.",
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
              backgroundColor: const Color(0xFF2ECC71),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Ha, ishonchli',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
    if (ok == true) widget.onMarkTrusted?.call();
  }

  Widget _buildIcon() {
    if (_iconBase64 != null) {
      try {
        final bytes = base64Decode(_iconBase64!);
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(
            bytes,
            width: 40,
            height: 40,
            gaplessPlayback: true,
          ),
        );
      } catch (_) {
        // fall through to placeholder
      }
    }
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white12,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(Icons.android, color: Colors.white54, size: 20),
    );
  }
}
