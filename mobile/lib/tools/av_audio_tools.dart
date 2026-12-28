import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import '../theme/canon_theme.dart';
import '../utils/audio_gif_dsp.dart';
import '../utils/media_bridge.dart';
import '../widgets/canon_widgets.dart';

class _WaveformPainter extends CustomPainter {
  const _WaveformPainter({
    required this.peaks,
    required this.color,
    required this.bgColor,
    required this.style,
    this.trimStart = 0,
    this.trimEnd = 1,
  });

  final List<double> peaks;
  final Color color;
  final Color bgColor;
  final String style;
  final double trimStart;
  final double trimEnd;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = bgColor);
    if (peaks.isEmpty) return;

    final n = peaks.length;
    final midY = size.height / 2;
    final slotW = size.width / n;
    final paint = Paint()
      ..color = color
      ..strokeWidth = (slotW * 0.6).clamp(1.2, 8.0)
      ..strokeCap = StrokeCap.square;
    final dimPaint = Paint()
      ..color = color.withValues(alpha: 0.22)
      ..strokeWidth = paint.strokeWidth;

    if (style == 'line') {
      final path = Path();
      for (var i = 0; i < n; i++) {
        final x = (i + 0.5) * slotW;
        final h = (peaks[i] * (size.height * 0.44)).clamp(1.0, midY);
        if (i == 0) {
          path.moveTo(x, midY - h);
        } else {
          path.lineTo(x, midY - h);
        }
      }
      for (var i = n - 1; i >= 0; i--) {
        final x = (i + 0.5) * slotW;
        final h = (peaks[i] * (size.height * 0.44)).clamp(1.0, midY);
        path.lineTo(x, midY + h);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.85));
    } else {
      for (var i = 0; i < n; i++) {
        final frac = i / n;
        final inRange = frac >= trimStart && frac <= trimEnd;
        final p = inRange ? paint : dimPaint;
        final x = (i + 0.5) * slotW;
        final amp = (peaks[i] * size.height * 0.46).clamp(2.0, midY - 2);
        if (style == 'dots') {
          canvas.drawCircle(Offset(x, midY - amp), (slotW * 0.35).clamp(1.5, 4.5), p);
          canvas.drawCircle(Offset(x, midY + amp), (slotW * 0.35).clamp(1.5, 4.5), p);
        } else if (style == 'bars') {
          final bh = (peaks[i] * size.height * 0.88).clamp(3.0, size.height - 6);
          canvas.drawLine(Offset(x, size.height - 3), Offset(x, size.height - 3 - bh), p);
        } else {
          canvas.drawLine(Offset(x, midY - amp), Offset(x, midY + amp), p);
        }
      }
    }

    if (trimStart > 0.001 || trimEnd < 0.999) {
      final lineP = Paint()
        ..color = const Color(0xFFDF5A2B)
        ..strokeWidth = 2;
      canvas.drawLine(Offset(size.width * trimStart, 0), Offset(size.width * trimStart, size.height), lineP);
      canvas.drawLine(Offset(size.width * trimEnd, 0), Offset(size.width * trimEnd, size.height), lineP);
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter old) =>
      old.peaks != peaks ||
      old.color != color ||
      old.bgColor != bgColor ||
      old.style != style ||
      old.trimStart != trimStart ||
      old.trimEnd != trimEnd;
}

Future<WavData> _loadOrDecodeAudio(PickedMediaFile file) async {
  if (file.name.toLowerCase().endsWith('.wav')) {
    final bytes = await MediaBridge.readFileBytes(file.path);
    return WavData.parseWav(bytes);
  }
  final decoded = await MediaBridge.decodeAudioToWav(file.path, maxSeconds: 180);
  final wavPath = (decoded['path'] ?? '') as String;
  final bytes = await MediaBridge.readFileBytes(wavPath, maxBytes: 40 * 1024 * 1024);
  return WavData.parseWav(bytes);
}

// ---------------------------------------------------------------------------
// 1. Audio Atlas
// ---------------------------------------------------------------------------
class AudioAtlasTool extends StatefulWidget {
  const AudioAtlasTool({super.key});
  @override
  State<AudioAtlasTool> createState() => _AudioAtlasToolState();
}

