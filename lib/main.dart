import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'core/config/api_config.dart';
import 'core/services/apk_protection_service.dart';
import 'core/services/auth_service.dart';
import 'core/services/sip_service.dart';
import 'core/services/sip_config_service.dart';
import 'core/services/telecom_bridge_service.dart';
import 'core/services/apk_install_interceptor_service.dart';
import 'features/apk_protection/presentation/bloc/apk_protection_bloc.dart';
import 'features/apk_protection/presentation/pages/apk_warning_page.dart';
import 'features/apk_protection/presentation/pages/apk_warnings_history_page.dart';
import 'features/apk_protection/presentation/pages/unverified_apps_modal.dart';
import 'features/apk_protection/presentation/widgets/apk_warning_banner.dart';
import 'features/fraud_detection/presentation/pages/login_page.dart';
import 'features/fraud_detection/presentation/pages/main_navigation.dart';
import 'features/fraud_detection/presentation/pages/ongoing_threat_page.dart';
import 'core/services/threat_overlay_service.dart';
import 'core/services/call_monitoring_service.dart';
import 'core/services/sound_alert_service.dart';
import 'core/services/audio_recording_service.dart';
import 'core/services/permission_service.dart';
import 'core/theme/fraud_detection_theme.dart';
import 'injection_container.dart' as di;
import 'injection_container.dart' show sl;
import 'features/fraud_detection/presentation/pages/threat_overlay_widget.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Only do the *minimum* needed for the first frame here. Everything else
  // is deferred to _bootstrapBackgroundServices() after runApp(), so the
  // native launch splash (Android 12+ shows the launcher icon) is replaced
  // by the Dart UI immediately. Previously, `CallMonitoringService.initialize()`
  // chained into `speech_to_text.initialize()` which on first launch hung
  // waiting for RECORD_AUDIO permission — keeping the user stuck on the logo.
  await ApiConfig.init();
  await di.init();

  // Synchronous platform-channel setup. Cheap and required before native
  // dialer intents arrive, so it stays on the critical path.
  TelecomBridgeService.initialize();

  // Wire native call lifecycle from FiribInCallService → CallMonitoringService.
  // Without this, when the app is the default dialer and a real call arrives,
  // the InCallService notifies Flutter via MethodChannel but nothing listens —
  // so the threat overlay never fires. (For SIP calls, CallBloc handles its
  // own monitoring lifecycle.)
  _wireNativeCallMonitoring();

  runApp(const MyApp());

  // Heavy / permission-dependent initialization runs in the background
  // after the first frame. None of these are required for the UI to render
  // and they will be re-checked / re-attempted by their consumers on demand.
  _bootstrapBackgroundServices();
}

void _wireNativeCallMonitoring() {
  // Start monitoring (with overlay enabled) the moment a system call goes
  // ACTIVE — i.e. the user has actually picked up. We don't start at RINGING
  // because no audio is flowing yet.
  TelecomBridgeService.onNativeCallStateChanged((state, number) {
    debugPrint('main: native call $number → $state');
    if (state == 'ACTIVE') {
      final service = CallMonitoringService();
      if (!service.isMonitoring) {
        unawaited(
          service.startMonitoringCall(
            number,
            direction: 'incoming',
            callType: 'native',
            // Real calls happen *outside* our app — the overlay is the only
            // way to alert the user, so leave it enabled (the default).
          ).catchError((Object e) {
            debugPrint('main: startMonitoringCall (native) failed: $e');
          }),
        );
      }
    } else if (state == 'DISCONNECTED') {
      final service = CallMonitoringService();
      if (service.isMonitoring) {
        unawaited(service.stopMonitoringCall().then((_) {}));
      }
    }
  });

  // Belt-and-braces: also stop monitoring when the call is removed
  // entirely (covers cases where DISCONNECTED didn't fire first).
  TelecomBridgeService.onNativeCallRemoved(() {
    debugPrint('main: native call removed');
    final service = CallMonitoringService();
    if (service.isMonitoring) {
      unawaited(service.stopMonitoringCall().then((_) {}));
    }
  });
}

