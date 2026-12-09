import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Dịch vụ phát & đệm âm thanh cục bộ giúp giảm giật, loại bỏ tiếng rè/tách
/// đặc biệt trên Android Emulator và mạng chập chờn.
///
/// Nguyên lý tối ưu:
/// 1. Tải file audio 1 lần duy nhất về thư mục tạm (`Directory.systemTemp`)
///    rồi phát bằng `DeviceFileSource` cục bộ thay vì mở stream HTTP mới mỗi lần.
/// 2. Giữ nguyên `MediaPlayer` đã nạp file: khi nghe lại hoặc chuyển đoạn chỉ
///    `seek()` + `resume()` thay vì `stop()` + `play(UrlSource(...))`.
/// 3. Chỉ gọi `setPlaybackRate()` khi tốc độ thực sự thay đổi (tránh kích hoạt
///    bộ kéo giãn Sonic DSP không cần thiết ở 1.0x gây rè trên Android Emulator).
/// 4. Cấu hình `PlayerMode.mediaPlayer` & `AudioContext` chuẩn giọng nói (speech).
class SmoothAudioService {
  SmoothAudioService._();

  static final Map<String, Future<Source>> _inFlight = {};
  static final Map<String, String> _localPathCache = {};

  static final Expando<bool> _configured = Expando<bool>('configured');
  static final Expando<String> _loadedKey = Expando<String>('loadedKey');
  static final Expando<double> _currentRate = Expando<double>('currentRate');

  static bool _globalContextSet = false;