class _AudioAtlasToolState extends State<AudioAtlasTool> {
  PickedMediaFile? _file;
  Map<String, dynamic>? _meta;
  AudioStats? _stats;
  List<double> _peaks = [];
  bool _busy = false;
  String? _err;

  Future<void> _pick() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final f = await MediaBridge.pickFile(mime: 'audio/*');
      if (f == null) {
        setState(() => _busy = false);
        return;
      }
      final meta = await MediaBridge.inspectMedia(f.path);
      AudioStats? st;
      List<double> peaks = [];
      try {
        final wav = await _loadOrDecodeAudio(f);
        st = wav.analyze();
        peaks = wav.peakBuckets(80);
      } catch (_) {}
      setState(() {
        _file = f;
        _meta = meta;
        _stats = st;
        _peaks = peaks;
      });
    } catch (e) {
      setState(() => _err = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _useDemo() {
    final wav = WavData.generateDemoTone();
    setState(() {
      _file = const PickedMediaFile(path: 'demo.wav', name: 'demo_tone.wav', size: 176444, mime: 'audio/wav');
      _meta = {
        'mime': 'audio/wav',
        'durationMs': wav.durationMs,
        'sampleRate': wav.sampleRate,
        'channels': wav.channels,
        'bitrate': wav.sampleRate * wav.channels * 16,
      };
      _stats = wav.analyze();
      _peaks = wav.peakBuckets(80);
      _err = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final report = _meta == null
        ? ''
        : const JsonEncoder.withIndent('  ').convert({
            'file': _file?.name,
            'sizeBytes': _file?.size,
            ..._meta!,
            if (_stats != null)
              'pcmAnalysis': {
                'peakDbfs': double.parse(_stats!.peakDbfs.toStringAsFixed(2)),
                'rmsDbfs': double.parse(_stats!.rmsDbfs.toStringAsFixed(2)),
                'approxLufs': double.parse(_stats!.approxLufs.toStringAsFixed(2)),
                'crestDb': double.parse(_stats!.crestDb.toStringAsFixed(2)),
                'dcOffset': double.parse(_stats!.dcOffset.toStringAsFixed(5)),
                'silencePct': double.parse((_stats!.silenceRatio * 100).toStringAsFixed(1)),
              },
          });

    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Source Audio',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _busy ? null : _pick,
                      icon: const Icon(Icons.audiotrack, size: 18),
                      label: Text(_busy ? 'Inspecting...' : 'Pick Audio File'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: _busy ? null : _useDemo,
                    child: const Text('Demo Tone'),
                  ),
                ],
              ),
              if (_file != null) ...[
                const SizedBox(height: 8),
                Text('${_file!.name} (${fmtBytes(_file!.size)})', style: TextStyle(fontSize: 12, color: p.mutedFg, fontFamily: 'monospace')),
              ],
              if (_err != null) ...[
                const SizedBox(height: 8),
                Text(_err!, style: TextStyle(color: p.destructive, fontSize: 12)),
              ],
            ],
          ),
        ),
        if (_meta != null) ...[
          CanonStatGrid(
            stats: [
              ('Duration', fmtDurationMs(((_meta!['durationMs'] ?? 0) as num).toInt())),
              ('Sample Rate', '${_meta!['sampleRate'] ?? '—'} Hz'),
              ('Channels', '${_meta!['channels'] ?? '—'}'),
              ('Bitrate', '${((((_meta!['bitrate'] ?? 0) as num).toDouble()) / 1000).round()} kbps'),
            ],
          ),
          if (_stats != null)
            CanonStatGrid(
              stats: [
                ('Peak', '${_stats!.peakDbfs.toStringAsFixed(1)} dBFS'),
                ('RMS / ~LUFS', '${_stats!.rmsDbfs.toStringAsFixed(1)} / ${_stats!.approxLufs.toStringAsFixed(1)}'),
                ('Crest Factor', '${_stats!.crestDb.toStringAsFixed(1)} dB'),
                ('Silence', '${(_stats!.silenceRatio * 100).toStringAsFixed(1)}%'),
              ],
            ),
          if (_peaks.isNotEmpty)
            CanonPanel(
              title: 'Waveform Overview',
              child: SizedBox(
                height: 110,
                width: double.infinity,
                child: CustomPaint(
                  painter: _WaveformPainter(
                    peaks: _peaks,
                    color: p.primary,
                    bgColor: p.bg,
                    style: 'mirrored',
                  ),
                ),
              ),
            ),
          CanonPanel(
            title: 'Metadata & Tracks (JSON)',
            child: Column(
              children: [
                CanonCodeBox(text: report, maxHeight: 240),
                const SizedBox(height: 10),
                CanonCopyBar(value: report, label: 'Copy JSON Report'),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 2. Audio Normaliser
// ---------------------------------------------------------------------------
class AudioNormaliserTool extends StatefulWidget {
  const AudioNormaliserTool({super.key});
  @override
  State<AudioNormaliserTool> createState() => _AudioNormaliserToolState();
}

class _AudioNormaliserToolState extends State<AudioNormaliserTool> {
  PickedMediaFile? _file;
  WavData? _src;
  WavData? _out;
  String _mode = 'peak';
  double _targetDb = -1.0;
  bool _softLimit = true;
  bool _busy = false;
  String? _status;
  String? _tempPath;

  Future<void> _pick() async {
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      final f = await MediaBridge.pickFile(mime: 'audio/*');
      if (f == null) {
        setState(() => _busy = false);
        return;
      }
      final wav = await _loadOrDecodeAudio(f);
      setState(() {
        _file = f;
        _src = wav;
        _out = null;
        _tempPath = null;
      });
      _apply();
    } catch (e) {
      setState(() => _status = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _useDemo() {
    final wav = WavData.generateDemoTone();
    // attenuate so normalise visibly boosts it
    final quiet = WavData(
      sampleRate: wav.sampleRate,
      channels: wav.channels,
      samples: Float32List.fromList(wav.samples.map((s) => s * 0.28).toList()),
    );
    setState(() {
      _file = const PickedMediaFile(path: 'demo.wav', name: 'quiet_demo.wav', size: 176444, mime: 'audio/wav');
      _src = quiet;
      _status = null;
    });
    _apply();
  }

  void _apply() {
    if (_src == null) return;
    final res = _src!.normalise(mode: _mode, targetDbfs: _targetDb, softLimit: _softLimit);
    setState(() {
      _out = res;
      _tempPath = null;
    });
  }

  Future<void> _preview(WavData wav) async {
    final bytes = wav.encodeWav();
    final path = await MediaBridge.writeTempBytes(bytes, 'wav');
    await MediaBridge.playAudio(path);
    setState(() => _tempPath = path);
  }

  Future<void> _save() async {
    if (_out == null) return;
    final bytes = _out!.encodeWav();
    final base = (_file?.name ?? 'audio').replaceAll(RegExp(r'\.[^.]+$'), '');
    final ok = await MediaBridge.saveBytes(
      bytes: bytes,
      suggestedName: '${base}_normalised.wav',
      mime: 'audio/wav',
    );
    if (mounted) {
      setState(() => _status = ok ? 'Saved normalised WAV!' : 'Save cancelled');
    }
  }

  @override
  void dispose() {
    MediaBridge.stopAudio();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final before = _src?.analyze();
    final after = _out?.analyze();
    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Source Audio',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _busy ? null : _pick,
                      icon: const Icon(Icons.equalizer, size: 18),
                      label: Text(_busy ? 'Decoding...' : 'Pick Audio File'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(onPressed: _busy ? null : _useDemo, child: const Text('Demo Tone')),
                ],
              ),
              if (_file != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('${_file!.name} (${_src != null ? fmtDurationMs(_src!.durationMs) : ""})', style: TextStyle(fontSize: 12, color: p.mutedFg)),
                ),
            ],
          ),
        ),
        CanonPanel(
          title: 'Normalisation Settings',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CanonSegmented<String>(
                options: const [('peak', 'Peak Target'), ('rms', 'RMS / Loudness')],
                selected: _mode,
                onChanged: (v) {
                  setState(() {
                    _mode = v;
                    _targetDb = v == 'rms' ? -16.0 : -1.0;
                  });
                  _apply();
                },
              ),
              const SizedBox(height: 10),
              Text('Target: ${_targetDb.toStringAsFixed(1)} dBFS', style: const TextStyle(fontWeight: FontWeight.w700, fontFamily: 'monospace')),
              Slider(
                min: _mode == 'rms' ? -28 : -12,
                max: _mode == 'rms' ? -8 : -0.3,
                value: _targetDb.clamp(_mode == 'rms' ? -28 : -12, _mode == 'rms' ? -8 : -0.3),
                onChanged: (v) {
                  setState(() => _targetDb = v);
                  _apply();
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Soft-clip limiter', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: Text('Prevents harsh digital clipping above -1.4 dBFS', style: TextStyle(fontSize: 12, color: p.mutedFg)),
                value: _softLimit,
                onChanged: (v) {
                  setState(() => _softLimit = v);
                  _apply();
                },
              ),
            ],
          ),
        ),
        if (before != null && after != null) ...[
          CanonStatGrid(
            stats: [
              ('Before Peak', '${before.peakDbfs.toStringAsFixed(1)} dBFS'),
              ('After Peak', '${after.peakDbfs.toStringAsFixed(1)} dBFS'),
              ('Before ~LUFS', '${before.approxLufs.toStringAsFixed(1)} LUFS'),
              ('After ~LUFS', '${after.approxLufs.toStringAsFixed(1)} LUFS'),
            ],
          ),
          CanonPanel(
            title: 'Output Waveform',
            child: Column(
              children: [
                SizedBox(
                  height: 92,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _WaveformPainter(
                      peaks: _out!.peakBuckets(72),
                      color: p.primary,
                      bgColor: p.bg,
                      style: 'mirrored',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _preview(_out!),
                        icon: const Icon(Icons.play_arrow, size: 18),
                        label: const Text('Preview'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _save,
                        icon: const Icon(Icons.save_alt, size: 18),
                        label: const Text('Save WAV'),
                      ),
                    ),
                  ],
                ),
                if (_tempPath != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(onPressed: MediaBridge.stopAudio, child: const Text('Stop Preview')),
                  ),
                if (_status != null)
                  Text(_status!, style: TextStyle(fontSize: 12, color: p.primary)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 3. Audio Trimmer
// ---------------------------------------------------------------------------
class AudioTrimmerTool extends StatefulWidget {
  const AudioTrimmerTool({super.key});
  @override
  State<AudioTrimmerTool> createState() => _AudioTrimmerToolState();
}

class _AudioTrimmerToolState extends State<AudioTrimmerTool> {
  PickedMediaFile? _file;
  WavData? _src;
  List<double> _peaks = [];
  double _startFrac = 0.0;
  double _endFrac = 1.0;
  double _fadeInMs = 150;
  double _fadeOutMs = 250;
  String _curve = 'cosine';
  bool _busy = false;
  String? _status;

  Future<void> _pick() async {
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      final f = await MediaBridge.pickFile(mime: 'audio/*');
      if (f == null) {
        setState(() => _busy = false);
        return;
      }
      final wav = await _loadOrDecodeAudio(f);
      setState(() {
        _file = f;
        _src = wav;
        _peaks = wav.peakBuckets(80);
        _startFrac = 0;
        _endFrac = 1;
      });
    } catch (e) {
      setState(() => _status = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _useDemo() {
    final wav = WavData.generateDemoTone(seconds: 6.0);
    setState(() {
      _file = const PickedMediaFile(path: 'demo.wav', name: 'demo_6s.wav', size: 264644, mime: 'audio/wav');
      _src = wav;
      _peaks = wav.peakBuckets(80);
      _startFrac = 0.1;
      _endFrac = 0.85;
      _status = null;
    });
  }

  WavData? _buildTrimmed() {
    if (_src == null) return null;
    final dur = _src!.durationMs;
    return _src!.trimAndFade(
      startMs: (_startFrac * dur).round(),
      endMs: (_endFrac * dur).round(),
      fadeInMs: _fadeInMs.round(),
      fadeOutMs: _fadeOutMs.round(),
      fadeCurve: _curve,
    );
  }

  Future<void> _preview() async {
    final trimmed = _buildTrimmed();
    if (trimmed == null) return;
    final path = await MediaBridge.writeTempBytes(trimmed.encodeWav(), 'wav');
    await MediaBridge.playAudio(path);
    setState(() => _status = 'Playing trimmed preview (${fmtDurationMs(trimmed.durationMs)})');
  }

  Future<void> _save() async {
    final trimmed = _buildTrimmed();
    if (trimmed == null) return;
    final base = (_file?.name ?? 'audio').replaceAll(RegExp(r'\.[^.]+$'), '');
    final ok = await MediaBridge.saveBytes(
      bytes: trimmed.encodeWav(),
      suggestedName: '${base}_trimmed.wav',
      mime: 'audio/wav',
    );
    if (mounted) setState(() => _status = ok ? 'Saved trimmed WAV!' : 'Save cancelled');
  }

  @override
  void dispose() {
    MediaBridge.stopAudio();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final dur = _src?.durationMs ?? 0;
    final startMs = (_startFrac * dur).round();
    final endMs = (_endFrac * dur).round();

    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Source Audio',
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _busy ? null : _pick,
                  icon: const Icon(Icons.graphic_eq, size: 18),
                  label: Text(_busy ? 'Decoding...' : 'Pick Audio File'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(onPressed: _busy ? null : _useDemo, child: const Text('Demo Tone')),
            ],
          ),
        ),
        if (_src != null) ...[
          CanonPanel(
            title: 'Cut Range & Preview',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 108,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _WaveformPainter(
                      peaks: _peaks,
                      color: p.primary,
                      bgColor: p.bg,
                      style: 'mirrored',
                      trimStart: _startFrac,
                      trimEnd: _endFrac,
                    ),
                  ),
                ),
                RangeSlider(
                  values: RangeValues(_startFrac, _endFrac),
                  onChanged: (r) {
                    if (r.end - r.start < 0.02) return;
                    setState(() {
                      _startFrac = r.start;
                      _endFrac = r.end;
                    });
                  },
                ),
                CanonStatGrid(
                  columns: 3,
                  stats: [
                    ('In', fmtDurationMs(startMs)),
                    ('Out', fmtDurationMs(endMs)),
                    ('Length', fmtDurationMs(endMs - startMs)),
                  ],
                ),
              ],
            ),
          ),
          CanonPanel(
            title: 'Fades & Export',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Fade In: ${_fadeInMs.round()} ms', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                Slider(min: 0, max: 3000, value: _fadeInMs, onChanged: (v) => setState(() => _fadeInMs = v)),
                Text('Fade Out: ${_fadeOutMs.round()} ms', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                Slider(min: 0, max: 3000, value: _fadeOutMs, onChanged: (v) => setState(() => _fadeOutMs = v)),
                CanonSegmented<String>(
                  options: const [('linear', 'Linear'), ('cosine', 'Cosine'), ('exp', 'Exp')],
                  selected: _curve,
                  onChanged: (v) => setState(() => _curve = v),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _preview,
                        icon: const Icon(Icons.play_arrow, size: 18),
                        label: const Text('Preview'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _save,
                        icon: const Icon(Icons.save_alt, size: 18),
                        label: const Text('Export WAV'),
                      ),
                    ),
                  ],
                ),
                if (_status != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(_status!, style: TextStyle(fontSize: 12, color: p.primary)),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 4. Waveform Generator
// ---------------------------------------------------------------------------
class WaveformGennyTool extends StatefulWidget {
  const WaveformGennyTool({super.key});
  @override
  State<WaveformGennyTool> createState() => _WaveformGennyToolState();
}

class _WaveformGennyToolState extends State<WaveformGennyTool> {
  WavData? _wav = WavData.generateDemoTone(seconds: 5.0);
  String _name = 'demo_tone.wav';
  String _style = 'mirrored';
  double _barCount = 64;
  Color _waveColor = const Color(0xFFDF5A2B);
  Color _bgColor = const Color(0xFFFAF6F1);
  bool _busy = false;
  String? _status;

  static const _swatches = [
    Color(0xFFDF5A2B),
    Color(0xFF1B5288),
    Color(0xFF1E6626),
    Color(0xFFB02A46),
    Color(0xFF181C22),
    Color(0xFFF48252),
    Color(0xFF72B6EC),
    Color(0xFFFAF6F1),
    Color(0xFF0F141D),
  ];

  Future<void> _pick() async {
    setState(() => _busy = true);
    try {
      final f = await MediaBridge.pickFile(mime: 'audio/*');
      if (f == null) {
        setState(() => _busy = false);
        return;
      }
      final wav = await _loadOrDecodeAudio(f);
      setState(() {
        _wav = wav;
        _name = f.name;
        _status = null;
      });
    } catch (e) {
      setState(() => _status = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _hex(Color c) => '#${c.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

  String _buildSvg(List<double> peaks) {
    const w = 1000;
    const h = 280;
    final n = peaks.length;
    final slot = w / n;
    final bw = math.max(2.0, slot * 0.62);
    final sb = StringBuffer()
      ..writeln('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 $w $h" width="$w" height="$h">')
      ..writeln('<rect width="$w" height="$h" fill="${_hex(_bgColor)}"/>');

    if (_style == 'line') {
      final pts = <String>[];
      for (var i = 0; i < n; i++) {
        final x = ((i + 0.5) * slot).toStringAsFixed(1);
        final y = (h / 2 - peaks[i] * h * 0.44).toStringAsFixed(1);
        pts.add('$x,$y');
      }
      for (var i = n - 1; i >= 0; i--) {
        final x = ((i + 0.5) * slot).toStringAsFixed(1);
        final y = (h / 2 + peaks[i] * h * 0.44).toStringAsFixed(1);
        pts.add('$x,$y');
      }
      sb.writeln('<polygon points="${pts.join(' ')}" fill="${_hex(_waveColor)}"/>');
    } else {
      for (var i = 0; i < n; i++) {
        final x = ((i + 0.5) * slot - bw / 2).toStringAsFixed(1);
        if (_style == 'bars') {
          final bh = (peaks[i] * h * 0.88).clamp(4.0, h - 8.0);
          sb.writeln('<rect x="$x" y="${(h - 4 - bh).toStringAsFixed(1)}" width="${bw.toStringAsFixed(1)}" height="${bh.toStringAsFixed(1)}" fill="${_hex(_waveColor)}"/>');
        } else if (_style == 'dots') {
          final cx = ((i + 0.5) * slot).toStringAsFixed(1);
          final r = (bw / 2).toStringAsFixed(1);
          final amp = peaks[i] * h * 0.44;
          sb.writeln('<circle cx="$cx" cy="${(h / 2 - amp).toStringAsFixed(1)}" r="$r" fill="${_hex(_waveColor)}"/>');
          sb.writeln('<circle cx="$cx" cy="${(h / 2 + amp).toStringAsFixed(1)}" r="$r" fill="${_hex(_waveColor)}"/>');
        } else {
          final bh = (peaks[i] * h * 0.88).clamp(4.0, h - 8.0);
          sb.writeln('<rect x="$x" y="${((h - bh) / 2).toStringAsFixed(1)}" width="${bw.toStringAsFixed(1)}" height="${bh.toStringAsFixed(1)}" fill="${_hex(_waveColor)}"/>');
        }
      }
    }
    sb.writeln('</svg>');
    return sb.toString();
  }

  Future<void> _exportPng(List<double> peaks) async {
    const size = Size(1200, 340);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    _WaveformPainter(peaks: peaks, color: _waveColor, bgColor: _bgColor, style: _style).paint(canvas, size);
    final picture = recorder.endRecording();
    final img = await picture.toImage(size.width.toInt(), size.height.toInt());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    if (data == null) return;
    final ok = await MediaBridge.saveBytes(
      bytes: data.buffer.asUint8List(),
      suggestedName: '${_name.replaceAll(RegExp(r'\.[^.]+$'), '')}_waveform.png',
      mime: 'image/png',
    );
    if (mounted) setState(() => _status = ok ? 'Saved PNG waveform!' : 'Save cancelled');
  }

  Future<void> _exportSvg(List<double> peaks) async {
    final svg = _buildSvg(peaks);
    final ok = await MediaBridge.saveBytes(
      bytes: Uint8List.fromList(utf8.encode(svg)),
      suggestedName: '${_name.replaceAll(RegExp(r'\.[^.]+$'), '')}_waveform.svg',
      mime: 'image/svg+xml',
    );
    if (mounted) setState(() => _status = ok ? 'Saved SVG waveform!' : 'Save cancelled');
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final peaks = _wav?.peakBuckets(_barCount.round()) ?? [];

    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Audio Source',
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _busy ? null : _pick,
                  icon: const Icon(Icons.waves, size: 18),
                  label: Text(_busy ? 'Decoding...' : 'Pick Audio File'),
                ),
              ),
              const SizedBox(width: 10),
              Text(_name, style: TextStyle(fontSize: 12, color: p.mutedFg)),
            ],
          ),
        ),
        CanonPanel(
          title: 'Preview',
          child: Container(
            height: 150,
            decoration: BoxDecoration(border: Border.all(color: p.borderStrong)),
            child: CustomPaint(
              size: const Size(double.infinity, 150),
              painter: _WaveformPainter(
                peaks: peaks,
                color: _waveColor,
                bgColor: _bgColor,
                style: _style,
              ),
            ),
          ),
        ),
        CanonPanel(
          title: 'Style & Resolution',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CanonSegmented<String>(
                options: const [('mirrored', 'Mirror'), ('bars', 'Bars'), ('line', 'Line'), ('dots', 'Dots')],
                selected: _style,
                onChanged: (v) => setState(() => _style = v),
              ),
              const SizedBox(height: 10),
              Text('Bars / Samples: ${_barCount.round()}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
              Slider(min: 20, max: 140, value: _barCount, onChanged: (v) => setState(() => _barCount = v)),
              Text('WAVE COLOUR', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.mutedFg)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in _swatches)
                    GestureDetector(
                      onTap: () => setState(() => _waveColor = c),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: c,
                          border: Border.all(color: _waveColor == c ? p.primary : p.borderStrong, width: _waveColor == c ? 2.5 : 1),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text('BACKGROUND', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.mutedFg)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in _swatches)
                    GestureDetector(
                      onTap: () => setState(() => _bgColor = c),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: c,
                          border: Border.all(color: _bgColor == c ? p.primary : p.borderStrong, width: _bgColor == c ? 2.5 : 1),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _exportSvg(peaks),
                      icon: const Icon(Icons.code, size: 18),
                      label: const Text('Save SVG'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _exportPng(peaks),
                      icon: const Icon(Icons.image_outlined, size: 18),
                      label: const Text('Save PNG'),
                    ),
                  ),
                ],
              ),
              if (_status != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_status!, style: TextStyle(fontSize: 12, color: p.primary)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 5. Voice Recorder
// ---------------------------------------------------------------------------
class VoiceRecorderTool extends StatefulWidget {
  const VoiceRecorderTool({super.key});
  @override
  State<VoiceRecorderTool> createState() => _VoiceRecorderToolState();
}

class _VoiceRecorderToolState extends State<VoiceRecorderTool> {
  bool _recording = false;
  bool _paused = false;
  int _elapsedMs = 0;
  final List<double> _meter = List.filled(48, 0.05);
  List<Map<String, dynamic>> _memos = [];
  String? _playingPath;
  Timer? _timer;
  String? _status;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final list = await MediaBridge.listVoiceMemos();
      if (mounted) setState(() => _memos = list);
    } catch (_) {}
  }

  Future<void> _start() async {
    try {
      final ok = await MediaBridge.requestMicPermission();
      if (!ok) {
        setState(() => _status = 'Microphone permission denied');
        return;
      }
      await MediaBridge.startVoiceRecord();
      setState(() {
        _recording = true;
        _paused = false;
        _elapsedMs = 0;
        _status = null;
      });
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(milliseconds: 120), (_) async {
        final st = await MediaBridge.getVoiceAmplitude();
        if (!mounted || !_recording) return;
        final amp = (((st['amplitude'] ?? 0) as num).toDouble() / 32767.0).clamp(0.03, 1.0);
        setState(() {
          _elapsedMs = ((st['elapsedMs'] ?? 0) as num).toInt();
          _paused = (st['paused'] ?? false) as bool;
          _meter.removeAt(0);
          _meter.add(amp);
        });
      });
    } catch (e) {
      setState(() => _status = 'Record error: $e');
    }
  }

  Future<void> _togglePause() async {
    if (_paused) {
      await MediaBridge.resumeVoiceRecord();
      setState(() => _paused = false);
    } else {
      await MediaBridge.pauseVoiceRecord();
      setState(() => _paused = true);
    }
  }

  Future<void> _stop() async {
    _timer?.cancel();
    await MediaBridge.stopVoiceRecord();
    setState(() {
      _recording = false;
      _paused = false;
      _status = 'Saved voice memo locally';
    });
    _refresh();
  }

  Future<void> _play(String path) async {
    if (_playingPath == path) {
      await MediaBridge.stopAudio();
      setState(() => _playingPath = null);
      return;
    }
    await MediaBridge.playAudio(path);
    setState(() => _playingPath = path);
  }

  Future<void> _exportMemo(Map<String, dynamic> m) async {
    final ok = await MediaBridge.saveFile(
      sourcePath: m['path'] as String,
      suggestedName: m['name'] as String,
      mime: 'audio/mp4',
    );
    if (mounted) setState(() => _status = ok ? 'Exported ${m['name']}' : 'Export cancelled');
  }

  Future<void> _deleteMemo(String path) async {
    if (_playingPath == path) _playingPath = null;
    await MediaBridge.deleteLocalFile(path);
    _refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_recording) MediaBridge.stopVoiceRecord();
    MediaBridge.stopAudio();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        CanonPanel(
          title: _recording ? (_paused ? 'Paused' : 'Recording Live') : 'Voice Recorder',
          child: Column(
            children: [
              Text(
                fmtDurationMs(_elapsedMs),
                style: TextStyle(fontFamily: 'monospace', fontSize: 34, fontWeight: FontWeight.w700, color: _recording ? p.destructive : p.fg),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 76,
                width: double.infinity,
                child: CustomPaint(
                  painter: _WaveformPainter(
                    peaks: _meter,
                    color: _recording ? p.destructive : p.primary,
                    bgColor: p.bg,
                    style: 'mirrored',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (!_recording)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _start,
                    icon: const Icon(Icons.mic, size: 18),
                    label: const Text('Start Recording'),
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _togglePause,
                        icon: Icon(_paused ? Icons.play_arrow : Icons.pause, size: 18),
                        label: Text(_paused ? 'Resume' : 'Pause'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: p.destructive),
                        onPressed: _stop,
                        icon: const Icon(Icons.stop, size: 18),
                        label: const Text('Stop & Save'),
                      ),
                    ),
                  ],
                ),
              if (_status != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_status!, style: TextStyle(fontSize: 12, color: p.primary)),
                ),
            ],
          ),
        ),
        CanonPanel(
          title: 'Local Voice Memos (${_memos.length})',
          child: _memos.isEmpty
              ? Text('No recordings yet. Everything stays 100% on-device.', style: TextStyle(color: p.mutedFg, fontSize: 13))
              : Column(
                  children: [
                    for (final m in _memos)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: p.bg, border: Border.all(color: p.border)),
                        child: Row(
                          children: [
                            IconButton(
                              icon: Icon(_playingPath == m['path'] ? Icons.stop_circle : Icons.play_circle_outline, color: p.primary),
                              onPressed: () => _play(m['path'] as String),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(m['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                  Text(fmtBytes(((m['size'] ?? 0) as num).toInt()), style: TextStyle(fontSize: 11, color: p.mutedFg, fontFamily: 'monospace')),
                                ],
                              ),
                            ),
                            IconButton(icon: const Icon(Icons.save_alt, size: 18), onPressed: () => _exportMemo(m)),
                            IconButton(icon: Icon(Icons.delete_outline, size: 18, color: p.destructive), onPressed: () => _deleteMemo(m['path'] as String)),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
