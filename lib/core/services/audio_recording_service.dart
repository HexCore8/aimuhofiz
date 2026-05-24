import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:record/record.dart';

/// Service that owns the device microphone, records call audio to a local WAV
/// file, and re-broadcasts the raw PCM stream so other consumers (e.g. the
/// WebSocket streaming pipeline) can subscribe without opening a second
/// `AudioRecorder` against the same hardware microphone.
///
/// Format: 16 kHz · 16-bit · mono PCM written as a standard WAV file. WAV is
/// chosen over AAC m4a so that a single PCM stream can simultaneously feed
/// the file writer AND the WebSocket pipeline — the `record` package can
/// only hold one encoder per recorder, so attempting to run AAC and PCM
/// recorders in parallel produces silent audio on most Android devices.
class AudioRecordingService {
  static final AudioRecordingService _instance =
      AudioRecordingService._internal();
  factory AudioRecordingService() => _instance;
  AudioRecordingService._internal();

  // Audio format constants — must match server expectations on `/api/v1/stream`.
  static const int _sampleRate = 16000;
  static const int _bitsPerSample = 16;
  static const int _channels = 1;
  static const int _wavHeaderSize = 44;

  AudioRecorder? _recorder;
  String? _currentFilePath;
  bool _isRecording = false;

  RandomAccessFile? _wavFile;
  int _pcmByteCount = 0;
  StreamSubscription<Uint8List>? _recorderSubscription;
  StreamController<Uint8List>? _pcmController;

  /// Long-lived broadcast controller for amplitude updates. Re-used across
  /// sessions because UI subscribers attach before recording starts and we
  /// want them to keep receiving values across stop/restart.
  final StreamController<double> _amplitudeController =
      StreamController<double>.broadcast();

  /// Smoothed amplitude (0..1) so the UI doesn't jitter on every chunk.
  double _lastEmittedAmplitude = 0.0;

  bool get isRecording => _isRecording;
  String? get currentFilePath => _currentFilePath;

  /// Broadcast PCM stream from the active recording session. Subscribe to
  /// receive raw 16 kHz / 16-bit / mono PCM chunks. Returns an empty stream
  /// when no recording is in progress.
  Stream<Uint8List> get pcmStream =>
      _pcmController?.stream ?? const Stream.empty();

  /// Broadcast amplitude stream (RMS, normalised to 0..1) derived from the
  /// PCM chunks. Survives across recording sessions so UI subscribers can
  /// connect early. Emits 0.0 between sessions.
  Stream<double> get amplitudeStream => _amplitudeController.stream;

  /// Start recording audio for a call. Returns the WAV file path on success,
  /// or null if the microphone is unavailable or the recorder fails to start.
  Future<String?> startRecording(String phoneNumber) async {
    if (_isRecording) {
      debugPrint('AudioRecordingService: already recording — ignoring start');
      return _currentFilePath;
    }

    try {
      _recorder ??= AudioRecorder();

      final hasPermission = await _recorder!.hasPermission();
      if (!hasPermission) {
        debugPrint('AudioRecordingService: Microphone permission not granted');
        return null;
      }

      final dir = await _getRecordingsDirectory();
      final sanitized = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = '${sanitized}_$timestamp.wav';
      _currentFilePath = p.join(dir.path, fileName);

      // Open the WAV file and reserve space for the header (rewritten on stop).
      final file = File(_currentFilePath!);
      _wavFile = await file.open(mode: FileMode.write);
      await _wavFile!.writeFrom(_buildWavHeader(0));
      _pcmByteCount = 0;

      _pcmController = StreamController<Uint8List>.broadcast();

      final stream = await _recorder!.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: _sampleRate,
          numChannels: _channels,
          autoGain: true,
          echoCancel: true,
          noiseSuppress: true,
        ),
      );

      _recorderSubscription = stream.listen(
        _onPcmChunk,
        onError: (e) => debugPrint('AudioRecordingService: PCM stream error: $e'),
      );

