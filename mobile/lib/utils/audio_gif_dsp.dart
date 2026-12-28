import 'dart:math' as math;
import 'dart:typed_data';

class AudioStats {
  const AudioStats({
    required this.peakLinear,
    required this.peakDbfs,
    required this.rmsDbfs,
    required this.crestDb,
    required this.dcOffset,
    required this.silenceRatio,
    required this.approxLufs,
  });

  final double peakLinear;
  final double peakDbfs;
  final double rmsDbfs;
  final double crestDb;
  final double dcOffset;
  final double silenceRatio;
  final double approxLufs;
}

class WavData {
  const WavData({
    required this.sampleRate,
    required this.channels,
    required this.samples,
  });

  final int sampleRate;
  final int channels;

  /// Interleaved normalized samples in [-1.0, 1.0].
  final Float32List samples;

  int get frameCount => channels > 0 ? samples.length ~/ channels : 0;
  double get durationSec => sampleRate > 0 ? frameCount / sampleRate : 0.0;
  int get durationMs => (durationSec * 1000).round();

  static WavData parseWav(Uint8List bytes) {
    if (bytes.length < 44) {
      throw const FormatException('WAV file too small');
    }
    final bd = ByteData.sublistView(bytes);
    final riff = String.fromCharCodes(bytes.sublist(0, 4));
    final wave = String.fromCharCodes(bytes.sublist(8, 12));
    if (riff != 'RIFF' || wave != 'WAVE') {
      throw const FormatException('Not a RIFF/WAVE file');
    }

    int offset = 12;
    int audioFormat = 1;
    int channels = 1;
    int sampleRate = 44100;
    int bitsPerSample = 16;
    int dataOffset = -1;
    int dataSize = 0;

    while (offset + 8 <= bytes.length) {
      final chunkId = String.fromCharCodes(bytes.sublist(offset, offset + 4));
      final chunkSize = bd.getUint32(offset + 4, Endian.little);
      final body = offset + 8;
      if (chunkId == 'fmt ' && body + 16 <= bytes.length) {
        audioFormat = bd.getUint16(body, Endian.little);
        channels = bd.getUint16(body + 2, Endian.little);
        sampleRate = bd.getUint32(body + 4, Endian.little);
        bitsPerSample = bd.getUint16(body + 14, Endian.little);
      } else if (chunkId == 'data') {
        dataOffset = body;
        dataSize = math.min(chunkSize, bytes.length - body);
        break;
      }
      offset = body + chunkSize + (chunkSize.isOdd ? 1 : 0);
    }

    if (dataOffset < 0 || channels <= 0 || sampleRate <= 0) {
      throw const FormatException('Missing PCM data chunk');
    }

    if (audioFormat == 1 && bitsPerSample == 16) {
      final count = dataSize ~/ 2;
      final out = Float32List(count);
      for (var i = 0; i < count; i++) {
        out[i] = bd.getInt16(dataOffset + i * 2, Endian.little) / 32768.0;
      }
      return WavData(sampleRate: sampleRate, channels: channels, samples: out);
    }
    if (audioFormat == 3 && bitsPerSample == 32) {
      final count = dataSize ~/ 4;
      final out = Float32List(count);
      for (var i = 0; i < count; i++) {
        out[i] = bd.getFloat32(dataOffset + i * 4, Endian.little).clamp(-1.0, 1.0);
      }
      return WavData(sampleRate: sampleRate, channels: channels, samples: out);
    }
    if (audioFormat == 1 && bitsPerSample == 8) {
      final out = Float32List(dataSize);
      for (var i = 0; i < dataSize; i++) {
        out[i] = (bytes[dataOffset + i] - 128) / 128.0;
      }
      return WavData(sampleRate: sampleRate, channels: channels, samples: out);
    }
    throw FormatException('Unsupported WAV format ($audioFormat / $bitsPerSample-bit)');
  }

