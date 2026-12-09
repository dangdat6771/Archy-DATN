import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';

class VoiceRecordingResult {
  final String? filePath;
  final String? audioBase64;
  final String mimeType;
  final int durationMs;
  final double maxAmplitude;
  final bool hasVoice;

  const VoiceRecordingResult({
    this.filePath,
    this.audioBase64,
    this.mimeType = 'audio/wav',
    this.durationMs = 0,
    this.maxAmplitude = 0.0,
    this.hasVoice = false,
  });
}

/// Dịch vụ thu âm giọng nói thật từ Microphone (hỗ trợ tai nghe Bluetooth SCO & Mic máy ảo Android)
class VoiceRecorderService {
  static final VoiceRecorderService _instance = VoiceRecorderService._internal();
  factory VoiceRecorderService() => _instance;
  VoiceRecorderService._internal();

  static const MethodChannel _channel = MethodChannel('com.archy.student_app/voice');

  bool _isRecording = false;
  bool get isRecording => _isRecording;

  /// Kiểm tra và xin quyền RECORD_AUDIO trên Android
  Future<bool> ensurePermission() async {
    try {
      final granted = await _channel.invokeMethod<bool>('ensurePermission');
      return granted ?? false;
    } on MissingPluginException {
      // Trên nền tảng không phải Android hoặc khi chạy test
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Bắt đầu thu âm 16kHz 16-bit Mono WAV từ Microphone / Tai nghe Bluetooth
  Future<String?> startRecording() async {
    final hasPerm = await ensurePermission();
    if (!hasPerm) {
      return null;
    }

    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>('startRecording');
      if (res != null && res['started'] == true) {
        _isRecording = true;
        return res['filePath']?.toString();
      }
    } on MissingPluginException {
      _isRecording = true;
      return 'mock_recording.wav';
    } catch (_) {}
    _isRecording = false;
    return null;
  }

  /// Lấy cường độ âm thanh thời gian thực (0.0 -> 1.0) để vẽ sóng âm (Waveform) theo giọng nói thật
  Future<double> getAmplitude() async {
    if (!_isRecording) return 0.0;
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>('getAmplitude');
      if (res != null && res['amplitude'] is num) {
        return (res['amplitude'] as num).toDouble().clamp(0.0, 1.0);
      }
    } catch (_) {}
    return 0.0;
  }

  /// Dừng thu âm và đọc file WAV thành Base64 để gửi lên Backend STT (Gemini Multimodal Audio)
  Future<VoiceRecordingResult> stopRecording() async {
    _isRecording = false;
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>('stopRecording');
      if (res != null) {
        final filePath = res['filePath']?.toString();
        final durationMs = (res['durationMs'] is num) ? (res['durationMs'] as num).toInt() : 0;
        final maxAmp = (res['maxAmplitude'] is num) ? (res['maxAmplitude'] as num).toDouble() : 0.0;
        final hasVoice = res['hasVoice'] == true;

        String? b64;
        if (filePath != null && filePath.isNotEmpty) {
          final file = File(filePath);
          if (await file.exists()) {
            final bytes = await file.readAsBytes();
            if (bytes.length > 44) {
              b64 = base64Encode(bytes);
            }
          }
        }

        return VoiceRecordingResult(
          filePath: filePath,
          audioBase64: b64,
          mimeType: 'audio/wav',
          durationMs: durationMs,
          maxAmplitude: maxAmp,
          hasVoice: hasVoice,
        );
      }
    } catch (_) {}

    return const VoiceRecordingResult(
      filePath: null,
      audioBase64: null,
      mimeType: 'audio/wav',
      durationMs: 0,
      maxAmplitude: 0.0,
      hasVoice: false,
    );
  }

  /// Hủy thu âm hiện tại và xóa file tạm
  Future<void> cancelRecording() async {
    _isRecording = false;
    try {
      await _channel.invokeMethod('cancelRecording');
    } catch (_) {}
  }
}
