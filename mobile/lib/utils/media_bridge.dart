import 'package:flutter/services.dart';

class PickedMediaFile {
  const PickedMediaFile({
    required this.path,
    required this.name,
    required this.size,
    required this.mime,
  });

  final String path;
  final String name;
  final int size;
  final String mime;
}

class MediaBridge {
  static const MethodChannel _ch = MethodChannel('com.fahmcodes.fahmtools/media');

  static void setEventHandler(Future<dynamic> Function(MethodCall call)? handler) {
    _ch.setMethodCallHandler(handler);
  }

  static Future<PickedMediaFile?> pickFile({String mime = '*/*'}) async {
    final res = await _ch.invokeMapMethod<String, dynamic>('pickFile', {'mime': mime});
    if (res == null) return null;
    return PickedMediaFile(
      path: (res['path'] ?? '') as String,
      name: (res['name'] ?? 'file') as String,
      size: ((res['size'] ?? 0) as num).toInt(),
      mime: (res['mime'] ?? 'application/octet-stream') as String,
    );
  }

  static Future<bool> saveFile({
    required String sourcePath,
    required String suggestedName,
    String mime = '*/*',
  }) async {
    final ok = await _ch.invokeMethod<bool>('saveFile', {
      'sourcePath': sourcePath,
      'suggestedName': suggestedName,
      'mime': mime,
    });
    return ok ?? false;
  }

  static Future<bool> saveBytes({
    required Uint8List bytes,
    required String suggestedName,
    String mime = '*/*',
  }) async {
    final ok = await _ch.invokeMethod<bool>('saveBytes', {
      'bytes': bytes,
      'suggestedName': suggestedName,
      'mime': mime,
    });
    return ok ?? false;
  }

  static Future<Map<String, dynamic>> inspectMedia(String path) async {
    final res = await _ch.invokeMapMethod<String, dynamic>('inspectMedia', {'path': path});
    return res ?? {};
  }

  static Future<Uint8List?> extractFrame(String path, int timeMs, {int maxWidth = 720}) async {
    return _ch.invokeMethod<Uint8List>('extractFrame', {
      'path': path,
      'timeMs': timeMs,
      'maxWidth': maxWidth,
    });
  }

  static Future<Map<String, dynamic>> buildContactSheet({
    required String path,
    required int cols,
    required int rows,
    int tileWidth = 320,
    bool showTimestamps = true,
  }) async {
    final res = await _ch.invokeMapMethod<String, dynamic>('buildContactSheet', {
      'path': path,
      'cols': cols,
      'rows': rows,
      'tileWidth': tileWidth,
      'showTimestamps': showTimestamps,
    });
    return res ?? {};
  }

  static Future<Map<String, dynamic>> extractFramesForGif({
    required String path,
    required int startMs,
    required int endMs,
    required int fps,
    required int maxWidth,
  }) async {
    final res = await _ch.invokeMapMethod<String, dynamic>('extractFramesForGif', {
      'path': path,
      'startMs': startMs,
      'endMs': endMs,
      'fps': fps,
      'maxWidth': maxWidth,
    });
    return res ?? {};
  }

  static Future<Map<String, dynamic>> extractAudio(String videoPath) async {
    final res = await _ch.invokeMapMethod<String, dynamic>('extractAudio', {'videoPath': videoPath});
    return res ?? {};
  }

  static Future<Map<String, dynamic>> muteVideo(String videoPath) async {
    final res = await _ch.invokeMapMethod<String, dynamic>('muteVideo', {'videoPath': videoPath});
    return res ?? {};
  }

  static Future<Map<String, dynamic>> trimVideo(String videoPath, int startMs, int endMs) async {
    final res = await _ch.invokeMapMethod<String, dynamic>('trimVideo', {
      'videoPath': videoPath,
      'startMs': startMs,
      'endMs': endMs,
    });
    return res ?? {};
  }

  static Future<Map<String, dynamic>> compressVideo({
    required String videoPath,
    required int maxHeight,
    required int bitrateBps,
  }) async {
    final res = await _ch.invokeMapMethod<String, dynamic>('compressVideo', {
      'videoPath': videoPath,
      'maxHeight': maxHeight,
      'bitrateBps': bitrateBps,
    });
    return res ?? {};
  }

  static Future<Map<String, dynamic>> burnSubtitles({
    required String videoPath,
    required List<Map<String, dynamic>> cues,
    required double fontSize,
    required int textColor,
    required int bgColor,
    required double bottomMargin,
  }) async {
    final res = await _ch.invokeMapMethod<String, dynamic>('burnSubtitles', {
      'videoPath': videoPath,
      'cues': cues,
      'fontSize': fontSize,
      'textColor': textColor,
      'bgColor': bgColor,
      'bottomMargin': bottomMargin,
    });
    return res ?? {};
  }