  /// Generates a clean sample tone (for previewing DSP/waveform tools without picking a file).
  static WavData generateDemoTone({double seconds = 4.0, int sampleRate = 22050}) {
    final frames = (seconds * sampleRate).round();
    final out = Float32List(frames);
    for (var i = 0; i < frames; i++) {
      final t = i / sampleRate;
      final env = (0.35 + 0.65 * (math.sin(t * 2.2).abs())) *
          (t < 0.15 ? t / 0.15 : (t > seconds - 0.25 ? (seconds - t) / 0.25 : 1.0));
      final burst = (t > 1.5 && t < 1.85) ? 0.04 : 1.0;
      final s = 0.55 * math.sin(2 * math.pi * 220 * t) +
          0.25 * math.sin(2 * math.pi * 440 * t) +
          0.12 * math.sin(2 * math.pi * 660 * t);
      out[i] = (s * env * burst * 0.72).clamp(-1.0, 1.0);
    }
    return WavData(sampleRate: sampleRate, channels: 1, samples: out);
  }

  AudioStats analyze() {
    if (samples.isEmpty) {
      return const AudioStats(
        peakLinear: 0,
        peakDbfs: -96,
        rmsDbfs: -96,
        crestDb: 0,
        dcOffset: 0,
        silenceRatio: 1,
        approxLufs: -70,
      );
    }
    double peak = 0;
    double sumSq = 0;
    double sum = 0;
    int silent = 0;
    const silenceThresh = 0.005; // ~ -46 dBFS

    for (var i = 0; i < samples.length; i++) {
      final s = samples[i];
      final a = s.abs();
      if (a > peak) peak = a;
      sumSq += s * s;
      sum += s;
      if (a < silenceThresh) silent++;
    }
    final rms = math.sqrt(sumSq / samples.length);
    double toDb(double v) => v <= 1e-5 ? -96.0 : 20.0 * (math.log(v) / math.ln10);
    final peakDb = toDb(peak);
    final rmsDb = toDb(rms);
    return AudioStats(
      peakLinear: peak,
      peakDbfs: peakDb,
      rmsDbfs: rmsDb,
      crestDb: (peakDb - rmsDb).clamp(0.0, 96.0),
      dcOffset: sum / samples.length,
      silenceRatio: silent / samples.length,
      approxLufs: (rmsDb - 0.691).clamp(-70.0, 0.0),
    );
  }

  List<double> peakBuckets(int count) {
    if (count <= 0 || samples.isEmpty) return List.filled(math.max(1, count), 0.0);
    final out = List<double>.filled(count, 0.0);
    final step = samples.length / count;
    for (var i = 0; i < count; i++) {
      final start = (i * step).floor();
      final end = math.min(samples.length, ((i + 1) * step).ceil());
      double maxAbs = 0;
      final stride = math.max(1, (end - start) ~/ 512);
      for (var j = start; j < end; j += stride) {
        final a = samples[j].abs();
        if (a > maxAbs) maxAbs = a;
      }
      out[i] = maxAbs.clamp(0.0, 1.0);
    }
    return out;
  }

  WavData trimAndFade({
    required int startMs,
    required int endMs,
    int fadeInMs = 0,
    int fadeOutMs = 0,
    String fadeCurve = 'linear',
  }) {
    final sFrame = ((startMs / 1000.0) * sampleRate).round().clamp(0, frameCount);
    final eFrame = ((endMs / 1000.0) * sampleRate).round().clamp(sFrame, frameCount);
    final outFrames = eFrame - sFrame;
    final out = Float32List(outFrames * channels);
    final fadeInFrames = ((fadeInMs / 1000.0) * sampleRate).round().clamp(0, outFrames);
    final fadeOutFrames = ((fadeOutMs / 1000.0) * sampleRate).round().clamp(0, outFrames);

    double shape(double x) {
      x = x.clamp(0.0, 1.0);
      return switch (fadeCurve) {
        'cosine' => 0.5 - 0.5 * math.cos(math.pi * x),
        'exp' => x * x,
        _ => x,
      };
    }

    for (var f = 0; f < outFrames; f++) {
      double g = 1.0;
      if (fadeInFrames > 0 && f < fadeInFrames) {
        g *= shape(f / fadeInFrames);
      }
      if (fadeOutFrames > 0 && f >= outFrames - fadeOutFrames) {
        g *= shape((outFrames - f) / fadeOutFrames);
      }
      final srcBase = (sFrame + f) * channels;
      final dstBase = f * channels;
      for (var c = 0; c < channels; c++) {
        out[dstBase + c] = (samples[srcBase + c] * g).clamp(-1.0, 1.0);
      }
    }
    return WavData(sampleRate: sampleRate, channels: channels, samples: out);
  }

