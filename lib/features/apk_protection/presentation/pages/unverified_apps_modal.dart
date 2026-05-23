import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/apk_protection_service.dart';
import '../../../../core/services/installed_apps_service.dart';
import '../../domain/entities/installed_app.dart';
import '../bloc/apk_protection_bloc.dart';
import '../widgets/unverified_app_card.dart';

/// Centered modal listing apps that could not be verified.
///
/// Designed for auto-display after the cold-start audit. Wording deliberately
/// soft for `unverified` verdicts — we use "Tasdiqlanmagan" (unverified), NEVER
/// "noqonuniy" (illegal). Only `flagged` verdicts use the red, strong wording.
class UnverifiedAppsModal extends StatelessWidget {
  final ApkAuditResult result;
  final VoidCallback? onDismiss;

  const UnverifiedAppsModal({
    super.key,
    required this.result,
    this.onDismiss,
  });

  /// Convenience helper to show the modal as a Material dialog.
  static Future<void> show(
    BuildContext context, {
    required ApkAuditResult result,
    VoidCallback? onDismiss,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => UnverifiedAppsModal(
        result: result,
        onDismiss: onDismiss,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final concerning = <InstalledApp>[
      ...result.flagged,
      ...result.unverified,
    ];
    final hasFlagged = result.flagged.isNotEmpty;
    final accent = hasFlagged
        ? const Color(0xFFD32F2F)
        : const Color(0xFFFFC107);

    return Dialog(
      backgroundColor: const Color(0xFF0F1720),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: accent.withValues(alpha: 0.6), width: 1.5),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 620),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(accent, hasFlagged, concerning.length),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: concerning.length,
                itemBuilder: (ctx, i) {
                  final app = concerning[i];
                  return UnverifiedAppCard(
                    app: app,
                    onTap: () => InstalledAppsService()
                        .openAppDetailsSettings(app.packageName),
                    onMarkTrusted: () {
                      // Bloc may not be available if the modal was shown
                      // outside the BlocProvider scope (e.g. from a standalone
                      // call site). Best-effort dispatch.
                      try {
                        ctx.read<ApkProtectionBloc>().add(
                              MarkAppTrustedEvent(packageId: app.packageName),
                            );
                      } catch (_) {
                        // No bloc available — quietly skip.
                      }
                    },
                  );
                },
              ),
            ),
            _buildFooter(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Color accent, bool hasFlagged, int count) {
    final title = hasFlagged
        ? 'Xavfli ilovalar topildi'
        : 'Tasdiqlanmagan ilovalar topildi';
    final body = hasFlagged
        ? "Quyidagi ilovalar zararli bo'lishi mumkin. Iltimos, ularni "
            "tezda o'chiring."
        : "Quyidagi ilovalarni Play Store orqali tasdiqlay olmadik. "
            "Ular qonuniy bo'lishi mumkin, lekin agar ularni o'rnatganingizni "
            "eslamasangiz, ehtiyot bo'ling.";

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  hasFlagged ? Icons.warning_amber_rounded : Icons.info_outline,
                  color: accent,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            body,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 10),
          Text(
            '$count ta ilova · ${result.totalScanned} ta tekshirildi',
            style: const TextStyle(color: Colors.white38, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              onDismiss?.call();
            },
            child: const Text(
              'Yopish',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }
}