      _isRecording = true;
      debugPrint('AudioRecordingService: Recording started → $_currentFilePath');
      return _currentFilePath;
    } catch (e) {
      debugPrint('AudioRecordingService: Failed to start recording: $e');
      await _cleanupOnFailure();
      return null;
    }
  }

  Future<void> _onPcmChunk(Uint8List chunk) async {
    if (!_isRecording) return;
    _pcmByteCount += chunk.length;
    try {
      await _wavFile?.writeFrom(chunk);
    } catch (e) {
      debugPrint('AudioRecordingService: WAV write error: $e');
    }
    _pcmController?.add(chunk);
    _emitAmplitude(chunk);
  }

  /// Compute RMS of a 16-bit signed little-endian PCM chunk and emit a
  /// smoothed 0..1 amplitude. Smoothing uses an attack/release filter so the
  /// UI ring grows quickly on speech onset and decays gradually on silence
  /// — feels alive without flickering on every sample.
  void _emitAmplitude(Uint8List chunk) {
    if (chunk.length < 2 || _amplitudeController.isClosed) return;

    final view = ByteData.sublistView(chunk);
    final sampleCount = chunk.length ~/ 2;
    int sumSquares = 0;
    for (var i = 0; i < sampleCount; i++) {
      final s = view.getInt16(i * 2, Endian.little);
      sumSquares += s * s;
    }
    final rms = math.sqrt(sumSquares / sampleCount);
    // Map int16 RMS to perceptual 0..1. Pure normalisation by 32768 looks
    // way too dim because typical speech RMS is ~1500-5000. We compress
    // logarithmically so the ring responds at conversational volumes.
    final normalised = (rms / 8000).clamp(0.0, 1.0);
    final perceptual = math.pow(normalised, 0.6).toDouble();

    // Attack fast, release slow.
    final attack = perceptual > _lastEmittedAmplitude ? 0.55 : 0.18;
    final smoothed = _lastEmittedAmplitude +
        (perceptual - _lastEmittedAmplitude) * attack;
    _lastEmittedAmplitude = smoothed.clamp(0.0, 1.0);

    _amplitudeController.add(_lastEmittedAmplitude);
  }

  /// Stop recording and return the WAV file path. Returns null if no recording
  /// was in progress or the file ended up too small to be useful.
  Future<String?> stopRecording() async {
    if (!_isRecording || _recorder == null) {
      debugPrint('AudioRecordingService: No recording in progress');
      return null;
    }

    final pathSnapshot = _currentFilePath;
    final byteCountSnapshot = _pcmByteCount;
    _isRecording = false;

    try {
      await _recorderSubscription?.cancel();
      _recorderSubscription = null;

      try {
        await _recorder!.stop();
      } catch (e) {
        debugPrint('AudioRecordingService: Recorder stop error: $e');
      }

      // Rewrite the WAV header now that we know the final PCM size.
      final wav = _wavFile;
      if (wav != null) {
        try {
          await wav.setPosition(0);
          await wav.writeFrom(_buildWavHeader(byteCountSnapshot));
          await wav.close();
        } catch (e) {
          debugPrint('AudioRecordingService: WAV finalize error: $e');
        }
        _wavFile = null;
      }

      await _pcmController?.close();
      _pcmController = null;
      _currentFilePath = null;

      // Reset amplitude visualisation to silence.
      _lastEmittedAmplitude = 0.0;
      if (!_amplitudeController.isClosed) _amplitudeController.add(0.0);

      if (pathSnapshot == null) return null;
      final file = File(pathSnapshot);
      if (!await file.exists()) {
        debugPrint('AudioRecordingService: WAV file missing after stop');
        return null;
      }

      final fileSize = await file.length();
      // Header alone is 44 bytes — anything below ~5 KB is unusable audio.
      if (byteCountSnapshot == 0 || fileSize < _wavHeaderSize + 1000) {
        debugPrint(
          'AudioRecordingService: Recording too small ($fileSize bytes), deleting',
        );
        try {
          await file.delete();
        } catch (_) {}
        return null;
      }

      debugPrint(
        'AudioRecordingService: Recording stopped → $pathSnapshot ($fileSize bytes, $byteCountSnapshot pcm)',
      );
      return pathSnapshot;
    } catch (e) {
      debugPrint('AudioRecordingService: Failed to stop recording: $e');
      await _cleanupOnFailure();
      return null;
    }
  }

  Future<void> _cleanupOnFailure() async {
    _isRecording = false;
    await _recorderSubscription?.cancel();
    _recorderSubscription = null;
    await _pcmController?.close();
    _pcmController = null;
    try {
      await _wavFile?.close();
    } catch (_) {}
    _wavFile = null;
    _currentFilePath = null;
    _pcmByteCount = 0;
    _lastEmittedAmplitude = 0.0;
    if (!_amplitudeController.isClosed) _amplitudeController.add(0.0);
  }

  /// Build a 44-byte WAV/PCM header. [dataSize] is the PCM payload byte count.
  static Uint8List _buildWavHeader(int dataSize) {
    const byteRate = _sampleRate * _channels * _bitsPerSample ~/ 8;
    const blockAlign = _channels * _bitsPerSample ~/ 8;
    final riffSize = 36 + dataSize;

    final header = ByteData(44);
    // "RIFF"
    header.setUint8(0, 0x52);
    header.setUint8(1, 0x49);
    header.setUint8(2, 0x46);
    header.setUint8(3, 0x46);
    header.setUint32(4, riffSize, Endian.little);
    // "WAVE"
    header.setUint8(8, 0x57);
    header.setUint8(9, 0x41);
    header.setUint8(10, 0x56);
    header.setUint8(11, 0x45);
    // "fmt "
    header.setUint8(12, 0x66);
    header.setUint8(13, 0x6D);
    header.setUint8(14, 0x74);
    header.setUint8(15, 0x20);
    header.setUint32(16, 16, Endian.little); // fmt chunk size (PCM)
    header.setUint16(20, 1, Endian.little); // audio format = PCM
    header.setUint16(22, _channels, Endian.little);
    header.setUint32(24, _sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, blockAlign, Endian.little);
    header.setUint16(34, _bitsPerSample, Endian.little);
    // "data"
    header.setUint8(36, 0x64);
    header.setUint8(37, 0x61);
    header.setUint8(38, 0x74);
    header.setUint8(39, 0x61);
    header.setUint32(40, dataSize, Endian.little);

    return header.buffer.asUint8List();
  }

  /// Delete a recording file.
  static Future<void> deleteRecording(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
        debugPrint('AudioRecordingService: Deleted recording $path');
      }
    } catch (e) {
      debugPrint('AudioRecordingService: Failed to delete recording: $e');
    }
  }

  /// Remove recordings older than 30 days.
  static Future<void> cleanupOldRecordings() async {
    try {
      final dir = await _getRecordingsDirectoryStatic();
      if (!await dir.exists()) return;

      final cutoff = DateTime.now().subtract(const Duration(days: 30));
      final entries = dir.listSync();
      int deleted = 0;

      for (final entry in entries) {
        if (entry is File) {
          final stat = await entry.stat();
          if (stat.modified.isBefore(cutoff)) {
            await entry.delete();
            deleted++;
          }
        }
      }

      if (deleted > 0) {
        debugPrint('AudioRecordingService: Cleaned up $deleted old recordings');
      }
    } catch (e) {
      debugPrint('AudioRecordingService: Cleanup error: $e');
    }
  }

  Future<Directory> _getRecordingsDirectory() async {
    return _getRecordingsDirectoryStatic();
  }

  static Future<Directory> _getRecordingsDirectoryStatic() async {
    final appDir = await getApplicationDocumentsDirectory();
    final recordingsDir = Directory(p.join(appDir.path, 'recordings'));
    if (!await recordingsDir.exists()) {
      await recordingsDir.create(recursive: true);
    }
    return recordingsDir;
  }

  void dispose() {
    _isRecording = false;
    _recorderSubscription?.cancel();
    _recorderSubscription = null;
    _pcmController?.close();
    _pcmController = null;
    try {
      _wavFile?.close();
    } catch (_) {}
    _wavFile = null;
    _recorder?.dispose();
    _recorder = null;
    _currentFilePath = null;
    _pcmByteCount = 0;
    _lastEmittedAmplitude = 0.0;
    _amplitudeController.close();
  }
}