  WavData normalise({
    required String mode, // 'peak' | 'rms'
    required double targetDbfs,
    bool softLimit = true,
  }) {
    final st = analyze();
    final currentDb = mode == 'rms' ? st.rmsDbfs : st.peakDbfs;
    if (currentDb <= -90) return this;
    final gainDb = targetDbfs - currentDb;
    final gain = math.pow(10.0, gainDb / 20.0).toDouble();
    final out = Float32List(samples.length);
    for (var i = 0; i < samples.length; i++) {
      var v = samples[i] * gain;
      if (softLimit && v.abs() > 0.85) {
        final sign = v < 0 ? -1.0 : 1.0;
        v = sign * (0.85 + 0.15 * _tanh((v.abs() - 0.85) / 0.15));
      }
      out[i] = v.clamp(-1.0, 1.0);
    }
    return WavData(sampleRate: sampleRate, channels: channels, samples: out);
  }

  /// Detects speech/active audio segments using RMS energy thresholding.
  List<(int, int)> detectSpeechSegments({
    double thresholdDb = -36.0,
    int minSegmentMs = 400,
    int mergeGapMs = 350,
  }) {
    final winMs = 50;
    final winFrames = math.max(1, (sampleRate * winMs) ~/ 1000);
    final totalWins = frameCount ~/ winFrames;
    final threshLin = math.pow(10.0, thresholdDb / 20.0).toDouble();
    final active = List<bool>.filled(totalWins, false);

    for (var w = 0; w < totalWins; w++) {
      double sq = 0;
      final base = w * winFrames * channels;
      final count = winFrames * channels;
      for (var i = 0; i < count; i++) {
        final s = samples[base + i];
        sq += s * s;
      }
      final rms = math.sqrt(sq / count);
      active[w] = rms >= threshLin;
    }

    final segs = <(int, int)>[];
    int? start;
    for (var w = 0; w < totalWins; w++) {
      if (active[w] && start == null) {
        start = w * winMs;
      } else if (!active[w] && start != null) {
        segs.add((start, w * winMs));
        start = null;
      }
    }
    if (start != null) segs.add((start, totalWins * winMs));

    // Merge close gaps
    final merged = <(int, int)>[];
    for (final s in segs) {
      if (merged.isNotEmpty && s.$1 - merged.last.$2 <= mergeGapMs) {
        merged[merged.length - 1] = (merged.last.$1, s.$2);
      } else {
        merged.add(s);
      }
    }
    return merged.where((s) => s.$2 - s.$1 >= minSegmentMs).toList();
  }

  Uint8List encodeWav() {
    final dataBytes = samples.length * 2;
    final out = Uint8List(44 + dataBytes);
    final bd = ByteData.sublistView(out);
    out.setRange(0, 4, 'RIFF'.codeUnits);
    bd.setUint32(4, 36 + dataBytes, Endian.little);
    out.setRange(8, 12, 'WAVE'.codeUnits);
    out.setRange(12, 16, 'fmt '.codeUnits);
    bd.setUint32(16, 16, Endian.little);
    bd.setUint16(20, 1, Endian.little); // PCM
    bd.setUint16(22, channels, Endian.little);
    bd.setUint32(24, sampleRate, Endian.little);
    bd.setUint32(28, sampleRate * channels * 2, Endian.little);
    bd.setUint16(32, channels * 2, Endian.little);
    bd.setUint16(34, 16, Endian.little);
    out.setRange(36, 40, 'data'.codeUnits);
    bd.setUint32(40, dataBytes, Endian.little);
    for (var i = 0; i < samples.length; i++) {
      final v = (samples[i].clamp(-1.0, 1.0) * 32767.0).round();
      bd.setInt16(44 + i * 2, v, Endian.little);
    }
    return out;
  }
}

double _tanh(double x) {
  final e2x = math.exp(2 * x.clamp(-10.0, 10.0));
  return (e2x - 1) / (e2x + 1);
}

