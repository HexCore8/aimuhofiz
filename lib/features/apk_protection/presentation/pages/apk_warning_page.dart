import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/services/apk_install_interceptor_service.dart';
import '../../data/datasources/apk_hash_remote_source.dart';
import '../../data/models/apk_hash_verdict.dart';
import '../../data/models/apk_install_payload.dart';
import '../widgets/apk_explainer_sheet.dart';

/// Full-screen warning shown when our activity intercepts an APK install intent.
///
/// Plan decision: the "Install anyway" button is disabled for 5 seconds so the
/// user has to deliberately wait — friction is the point.
class ApkWarningPage extends StatefulWidget {
  final ApkInstallInterceptorService service;

  /// Inject a starting payload for tests. In production this is null and the
  /// page waits for `onWarningReady` over the channel.
  final ApkInstallPayload? initialPayload;

  /// Override the countdown (testing only).
  final Duration countdown;

  /// Hash-check client. Injected for tests; production uses a fresh instance
  /// scoped to this page (the interceptor activity is its own Flutter engine,
  /// so a global singleton would leak across installs).
  @visibleForTesting
  final ApkHashRemoteSource? hashCheckOverride;

  const ApkWarningPage({
    super.key,
    required this.service,
    this.initialPayload,
    this.countdown = const Duration(seconds: 5),
    this.hashCheckOverride,
  });

  @override
  State<ApkWarningPage> createState() => _ApkWarningPageState();
}

class _ApkWarningPageState extends State<ApkWarningPage> {
  ApkInstallPayload? _payload;
  String? _error;
  StreamSubscription<ApkInstallPayload>? _payloadSub;
  StreamSubscription<String>? _errorSub;
  Timer? _countdownTimer;
  int _remainingSeconds = 0;

  late final ApkHashRemoteSource _hashCheck;
  final ApkHashCheckCache _hashCache = ApkHashCheckCache();
  bool _verdictLoading = false;
  ApkHashVerdict? _verdict;
  String? _verdictError;

  @override
  void initState() {
    super.initState();
    _hashCheck = widget.hashCheckOverride ?? ApkHashRemoteSource();
    _payload = widget.initialPayload;
    _remainingSeconds = widget.countdown.inSeconds;
    if (_payload != null) {
      _startCountdown();
      _maybeStartHashCheck(_payload);
    }

    _payloadSub = widget.service.payloads.listen((p) {
      if (!mounted) return;
      setState(() {
        _payload = p;
        _error = null;
        _remainingSeconds = widget.countdown.inSeconds;
        _verdict = null;
        _verdictError = null;
        _verdictLoading = false;
      });
      _startCountdown();
      _maybeStartHashCheck(p);
    });
    _errorSub = widget.service.errors.listen((e) {
      if (!mounted) return;
      setState(() => _error = e);
    });
  }

  /// Kick off the server-side VirusTotal hash check, if we have a hash and
  /// haven't already looked it up this session. Best-effort: any failure is
  /// logged and surfaced as a soft "could not check" hint, but never blocks
  /// the user's decision.
  void _maybeStartHashCheck(ApkInstallPayload? payload) {
    final hash = payload?.sha256;
    if (hash == null || hash.isEmpty) return;

    final cached = _hashCache.get(hash);
    if (cached != null) {
      setState(() {
        _verdict = cached;
        _verdictError = null;
        _verdictLoading = false;
      });
      return;
    }

    setState(() {
      _verdictLoading = true;
      _verdict = null;
      _verdictError = null;
    });

    unawaited(_runHashCheck(hash));
  }