/// Kick off the non-blocking service warmup. Failures here are logged but
/// must not abort app startup — every consumer of these services tolerates
/// "not yet initialized" by retrying on first use.
void _bootstrapBackgroundServices() {
  unawaited(SoundAlertService().initialize());
  unawaited(ThreatOverlayService.initialize());
  unawaited(CallMonitoringService().initialize());
  unawaited(ApkProtectionService().initialize());
  AudioRecordingService.cleanupOldRecordings();
}

/// Initialize SIP after successful authentication.
Future<void> initializeSip() async {
  try {
    final config = await SipConfigService.fetchConfig();
    if (config != null) {
      await SipService().initialize(config);
      debugPrint('SIP initialized successfully');
    } else {
      debugPrint('SIP config not available, skipping SIP initialization');
    }
  } catch (e) {
    debugPrint('Failed to initialize SIP: $e');
  }
}

@pragma("vm:entry-point")
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: ThreatOverlayWidget(),
    ),
  );
}

/// Entry point for the [ApkInstallInterceptorActivity] Flutter engine.
///
/// Runs a minimal MaterialApp with the full-screen [ApkWarningPage]. The
/// native side pushes the install payload via the
/// `uz.aisurface.aimuhofiz/apk_intercept` MethodChannel.
@pragma("vm:entry-point")
void apkWarningMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The hash check fires the moment the install payload arrives, so the key
  // must be resolved before runApp.
  await ApiConfig.init();
  final service = ApkInstallInterceptorService();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildFraudDetectionTheme(isDark: true),
      themeMode: ThemeMode.dark,
      home: ApkWarningPage(service: service),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  final PermissionService _permissionService = PermissionService();
  late final ApkProtectionBloc _apkProtectionBloc;

  @override
  void initState() {
    super.initState();
    _apkProtectionBloc = sl<ApkProtectionBloc>();
    _initializeApp();
  }

  @override
  void dispose() {
    _hideApkWarningBanner();
    _apkProtectionBloc.close();
    super.dispose();
  }

  Future<void> _initializeApp() async {
    // Request permissions after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _requestPermissions();
      await _checkForStoredThreat();
      _apkProtectionBloc.add(const ScanInstalledAppsEvent());
    });
  }

  Future<void> _requestPermissions() async {
    final context = navigatorKey.currentContext;
    if (context == null) return;

    // Check if all permissions are already granted
    final alreadyGranted = await _permissionService.areAllPermissionsGranted();
    if (alreadyGranted) {
      debugPrint('All permissions already granted, skipping request');
      return;
    }

    // Check if permissions have already been requested before
    final alreadyRequested = await _permissionService.hasPermissionsBeenRequested();
    if (alreadyRequested) {
      debugPrint('Permissions already requested before, skipping');
      return;
    }

    if (!context.mounted) return;

    // Show permission rationale first (only on first launch)
    await _permissionService.showPermissionRationale(context);

    if (!context.mounted) return;

    // Request all permissions
    final allGranted = await _permissionService.requestAllPermissions(context);

    if (!allGranted) {
      debugPrint('Not all permissions were granted');
    }
  }

  Future<void> _checkForStoredThreat() async {
    // Check if app was opened from threat overlay/notification.
    final threatData = await ThreatOverlayService.getStoredThreatData();
    if (threatData == null) return;

    // Only honor stored threats that are recent. Stored data lives in
    // SharedPreferences across sessions, so without a recency check we'd
    // re-push OngoingThreatPage on every cold start days after the call.
    final timestampStr = threatData['timestamp'] as String?;
    final stamped = timestampStr != null ? DateTime.tryParse(timestampStr) : null;
    final age = stamped != null
        ? DateTime.now().difference(stamped)
        : const Duration(hours: 1);
    if (age >= const Duration(minutes: 5)) {
      await ThreatOverlayService.clearStoredThreatData();
      return;
    }

    // Consume the stored data so it doesn't re-fire on the next cold start.
    await ThreatOverlayService.clearStoredThreatData();

    if (navigatorKey.currentContext == null) return;

    Future.delayed(const Duration(milliseconds: 500), () {
      final ctx = navigatorKey.currentContext;
      if (ctx == null || !ctx.mounted) return;
      Navigator.of(ctx).push(
        MaterialPageRoute(
          builder: (context) => OngoingThreatPage(
            fraudResult: ThreatOverlayService.currentThreat,
            phoneNumber: ThreatOverlayService.currentPhoneNumber,
          ),
        ),
      );
    });
  }

  void _showApkAuditModal(ApkProtectionConcerned state) {
    final ctx = navigatorKey.currentContext;
    if (ctx == null) return;
    UnverifiedAppsModal.show(
      ctx,
      result: state.result,
      onDismiss: () => _apkProtectionBloc.add(const DismissModalEvent()),
    );
  }

  OverlayEntry? _activeBanner;
  Timer? _bannerAutoHideTimer;

  void _showApkWarningBanner(ApkWarningActive state) {
    final overlayState = navigatorKey.currentState?.overlay;
    if (overlayState == null) return;
    _hideApkWarningBanner();

    final entry = OverlayEntry(
      builder: (ctx) => Align(
        alignment: Alignment.topCenter,
        child: ApkWarningBanner(
          warning: state.warning,
          onDismiss: () {
            _hideApkWarningBanner();
            _apkProtectionBloc.add(const ApkWarningDismissedEvent());
          },
          onTap: () {
            _hideApkWarningBanner();
            _apkProtectionBloc.add(const ApkWarningDismissedEvent());
            final navCtx = navigatorKey.currentContext;
            if (navCtx != null) {
              Navigator.of(navCtx).push(
                MaterialPageRoute(
                  builder: (_) => const ApkWarningsHistoryPage(),
                ),
              );
            }
          },
        ),
      ),
    );
    overlayState.insert(entry);
    _activeBanner = entry;
    _bannerAutoHideTimer = Timer(const Duration(seconds: 8), () {
      _hideApkWarningBanner();
      _apkProtectionBloc.add(const ApkWarningDismissedEvent());
    });
  }

  void _hideApkWarningBanner() {
    _bannerAutoHideTimer?.cancel();
    _bannerAutoHideTimer = null;
    _activeBanner?.remove();
    _activeBanner = null;
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ApkProtectionBloc>.value(
      value: _apkProtectionBloc,
      child: MaterialApp(
        title: 'AI Muhofiz',
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: buildFraudDetectionTheme(isDark: true),
        themeMode: ThemeMode.dark,
        home: const _AuthGate(),
        routes: {
          '/threat': (context) {
            return OngoingThreatPage(
              fraudResult: ThreatOverlayService.currentThreat,
              phoneNumber: ThreatOverlayService.currentPhoneNumber,
            );
          },
        },
        builder: (context, child) {
          return MultiBlocListener(
            listeners: [
              BlocListener<ApkProtectionBloc, ApkProtectionState>(
                listenWhen: (prev, curr) =>
                    curr is ApkProtectionConcerned && !curr.modalDismissed,
                listener: (context, state) {
                  if (state is ApkProtectionConcerned) {
                    _showApkAuditModal(state);
                  }
                },
              ),
              BlocListener<ApkProtectionBloc, ApkProtectionState>(
                listenWhen: (prev, curr) => curr is ApkWarningActive,
                listener: (context, state) {
                  if (state is ApkWarningActive) {
                    _showApkWarningBanner(state);
                  }
                },
              ),
            ],
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}

/// Checks stored auth token and routes to LoginPage or MainNavigation.
class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final loggedIn = await AuthService.isLoggedIn();

    if (!mounted) return;

    // Initialize SIP if user is logged in
    if (loggedIn) {
      initializeSip();
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) =>
            loggedIn ? const MainNavigation() : const LoginPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Brief splash while checking auth
    return const Scaffold(
      backgroundColor: Color(0xFF0F1720),
      body: Center(
        child: CircularProgressIndicator(color: Color(0xFF34495E)),
      ),
    );
  }
}
