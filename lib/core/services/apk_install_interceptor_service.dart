import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../features/apk_protection/data/models/apk_install_payload.dart';

/// Wrapper around the `uz.aisurface.aimuhofiz/apk_intercept` MethodChannel.
///
/// Hosted by the dedicated [apkWarningMain] Dart entry point (its own Flutter
/// engine inside [ApkInstallInterceptorActivity]). Dart pulls the payload from
/// native via the `onWarningReady` push, and pushes the user's decision back
/// via `proceedInstall` or `cancelInstall`.
class ApkInstallInterceptorService {
  static const _channel = MethodChannel('uz.aisurface.aimuhofiz/apk_intercept');

  ApkInstallInterceptorService({MethodChannel? channel})
      : _channelOverride = channel {
    (channel ?? _channel).setMethodCallHandler(_handleMethodCall);
  }

  final MethodChannel? _channelOverride;
  MethodChannel get _ch => _channelOverride ?? _channel;

  final _payloadController = StreamController<ApkInstallPayload>.broadcast();
  final _errorController = StreamController<String>.broadcast();

  /// Stream of warning payloads pushed by native (`onWarningReady`).
  Stream<ApkInstallPayload> get payloads => _payloadController.stream;

  /// Stream of native-reported errors (`onWarningError`).
  Stream<String> get errors => _errorController.stream;

  Future<bool> proceedInstall() async {
    try {
      final ok = await _ch.invokeMethod<bool>('proceedInstall');
      return ok ?? false;
    } on PlatformException catch (e) {
      debugPrint('ApkInstallInterceptorService.proceedInstall: $e');
      return false;
    }
  }

  Future<bool> cancelInstall() async {
    try {
      final ok = await _ch.invokeMethod<bool>('cancelInstall');
      return ok ?? false;
    } on PlatformException catch (e) {
      debugPrint('ApkInstallInterceptorService.cancelInstall: $e');
      return false;
    }
  }

  Future<dynamic> _handleMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'onWarningReady':
        final args = call.arguments;
        if (args is Map) {
          try {
            _payloadController.add(ApkInstallPayload.fromMap(args));
          } catch (e) {
            _errorController.add('Yaroqsiz fayl maʼlumotlari: $e');
          }
        }
        break;
      case 'onWarningError':
        if (call.arguments is String) {
          _errorController.add(call.arguments as String);
        }
        break;
    }
    return null;
  }

  @visibleForTesting
  Future<void> handleTestCall(MethodCall call) => _handleMethodCall(call);

  void dispose() {
    _payloadController.close();
    _errorController.close();
  }
}
