import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/services/apk_install_interceptor_service.dart';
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

  const ApkWarningPage({
    super.key,
    required this.service,
    this.initialPayload,
    this.countdown = const Duration(seconds: 5),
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

  @override
  void initState() {
    super.initState();
    _payload = widget.initialPayload;
    _remainingSeconds = widget.countdown.inSeconds;
    if (_payload != null) _startCountdown();

    _payloadSub = widget.service.payloads.listen((p) {
      if (!mounted) return;
      setState(() {
        _payload = p;
        _error = null;
        _remainingSeconds = widget.countdown.inSeconds;
      });
      _startCountdown();
    });
    _errorSub = widget.service.errors.listen((e) {
      if (!mounted) return;
      setState(() => _error = e);
    });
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
          else if (payload != null)
            _buildPayloadCard(payload, source),
          const Spacer(),
          _buildButtons(),
          const SizedBox(height: 8),
        ],
      ),
    );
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
