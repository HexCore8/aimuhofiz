import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/auth_service.dart';
import '../../../../core/services/permission_service.dart';
import '../../../../core/services/telecom_bridge_service.dart';
import '../../../../core/services/apk_protection_service.dart';
import '../../../apk_protection/presentation/bloc/apk_protection_bloc.dart';
import '../../../apk_protection/presentation/pages/apk_audit_page.dart';
import '../../../apk_protection/presentation/pages/apk_protection_onboarding_page.dart';
import '../../../apk_protection/presentation/pages/apk_warnings_history_page.dart';
import '../../../apk_protection/presentation/pages/trusted_apps_page.dart';
import '../../../apk_protection/presentation/widgets/ios_unavailable_banner.dart';
import '../../../dialer/presentation/bloc/sip_registration_bloc.dart';

/// Settings page: SIP status, default dialer toggle, logout.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> with WidgetsBindingObserver {
  bool _isDefaultDialer = false;
  bool _isNlEnabled = false;
  DateTime? _lastScanAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkDefaultDialer();
    _checkNotificationListener();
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

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-poll the listener state when returning from system settings.
    if (state == AppLifecycleState.resumed) {
      _checkNotificationListener();
    }
  }

  Future<void> _checkDefaultDialer() async {
    final result = await TelecomBridgeService.isDefaultDialer();
    if (mounted) {
      setState(() => _isDefaultDialer = result);
    }
  }

  Future<void> _checkNotificationListener() async {
    if (!Platform.isAndroid) return;
    final enabled = await PermissionService().isNotificationListenerEnabled();
    if (mounted) {
      setState(() => _isNlEnabled = enabled);
    }
  }

  Future<void> _requestDefaultDialer() async {
    await TelecomBridgeService.requestDefaultDialer();
    await _checkDefaultDialer();
  }

  Future<void> _toggleNotificationListener() async {
    final seen = await ApkProtectionOnboardingPage.hasBeenSeen();
    if (!mounted) return;
    if (!seen) {
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => const ApkProtectionOnboardingPage(),
        ),
      );
    } else {
      await PermissionService().openNotificationListenerSettings();
    }
    await _checkNotificationListener();
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2D3D),
        title: const Text(
          'Chiqish',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          "Hisobdan chiqishni xohlaysizmi?",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Yo'q"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Ha',
              style: TextStyle(color: Color(0xFFD32F2F)),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await AuthService.logout();
      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1720),
      appBar: AppBar(
        title: const Text('Sozlamalar'),
        backgroundColor: const Color(0xFF0F1720),
        elevation: 0,
      ),
      body: ListView(
        children: [
          // SIP Registration Status
          _buildSectionHeader('SIP Holati'),
          BlocBuilder<SipRegistrationBloc, SipRegistrationState>(
            builder: (context, state) {
              final Color statusColor;
              final String statusText;
              final IconData statusIcon;

              if (state is SipRegistered) {
                statusColor = const Color(0xFF2ECC71);
                statusText = 'Ulangan';
                statusIcon = Icons.check_circle;
              } else if (state is SipRegistering) {
                statusColor = const Color(0xFFFFC107);
                statusText = 'Ulanmoqda...';
                statusIcon = Icons.sync;
              } else if (state is SipRegistrationFailed) {
                statusColor = const Color(0xFFD32F2F);
                statusText = 'Xatolik: ${state.reason ?? "noma'lum"}';
                statusIcon = Icons.error;
              } else {
                statusColor = Colors.grey;
                statusText = 'Ulanmagan';
                statusIcon = Icons.circle_outlined;
              }

              return _buildTile(
                icon: statusIcon,
                iconColor: statusColor,
                title: "VoIP holati",
                subtitle: statusText,
                trailing: state is SipRegistered
                    ? null
                    : TextButton(
                        onPressed: () {
                          context
                              .read<SipRegistrationBloc>()
                              .add(const RegisterEvent());
                        },
                        child: const Text('Ulash'),
                      ),
              );
            },
          ),

          const Divider(color: Colors.white12),

          // Default Dialer
          _buildSectionHeader("Standart Dastur"),
          _buildTile(
            icon: _isDefaultDialer ? Icons.check_circle : Icons.phone,
            iconColor:
                _isDefaultDialer ? const Color(0xFF2ECC71) : Colors.white54,
            title: "Standart telefon ilovasi",
            subtitle: _isDefaultDialer
                ? "FiribLock standart telefon ilovasi"
                : "FiribLock standart qilib o'rnating",
            trailing: _isDefaultDialer
                ? null
                : TextButton(
                    onPressed: _requestDefaultDialer,
                    child: const Text("O'rnatish"),
                  ),
          ),

          const Divider(color: Colors.white12),

          // APK Protection
          _buildSectionHeader('APK Himoyasi'),
          _buildApkProtectionSection(),

          const Divider(color: Colors.white12),

          // Account
          _buildSectionHeader("Hisob"),
          FutureBuilder<String?>(
            future: AuthService.getUsername(),
            builder: (context, snapshot) {
              return _buildTile(
                icon: Icons.person,
                iconColor: const Color(0xFF3B82F6),
                title: snapshot.data ?? 'Foydalanuvchi',
                subtitle: "Hisob nomi",
              );
            },
          ),
          _buildTile(
            icon: Icons.logout,
            iconColor: const Color(0xFFD32F2F),
            title: 'Chiqish',
            subtitle: "Hisobdan chiqish",
            onTap: _logout,
          ),

          const SizedBox(height: 32),

          // App version
          Center(
            child: Text(
              'FiribLock v1.0.0',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 12),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildApkProtectionSection() {
    if (!Platform.isAndroid) {
      return const IosUnavailableBanner();
    }
    return Column(
      children: [
        _buildAuditTile(),
        const SizedBox(height: 4),
        _buildNotificationListenerTile(),
        _buildWarningsHistoryTile(),
        _buildTrustedAppsTile(),
      ],
    );
  }

  Widget _buildTrustedAppsTile() {
    return _buildTile(
      icon: Icons.verified_user_outlined,
      iconColor: const Color(0xFF2ECC71),
      title: 'Ishonchli ilovalar',
      subtitle: "Qoʻlda ishonchli deb belgilangan ilovalarni boshqarish",
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const TrustedAppsPage()),
      ),
    );
  }

  Widget _buildNotificationListenerTile() {
    return _buildTile(
      icon: _isNlEnabled ? Icons.notifications_active : Icons.notifications_off,
      iconColor: _isNlEnabled ? const Color(0xFF2ECC71) : Colors.white54,
      title: 'Messenjer xabarnomalari',
      subtitle: _isNlEnabled
          ? "Yoqilgan — APK xabarlari aniqlanadi"
          : "O'chirilgan — bosing va yoqing",
      trailing: TextButton(
        onPressed: _toggleNotificationListener,
        child: Text(_isNlEnabled ? 'Sozlamalar' : 'Yoqish'),
      ),
    );
  }

  Widget _buildWarningsHistoryTile() {
    return _buildTile(
      icon: Icons.history,
      iconColor: const Color(0xFF3B82F6),
      title: 'APK ogohlantirishlari tarixi',
      subtitle: "Avval aniqlangan APK xabarlari ro'yxati",
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const ApkWarningsHistoryPage(),
        ),
      ),
    );
  }

  Widget _buildAuditTile() {
    return BlocConsumer<ApkProtectionBloc, ApkProtectionState>(
      listenWhen: (prev, curr) =>
          curr is ApkProtectionAllClear ||
          curr is ApkProtectionConcerned ||
          curr is ApkProtectionError ||
          curr is ApkProtectionUnavailable,
      listener: (ctx, _) => _refreshLastScanAt(),
      builder: (context, state) {
        final IconData icon;
        final Color color;
        final String title;
        final String subtitle;

        if (state is ApkProtectionScanning) {
          icon = Icons.sync;
          color = const Color(0xFFFFC107);
          title = "Ilovalar tekshirilmoqda...";
          subtitle = "Iltimos kuting";
        } else if (state is ApkProtectionAllClear) {
          icon = Icons.verified_user;
          color = const Color(0xFF2ECC71);
          title = "Barcha ilovalar tasdiqlangan";
          subtitle = "${state.totalScanned} ta tekshirildi · "
              "Oxirgi: ${_formatRelative(_lastScanAt)}";
        } else if (state is ApkProtectionConcerned) {
          final count =
              state.result.unverified.length + state.result.flagged.length;
          icon = state.result.flagged.isNotEmpty
              ? Icons.warning_amber_rounded
              : Icons.info_outline;
          color = state.result.flagged.isNotEmpty
              ? const Color(0xFFD32F2F)
              : const Color(0xFFFFC107);
          title = "$count ta tasdiqlanmagan ilova";
          subtitle = "Oxirgi tekshiruv: ${_formatRelative(_lastScanAt)}";
        } else if (state is ApkProtectionError) {
          icon = Icons.error_outline;
          color = const Color(0xFFD32F2F);
          title = "Tekshiruv xatosi";
          subtitle = state.message;
        } else if (state is ApkProtectionUnavailable) {
          icon = Icons.help_outline;
          color = Colors.white54;
          title = "Ilovalar roʻyxati olinmadi";
          subtitle = "Qurilma yoki ruxsatlar bilan muammo boʻlishi mumkin";
        } else {
          icon = Icons.shield_outlined;
          color = const Color(0xFF3B82F6);
          title = "Ilovalarni tekshirish";
          subtitle = _lastScanAt == null
              ? "Tekshiruv hali yoʻq"
              : "Oxirgi tekshiruv: ${_formatRelative(_lastScanAt)}";
        }

        return _buildTile(
          icon: icon,
          iconColor: color,
          title: title,
          subtitle: subtitle,
          trailing: const Icon(Icons.chevron_right, color: Colors.white38),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ApkAuditPage()),
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF3B82F6),
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: iconColor),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: Colors.white54, fontSize: 13),
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }
}