  static Future<void> cancelTransform() async {
    await _ch.invokeMethod<void>('cancelTransform');
  }

  static Future<Map<String, dynamic>> decodeAudioToWav(String path, {int maxSeconds = 180}) async {
    final res = await _ch.invokeMapMethod<String, dynamic>('decodeAudioToWav', {
      'path': path,
      'maxSeconds': maxSeconds,
    });
    return res ?? {};
  }

  static Future<Uint8List> readFileBytes(String path, {int maxBytes = 24 * 1024 * 1024}) async {
    final bytes = await _ch.invokeMethod<Uint8List>('readFileBytes', {
      'path': path,
      'maxBytes': maxBytes,
    });
    return bytes ?? Uint8List(0);
  }

  static Future<String> writeTempBytes(Uint8List bytes, String ext) async {
    final path = await _ch.invokeMethod<String>('writeTempBytes', {'bytes': bytes, 'ext': ext});
    return path ?? '';
  }

  static Future<bool> requestMicPermission() async {
    return (await _ch.invokeMethod<bool>('requestMicPermission')) ?? false;
  }

  static Future<Map<String, dynamic>> startVoiceRecord() async {
    return (await _ch.invokeMapMethod<String, dynamic>('startVoiceRecord')) ?? {};
  }

  static Future<bool> pauseVoiceRecord() async {
    return (await _ch.invokeMethod<bool>('pauseVoiceRecord')) ?? false;
  }

  static Future<bool> resumeVoiceRecord() async {
    return (await _ch.invokeMethod<bool>('resumeVoiceRecord')) ?? false;
  }

  static Future<Map<String, dynamic>?> stopVoiceRecord() async {
    return _ch.invokeMapMethod<String, dynamic>('stopVoiceRecord');
  }

  static Future<Map<String, dynamic>> getVoiceAmplitude() async {
    return (await _ch.invokeMapMethod<String, dynamic>('getVoiceAmplitude')) ?? {};
  }

  static Future<List<Map<String, dynamic>>> listVoiceMemos() async {
    final list = await _ch.invokeListMethod<Map<dynamic, dynamic>>('listVoiceMemos');
    return (list ?? []).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<List<Map<String, dynamic>>> listScreenRecordings() async {
    final list = await _ch.invokeListMethod<Map<dynamic, dynamic>>('listScreenRecordings');
    return (list ?? []).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<bool> deleteLocalFile(String path) async {
    return (await _ch.invokeMethod<bool>('deleteLocalFile', {'path': path})) ?? false;
  }

  static Future<int> playAudio(String path) async {
    final res = await _ch.invokeMapMethod<String, dynamic>('playAudio', {'path': path});
    return ((res?['durationMs'] ?? 0) as num).toInt();
  }

  static Future<void> pauseAudio() async => _ch.invokeMethod<void>('pauseAudio');
  static Future<void> resumeAudio() async => _ch.invokeMethod<void>('resumeAudio');
  static Future<void> stopAudio() async => _ch.invokeMethod<void>('stopAudio');
  static Future<void> seekAudio(int ms) async => _ch.invokeMethod<void>('seekAudio', {'ms': ms});

  static Future<Map<String, dynamic>> getAudioState() async {
    return (await _ch.invokeMapMethod<String, dynamic>('getAudioState')) ?? {};
  }

  static Future<Map<String, dynamic>> startScreenRecord({
    int width = 720,
    int fps = 30,
    int bitrateMbps = 4,
    bool withMic = false,
  }) async {
    return (await _ch.invokeMapMethod<String, dynamic>('startScreenRecord', {
          'width': width,
          'height': 1280,
          'fps': fps,
          'bitrateMbps': bitrateMbps,
          'withMic': withMic,
        })) ??
        {};
  }

  static Future<Map<String, dynamic>> stopScreenRecord() async {
    return (await _ch.invokeMapMethod<String, dynamic>('stopScreenRecord')) ?? {};
  }

  static Future<Map<String, dynamic>> isScreenRecording() async {
    return (await _ch.invokeMapMethod<String, dynamic>('isScreenRecording')) ?? {};
  }

  static Future<bool> startSpeechDictation({String locale = 'en-US'}) async {
    return (await _ch.invokeMethod<bool>('startSpeechDictation', {'locale': locale})) ?? false;
  }

  static Future<void> stopSpeechDictation() async {
    await _ch.invokeMethod<void>('stopSpeechDictation');
  }
}

String fmtBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
}

String fmtDurationMs(int ms) {
  if (ms < 0) ms = 0;
  final totalSec = ms ~/ 1000;
  final h = totalSec ~/ 3600;
  final m = (totalSec % 3600) ~/ 60;
  final s = totalSec % 60;
  final tenths = (ms % 1000) ~/ 100;
  if (h > 0) {
    return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}.$tenths';
}