class SubtitleCue {
  const SubtitleCue({
    required this.startMs,
    required this.endMs,
    required this.text,
  });

  final int startMs;
  final int endMs;
  final String text;

  Map<String, dynamic> toMap() => {
        'startMs': startMs,
        'endMs': endMs,
        'text': text,
      };
}

List<SubtitleCue> parseSubtitles(String raw) {
  final norm = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final blocks = norm.split(RegExp(r'\n\s*\n'));
  final re = RegExp(
    r'(\d{1,2}):(\d{2}):(\d{2})[,.](\d{3})\s*-->\s*(\d{1,2}):(\d{2}):(\d{2})[,.](\d{3})',
  );
  final out = <SubtitleCue>[];
  for (final block in blocks) {
    final lines = block.trim().split('\n');
    final idx = lines.indexWhere((l) => re.hasMatch(l));
    if (idx < 0) continue;
    final m = re.firstMatch(lines[idx])!;
    int ms(int o) =>
        int.parse(m.group(o)!) * 3600000 +
        int.parse(m.group(o + 1)!) * 60000 +
        int.parse(m.group(o + 2)!) * 1000 +
        int.parse(m.group(o + 3)!);
    final text = lines.sublist(idx + 1).join('\n').trim();
    if (text.isNotEmpty) {
      out.add(SubtitleCue(startMs: ms(1), endMs: ms(5), text: text));
    }
  }
  return out;
}

String _fmtSubTs(int ms, {bool vtt = false}) {
  ms = math.max(0, ms);
  final h = ms ~/ 3600000;
  final m = (ms % 3600000) ~/ 60000;
  final s = (ms % 60000) ~/ 1000;
  final r = ms % 1000;
  final sep = vtt ? '.' : ',';
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}$sep${r.toString().padLeft(3, '0')}';
}

String formatSrt(List<SubtitleCue> cues) {
  final sb = StringBuffer();
  for (var i = 0; i < cues.length; i++) {
    final c = cues[i];
    sb.writeln('${i + 1}');
    sb.writeln('${_fmtSubTs(c.startMs)} --> ${_fmtSubTs(c.endMs)}');
    sb.writeln(c.text);
    sb.writeln();
  }
  return sb.toString().trimRight();
}

String formatVtt(List<SubtitleCue> cues) {
  final sb = StringBuffer('WEBVTT\n\n');
  for (final c in cues) {
    sb.writeln('${_fmtSubTs(c.startMs, vtt: true)} --> ${_fmtSubTs(c.endMs, vtt: true)}');
    sb.writeln(c.text);
    sb.writeln();
  }
  return sb.toString().trimRight();
}

/// Pure-Dart animated GIF89a encoder with 256-color palette (6×6×6 cube + 40 grays)
/// and optional 4×4 Bayer ordered dithering + variable-width LZW compression.
class GifEncoder {
  static const _bayer4 = [
    0, 8, 2, 10,
    12, 4, 14, 6,
    3, 11, 1, 9,
    15, 7, 13, 5,
  ];

  static Uint8List buildPalette() {
    final pal = Uint8List(256 * 3);
    int idx = 0;
    // 6x6x6 RGB cube = 216 colors
    for (var r = 0; r < 6; r++) {
      for (var g = 0; g < 6; g++) {
        for (var b = 0; b < 6; b++) {
          pal[idx++] = r * 51;
          pal[idx++] = g * 51;
          pal[idx++] = b * 51;
        }
      }
    }
    // 40 grayscale ramp entries
    for (var i = 0; i < 40; i++) {
      final v = (i * 255 / 39).round().clamp(0, 255);
      pal[idx++] = v;
      pal[idx++] = v;
      pal[idx++] = v;
    }
    return pal;
  }