  Future<void> _runHashCheck(String hash) async {
    try {
      final result = await _hashCheck.check(hash);
      _hashCache.put(hash, result);
      if (!mounted) return;
      // Drop the result if the user navigated to a different payload while
      // we were in flight.
      if (_payload?.sha256 != hash) return;
      setState(() {
        _verdict = result;
        _verdictLoading = false;
        _verdictError = null;
      });
    } catch (e) {
      debugPrint('ApkWarningPage: hash check failed: $e');
      if (!mounted) return;
      if (_payload?.sha256 != hash) return;
      setState(() {
        _verdictLoading = false;
        _verdict = null;
        _verdictError = e.toString();
      });
    }
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _remainingSeconds = (_remainingSeconds - 1).clamp(0, 60);
      });
      if (_remainingSeconds <= 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _payloadSub?.cancel();
    _errorSub?.cancel();
    _countdownTimer?.cancel();
    // Only dispose the client we created. A test-injected override is owned
    // by the caller.
    if (widget.hashCheckOverride == null) {
      _hashCheck.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1720),
      body: SafeArea(
        child: _payload == null && _error == null
            ? _buildLoading()
            : _buildContent(),
      ),
    );
  }

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Color(0xFF34495E)),
          SizedBox(height: 16),
          Text(
            'Fayl tekshirilmoqda...',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final payload = _payload;
    final source = payload?.sourceAppLabel;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFFD32F2F).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xFFD32F2F),
                  size: 32,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Text(
                  'Diqqat! APK fayl o‘rnatilmoqchi',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            "Messenjerlardan kelgan APK fayllar firibgarlikning eng keng "
            "tarqalgan yo'lidir. Faylni o'rnatmasdan oldin yaxshilab "
            "o'ylab ko'ring.",
            style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(
                Icons.help_outline,
                color: Color(0xFF9AB6E2),
                size: 18,
              ),
              label: const Text(
                'Bu nima va nega xavfli?',
                style: TextStyle(color: Color(0xFF9AB6E2), fontSize: 13),
              ),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => ApkExplainerSheet.show(context),
            ),
          ),
          const SizedBox(height: 12),
          if (_error != null)
            _buildError(_error!)
          else if (payload != null) ...[
            if (_verdictLoading || _verdict != null || _verdictError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildVerdictBanner(),
              ),
            _buildPayloadCard(payload, source),
          ],
          const Spacer(),
          _buildButtons(),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildVerdictBanner() {
    if (_verdictLoading) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1E2D3D),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          children: const [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFF9AB6E2),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                "Fayl xavfsizligi tekshirilmoqda...",
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }

    if (_verdictError != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF1E2D3D),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          children: const [
            Icon(Icons.cloud_off_outlined,
                color: Color(0xFF9AB6E2), size: 18),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                "Server bilan tekshirib bo'lmadi",
                style: TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ),
          ],
        ),
      );
    }

    final v = _verdict!;
    final (bg, border, icon, accent) = _verdictColors(v.kind);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'VirusTotal: ${v.kind.uzbekLabel}',
                  style: TextStyle(
                    color: accent,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _verdictSubtitle(v),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _verdictSubtitle(ApkHashVerdict v) {
    final summary = v.detectionSummary;
    switch (v.kind) {
      case ApkHashVerdictKind.malicious:
        return summary != null
            ? "$summary antivirus dasturi zararli deb topdi."
            : "Bu fayl zararli deb belgilangan.";
      case ApkHashVerdictKind.suspicious:
        return summary != null
            ? "$summary antivirus dasturi shubhali deb belgiladi."
            : "Bu faylda shubhali belgilar bor.";
      case ApkHashVerdictKind.clean:
        return summary != null
            ? "Hech qanday antivirus ogohlantirmadi ($summary)."
            : "Hozircha hech qanday tahdid topilmadi.";
      case ApkHashVerdictKind.unknown:
        if (v.isBackendUnavailable) {
          return "Tahdid bazasi hozir mavjud emas — fayl tekshirilmagan.";
        }
        return "Bu fayl tahdid bazasida yo'q — bu xavfsiz degani EMAS.";
    }
  }

  (Color, Color, IconData, Color) _verdictColors(ApkHashVerdictKind kind) {
    switch (kind) {
      case ApkHashVerdictKind.malicious:
        return (
          const Color(0xFFD32F2F).withValues(alpha: 0.18),
          const Color(0xFFD32F2F),
          Icons.dangerous_outlined,
          const Color(0xFFFF6B6B),
        );
      case ApkHashVerdictKind.suspicious:
        return (
          const Color(0xFFF57C00).withValues(alpha: 0.18),
          const Color(0xFFF57C00),
          Icons.warning_amber_rounded,
          const Color(0xFFFFB74D),
        );
      case ApkHashVerdictKind.clean:
        return (
          const Color(0xFF2E7D32).withValues(alpha: 0.18),
          const Color(0xFF2E7D32),
          Icons.verified_outlined,
          const Color(0xFF81C784),
        );
      case ApkHashVerdictKind.unknown:
        return (
          const Color(0xFF1E2D3D),
          Colors.white24,
          Icons.help_outline,
          const Color(0xFF9AB6E2),
        );
    }
  }

  Widget _buildError(String error) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFD32F2F).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD32F2F)),
      ),
      child: Text(
        'Faylni ochib bo‘lmadi: $error',
        style: const TextStyle(color: Colors.white, fontSize: 13),
      ),
    );
  }

  Widget _buildPayloadCard(ApkInstallPayload payload, String? source) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2D3D),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row(Icons.insert_drive_file_outlined, 'Fayl', payload.filename),
          const SizedBox(height: 10),
          _row(Icons.straighten, "O'lcham", payload.humanSize),
          if (source != null && source.isNotEmpty) ...[
            const SizedBox(height: 10),
            _row(Icons.send_outlined, 'Yuboruvchi', source),
          ],
          if (payload.shortSha256.isNotEmpty) ...[
            const SizedBox(height: 10),
            _row(Icons.fingerprint, 'SHA-256', payload.shortSha256, mono: true),
          ],
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value, {bool mono = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFF9AB6E2), size: 18),
        const SizedBox(width: 10),
        SizedBox(
          width: 92,
          child: Text(
            label,
            style: const TextStyle(color: Colors.white54, fontSize: 13),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontFamily: mono ? 'monospace' : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildButtons() {
    final ready = _payload != null;
    final installEnabled = ready && _remainingSeconds == 0;

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton(
            onPressed: () {
              widget.service.cancelInstall();
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD32F2F),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              "Bekor qilish (tavsiya)",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: OutlinedButton(
            onPressed: installEnabled
                ? () {
                    widget.service.proceedInstall();
                  }
                : null,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white70,
              side: BorderSide(
                color: installEnabled ? Colors.white38 : Colors.white12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              installEnabled
                  ? "Baribir o'rnatish"
                  : "Baribir o'rnatish ($_remainingSeconds)",
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ),
      ],
    );
  }
}
