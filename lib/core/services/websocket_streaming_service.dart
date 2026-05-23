import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../config/api_config.dart';

/// Result received from the server's real-time streaming endpoint.
class ServerStreamResult {
  final int chunkId;
  final String? partialTranscription;
  final double currentRiskScore;
  final String riskLevel;
  final List<String> activeWarnings;
  final String action; // "monitor" | "warn" | "block"
  final bool shouldTerminate;
  final int dangerStreak;

  const ServerStreamResult({
    required this.chunkId,
    this.partialTranscription,
    required this.currentRiskScore,
    required this.riskLevel,
    required this.activeWarnings,
    required this.action,
    required this.shouldTerminate,
    required this.dangerStreak,
  });

  factory ServerStreamResult.fromJson(Map<String, dynamic> json) {
    return ServerStreamResult(
      chunkId: json['chunk_id'] as int? ?? 0,
      partialTranscription: json['partial_transcription'] as String?,
      currentRiskScore: (json['current_risk_score'] as num? ?? 0).toDouble(),
      riskLevel: json['risk_level'] as String? ?? 'safe',
      activeWarnings: List<String>.from(json['active_warnings'] as List? ?? []),
      action: json['action'] as String? ?? 'monitor',
      shouldTerminate: json['should_terminate'] as bool? ?? false,
      dangerStreak: json['danger_streak'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'chunk_id': chunkId,
        'partial_transcription': partialTranscription,
        'current_risk_score': currentRiskScore,
        'risk_level': riskLevel,
        'active_warnings': activeWarnings,
        'action': action,
        'should_terminate': shouldTerminate,
        'danger_streak': dangerStreak,
      };

  @override
  String toString() =>
      'ServerStreamResult(chunk=$chunkId, risk=$currentRiskScore, level=$riskLevel, action=$action)';
}

/// Service that streams an injected PCM audio stream to the server via
/// WebSocket for real-time server-side fraud detection.
///
/// The service does **not** open the microphone itself — the caller injects
/// a PCM stream (typically from `AudioRecordingService.pcmStream`). This
/// guarantees there is only ever a single `AudioRecorder` instance holding
/// the device microphone, which is required because on most Android devices
/// two parallel recorders silently produce empty audio.
class WebSocketStreamingService {
  static const int _sampleRate = 16000;
  static const int _bytesPerSample = 2; // 16-bit PCM
  static const int _chunkDurationSeconds = 3;
  static const int _chunkSizeBytes =
      _sampleRate * _bytesPerSample * _chunkDurationSeconds; // 96,000 bytes
  static const int _maxRetries = 3;

  WebSocketChannel? _channel;
  StreamSubscription<List<int>>? _audioSubscription;
  StreamSubscription? _wsSubscription;
  Stream<List<int>>? _pcmStream;

  final _resultController = StreamController<ServerStreamResult>.broadcast();
  final List<int> _pcmBuffer = [];

  bool _isStreaming = false;
  int _retryCount = 0;
  bool _shouldReconnect = false;

  /// Stream of results from the server.
  Stream<ServerStreamResult> get resultStream => _resultController.stream;

  /// Whether the service is currently streaming.
  bool get isStreaming => _isStreaming;

  /// Start streaming. [pcmStream] is the data source (typically
  /// `AudioRecordingService.pcmStream`). If null, the WebSocket connection
  /// is still opened but no audio is forwarded — useful when the caller
  /// wants to receive server messages without sending audio.
  Future<void> startStreaming({Stream<List<int>>? pcmStream}) async {
    if (_isStreaming) return;

    _pcmStream = pcmStream;
    _shouldReconnect = true;
    _retryCount = 0;
    await _connect();
  }

  Future<void> _connect() async {
    if (!_shouldReconnect) return;

    try {
      final wsUri = Uri.parse(
        '${ApiConfig.wsUrl}/api/v1/stream?api_key=${ApiConfig.apiKey}',
      );
      debugPrint('WebSocketStreaming: Connecting to $wsUri');

      final channel = WebSocketChannel.connect(wsUri);
      await channel.ready;
      // Bail out if `stopStreaming()` raced ahead while we were connecting.
      if (!_shouldReconnect) {
        try {
          await channel.sink.close();
        } catch (_) {}
        return;
      }
      _channel = channel;
      debugPrint('WebSocketStreaming: Connected');

      _retryCount = 0;
      _isStreaming = true;

      _wsSubscription = channel.stream.listen(
        _onServerMessage,
        onError: _onWsError,
        onDone: _onWsDone,
      );

      _attachAudioSource();
    } catch (e) {
      debugPrint('WebSocketStreaming: Connection failed: $e');
      _isStreaming = false;
      await _tryReconnect();
    }
  }

  /// Attach a fresh listener on the injected PCM stream. Cancels any prior
  /// subscription first so reconnects do not leak listeners.
  void _attachAudioSource() {
    _audioSubscription?.cancel();
    _audioSubscription = null;
    _pcmBuffer.clear();

    final source = _pcmStream;
    if (source == null) {
      debugPrint('WebSocketStreaming: No PCM source provided — server will receive no audio');
      return;
    }

    _audioSubscription = source.listen(
      _onAudioData,
      onError: (e) => debugPrint('WebSocketStreaming: Audio source error: $e'),
    );
    debugPrint('WebSocketStreaming: Subscribed to injected PCM source');
  }

  void _onAudioData(List<int> data) {
    if (!_isStreaming || _channel == null) return;

    _pcmBuffer.addAll(data);

    // Send chunks when we have enough buffered (~3 seconds)
    while (_pcmBuffer.length >= _chunkSizeBytes) {
      final chunk = Uint8List.fromList(
        _pcmBuffer.sublist(0, _chunkSizeBytes),
      );
      _pcmBuffer.removeRange(0, _chunkSizeBytes);

      try {
        _channel!.sink.add(chunk);
      } catch (e) {
        debugPrint('WebSocketStreaming: Error sending chunk: $e');
      }
    }
  }

  void _onServerMessage(dynamic message) {
    try {
      final json = jsonDecode(message as String) as Map<String, dynamic>;
      final result = ServerStreamResult.fromJson(json);
      debugPrint('WebSocketStreaming: $result');
      _resultController.add(result);
    } catch (e) {
      debugPrint('WebSocketStreaming: Error parsing server message: $e');
    }
  }

  void _onWsError(dynamic error) {
    debugPrint('WebSocketStreaming: WebSocket error: $error');
    _isStreaming = false;
    _tryReconnect();
  }

  void _onWsDone() {
    debugPrint('WebSocketStreaming: WebSocket closed');
    _isStreaming = false;
    _tryReconnect();
  }

  Future<void> _tryReconnect() async {
    if (!_shouldReconnect) return;

    _retryCount++;
    if (_retryCount > _maxRetries) {
      debugPrint(
        'WebSocketStreaming: Max retries ($_maxRetries) reached, giving up',
      );
      _shouldReconnect = false;
      return;
    }

    final delay = Duration(seconds: _retryCount * 2); // 2s, 4s, 6s
    debugPrint(
      'WebSocketStreaming: Reconnecting in ${delay.inSeconds}s '
      '(attempt $_retryCount/$_maxRetries)',
    );

    await _cleanupConnection();
    await Future.delayed(delay);

    // Re-check after the delay — `stopStreaming` may have flipped the flag.
    if (!_shouldReconnect) return;
    await _connect();
  }

  /// Stop streaming and close all resources.
  Future<void> stopStreaming() async {
    debugPrint('WebSocketStreaming: Stopping...');
    _shouldReconnect = false;
    _isStreaming = false;

    // Send any remaining buffered audio before closing.
    if (_pcmBuffer.isNotEmpty && _channel != null) {
      try {
        _channel!.sink.add(Uint8List.fromList(_pcmBuffer));
      } catch (_) {}
    }
    _pcmBuffer.clear();

    await _detachAudioSource();
    await _cleanupConnection();
    _pcmStream = null;
    debugPrint('WebSocketStreaming: Stopped');
  }

  Future<void> _detachAudioSource() async {
    await _audioSubscription?.cancel();
    _audioSubscription = null;
  }

  Future<void> _cleanupConnection() async {
    await _wsSubscription?.cancel();
    _wsSubscription = null;

    try {
      await _channel?.sink.close();
    } catch (_) {}
    _channel = null;
  }

  /// Dispose all resources permanently.
  void dispose() {
    _shouldReconnect = false;
    _isStreaming = false;
    _audioSubscription?.cancel();
    _wsSubscription?.cancel();
    try {
      _channel?.sink.close();
    } catch (_) {}
    _channel = null;
    _pcmBuffer.clear();
    _pcmStream = null;
    _resultController.close();
  }
}
