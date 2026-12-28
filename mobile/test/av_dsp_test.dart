import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:fahmtools/utils/audio_gif_dsp.dart';

void main() {
  test('WavData encode/parse round-trip, trim+fade, normalise, and VAD', () {
    final demo = WavData.generateDemoTone(seconds: 2.0, sampleRate: 8000);
    final bytes = demo.encodeWav();
    final parsed = WavData.parseWav(bytes);
    expect(parsed.sampleRate, 8000);
    expect(parsed.channels, 1);
    expect(parsed.frameCount, demo.frameCount);

    final stats = parsed.analyze();
    expect(stats.peakDbfs, lessThan(0));
    expect(stats.peakDbfs, greaterThan(-20));

    final trimmed = parsed.trimAndFade(startMs: 250, endMs: 1250, fadeInMs: 100, fadeOutMs: 100, fadeCurve: 'cosine');
    expect(trimmed.durationMs, inInclusiveRange(990, 1010));

    final norm = parsed.normalise(mode: 'peak', targetDbfs: -1.0, softLimit: true);
    expect(norm.analyze().peakDbfs, closeTo(-1.0, 0.8));

    final segs = parsed.detectSpeechSegments(thresholdDb: -30, minSegmentMs: 200);
    expect(segs, isNotEmpty);
  });

  test('GifEncoder produces valid GIF89a header and trailer', () {
    final frame1 = Uint8List(4 * 4 * 4);
    final frame2 = Uint8List(4 * 4 * 4);
    for (var i = 0; i < frame1.length; i += 4) {
      frame1[i] = 223;
      frame1[i + 1] = 90;
      frame1[i + 2] = 43;
      frame1[i + 3] = 255;
      frame2[i] = 27;
      frame2[i + 1] = 82;
      frame2[i + 2] = 136;
      frame2[i + 3] = 255;
    }
    final gif = GifEncoder.encode(width: 4, height: 4, rgbaFrames: [frame1, frame2], delayMs: 100);
    expect(String.fromCharCodes(gif.sublist(0, 6)), 'GIF89a');
    expect(gif.last, 0x3B);
  });

  test('Subtitle parser converts SRT to VTT cleanly', () {
    const srt = '1\n00:00:01,000 --> 00:00:03,500\nHello fahmtools\n';
    final cues = parseSubtitles(srt);
    expect(cues.length, 1);
    expect(cues.first.startMs, 1000);
    expect(cues.first.endMs, 3500);
    final vtt = formatVtt(cues);
    expect(vtt, contains('WEBVTT'));
    expect(vtt, contains('00:00:01.000 --> 00:00:03.500'));
  });
}