  static Uint8List encode({
    required int width,
    required int height,
    required List<Uint8List> rgbaFrames,
    required int delayMs,
    bool dither = true,
    bool loopForever = true,
  }) {
    final out = BytesBuilder();
    final palette = buildPalette();

    // Header
    out.add('GIF89a'.codeUnits);

    // Logical Screen Descriptor
    out.add(_u16(width));
    out.add(_u16(height));
    out.addByte(0xF7); // Global Color Table flag=1, color res=7, size=7 (256 colors)
    out.addByte(0); // bg color index
    out.addByte(0); // pixel aspect ratio

    // Global Color Table
    out.add(palette);

    // NETSCAPE2.0 looping block
    if (loopForever) {
      out.add([0x21, 0xFF, 0x0B]);
      out.add('NETSCAPE2.0'.codeUnits);
      out.add([0x03, 0x01, 0x00, 0x00, 0x00]);
    }

    final delayCs = (delayMs / 10).round().clamp(2, 65535);
    final indices = Uint8List(width * height);

    for (final rgba in rgbaFrames) {
      // Graphics Control Extension
      out.add([0x21, 0xF9, 0x04, 0x00]);
      out.add(_u16(delayCs));
      out.add([0x00, 0x00]);

      // Quantize RGBA -> 6x6x6 palette index
      for (var y = 0; y < height; y++) {
        final rowBase = y * width;
        for (var x = 0; x < width; x++) {
          final p = (rowBase + x) * 4;
          var r = rgba[p];
          var g = rgba[p + 1];
          var b = rgba[p + 2];
          if (dither) {
            final d = ((_bayer4[(y & 3) * 4 + (x & 3)] / 16.0) - 0.5) * 34.0;
            r = (r + d).round().clamp(0, 255);
            g = (g + d).round().clamp(0, 255);
            b = (b + d).round().clamp(0, 255);
          }
          final rq = (r * 5 / 255).round().clamp(0, 5);
          final gq = (g * 5 / 255).round().clamp(0, 5);
          final bq = (b * 5 / 255).round().clamp(0, 5);
          indices[rowBase + x] = rq * 36 + gq * 6 + bq;
        }
      }

      // Image Descriptor
      out.addByte(0x2C);
      out.add(_u16(0));
      out.add(_u16(0));
      out.add(_u16(width));
      out.add(_u16(height));
      out.addByte(0x00);

      // LZW Image Data (minCodeSize = 8)
      out.addByte(8);
      final compressed = _lzwCompress(indices, 8);
      var off = 0;
      while (off < compressed.length) {
        final len = math.min(255, compressed.length - off);
        out.addByte(len);
        out.add(compressed.sublist(off, off + len));
        off += len;
      }
      out.addByte(0x00); // block terminator
    }

    // GIF Trailer
    out.addByte(0x3B);
    return out.toBytes();
  }

  static List<int> _u16(int v) => [v & 0xFF, (v >> 8) & 0xFF];

  /// Clean LZW encoder using hash table map (prefix<<8 | byte -> code).
  static Uint8List _lzwCompress(Uint8List data, int minCodeSize) {
    final clearCode = 1 << minCodeSize;
    final eoiCode = clearCode + 1;
    int codeSize = minCodeSize + 1;
    int nextCode = eoiCode + 1;
    const maxCode = 4096;

    final bytes = BytesBuilder();
    int bitBuf = 0;
    int bitCount = 0;

    void writeCode(int code) {
      bitBuf |= (code << bitCount);
      bitCount += codeSize;
      while (bitCount >= 8) {
        bytes.addByte(bitBuf & 0xFF);
        bitBuf >>= 8;
        bitCount -= 8;
      }
    }

    final table = <int, int>{};
    writeCode(clearCode);
    if (data.isEmpty) {
      writeCode(eoiCode);
      if (bitCount > 0) bytes.addByte(bitBuf & 0xFF);
      return bytes.toBytes();
    }

    int prefix = data[0];
    for (var i = 1; i < data.length; i++) {
      final k = data[i];
      final key = (prefix << 8) | k;
      final found = table[key];
      if (found != null) {
        prefix = found;
      } else {
        writeCode(prefix);
        if (nextCode < maxCode) {
          table[key] = nextCode++;
          if (nextCode > (1 << codeSize) && codeSize < 12) {
            codeSize++;
          }
        } else {
          writeCode(clearCode);
          table.clear();
          codeSize = minCodeSize + 1;
          nextCode = eoiCode + 1;
        }
        prefix = k;
      }
    }
    writeCode(prefix);
    writeCode(eoiCode);
    if (bitCount > 0) bytes.addByte(bitBuf & 0xFF);
    return bytes.toBytes();
  }
}