  /// Thiết lập AudioContext tối ưu cho toàn ứng dụng (gọi 1 lần).
  static Future<void> ensureGlobalAudioContext() async {
    if (_globalContextSet) return;
    _globalContextSet = true;
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.speech,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gainTransientMayDuck,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: const {
              AVAudioSessionOptions.mixWithOthers,
            },
          ),
        ),
      );
    } catch (_) {
      // Bỏ qua nếu nền tảng không hỗ trợ tùy chỉnh global AudioContext
    }
  }

  /// Cấu hình từng AudioPlayer dùng MediaPlayer (buffer lớn, ổn định hơn lowLatency).
  static Future<void> configurePlayer(AudioPlayer player) async {
    await ensureGlobalAudioContext();
    if (_configured[player] == true) return;
    _configured[player] = true;
    try {
      await player.setPlayerMode(PlayerMode.mediaPlayer);
      await player.setReleaseMode(ReleaseMode.stop);
    } catch (_) {}
  }

  /// Tạo khóa tệp ổn định (FNV-1a 64-bit đơn giản, không cần thư viện crypto).
  static String _hashUrl(String url) {
    int h1 = 0x811c9dc5;
    int h2 = 0x01000193;
    for (int i = 0; i < url.length; i++) {
      final c = url.codeUnitAt(i);
      h1 = ((h1 ^ c) * 0x01000193) & 0x7fffffff;
      h2 = ((h2 ^ (c + i)) * 0x01000193) & 0x7fffffff;
    }
    return '${h1.toRadixString(16)}_${h2.toRadixString(16)}';
  }

  static String _guessExt(String url) {
    final clean = url.split('?').first.toLowerCase();
    for (final ext in const ['.mp3', '.m4a', '.aac', '.wav', '.ogg', '.webm']) {
      if (clean.endsWith(ext)) return ext;
    }
    return '.mp3';
  }

  /// Tải sẵn file audio trong nền (gọi trong initState để bấm phát là chạy ngay).
  static void prefetch(String? url) {
    final trimmed = url?.trim() ?? '';
    if (trimmed.isEmpty || !trimmed.startsWith('http')) return;
    resolveSource(trimmed).ignore();
  }

  /// Chuyển URL từ xa thành `DeviceFileSource` cục bộ đã lưu cache đĩa.
  static Future<Source> resolveSource(String rawUrl) async {
    final url = rawUrl.trim();
    if (!url.startsWith('http')) {
      return AssetSource(url.replaceFirst('assets/', ''));
    }

    if (kIsWeb) {
      return UrlSource(url);
    }

    // 1. Kiểm tra cache trong bộ nhớ + tồn tại trên đĩa
    final cachedPath = _localPathCache[url];
    if (cachedPath != null) {
      final f = File(cachedPath);
      if (await f.exists() && await f.length() > 0) {
        return DeviceFileSource(cachedPath);
      }
      _localPathCache.remove(url);
    }

    // 2. Chống tải trùng nếu nhiều widget gọi cùng lúc
    final existing = _inFlight[url];
    if (existing != null) return existing;

    final future = _downloadToTemp(url);
    _inFlight[url] = future;
    try {
      return await future;
    } finally {
      _inFlight.remove(url);
    }
  }

  static Future<Source> _downloadToTemp(String url) async {
    try {
      final cacheDir = Directory('${Directory.systemTemp.path}/archy_audio_cache');
      if (!await cacheDir.exists()) {
        await cacheDir.create(recursive: true);
      }
      final filePath = '${cacheDir.path}/${_hashUrl(url)}${_guessExt(url)}';
      final targetFile = File(filePath);

      if (await targetFile.exists() && await targetFile.length() > 1024) {
        _localPathCache[url] = filePath;
        return DeviceFileSource(filePath);
      }

      final resp = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode >= 200 && resp.statusCode < 300 && resp.bodyBytes.isNotEmpty) {
        final tmpFile = File('$filePath.tmp');
        await tmpFile.writeAsBytes(resp.bodyBytes, flush: true);
        if (await targetFile.exists()) {
          await targetFile.delete();
        }
        await tmpFile.rename(filePath);
        _localPathCache[url] = filePath;
        return DeviceFileSource(filePath);
      }
    } catch (_) {
      // Fallback sang phát trực tiếp từ URL nếu không lưu được cache
    }
    return UrlSource(url);
  }

  /// Phát mượt từ một vị trí `position` và tốc độ `rate` mà không reset MediaPlayer
  /// nếu cùng file audio đã được nạp sẵn.
  static Future<void> playFrom(
    AudioPlayer player,
    String rawUrl, {
    Duration position = Duration.zero,
    double rate = 1.0,
  }) async {
    final url = rawUrl.trim();
    if (url.isEmpty) return;

    await configurePlayer(player);
    final source = await resolveSource(url);
    final alreadyLoaded = _loadedKey[player] == url &&
        (player.state == PlayerState.playing ||
            player.state == PlayerState.paused ||
            player.state == PlayerState.completed);

    if (alreadyLoaded) {
      // Giữ nguyên MediaPlayer cục bộ: chỉ seek + chỉnh tốc độ nếu khác + resume
      if (player.state == PlayerState.playing) {
        await player.pause();
      }
      await player.seek(position);
      await setRate(player, rate);
      await player.resume();
      return;
    }

    // Lần đầu nạp source mới: nạp trước -> chỉnh tốc độ (nếu != 1.0) -> seek -> resume
    await player.stop();
    await player.setSource(source);
    _loadedKey[player] = url;
    _currentRate[player] = 1.0;

    if ((rate - 1.0).abs() > 0.01) {
      await setRate(player, rate);
    }
    if (position > Duration.zero) {
      await player.seek(position);
    }
    await player.resume();
  }

  /// Chỉ đổi tốc độ khi giá trị thực sự thay đổi (tránh kích hoạt DSP gây rè).
  static Future<void> setRate(AudioPlayer player, double rate) async {
    final prev = _currentRate[player] ?? 1.0;
    if ((rate - prev).abs() < 0.01) return;
    _currentRate[player] = rate;
    try {
      await player.setPlaybackRate(rate);
    } catch (_) {}
  }

  /// Đặt lại trạng thái theo dõi khi đổi bài hoặc dừng hẳn.
  static void clearLoaded(AudioPlayer player) {
    _loadedKey[player] = null;
    _currentRate[player] = null;
  }
}
