import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import '../theme/canon_theme.dart';
import '../utils/audio_gif_dsp.dart';
import '../utils/helpers.dart';
import '../utils/media_bridge.dart';
import '../widgets/canon_widgets.dart';

// ---------------------------------------------------------------------------
// 1. Screen Recorder (MediaProjection foreground service)
// ---------------------------------------------------------------------------
class ScreenRecorderTool extends StatefulWidget {
  const ScreenRecorderTool({super.key});
  @override
  State<ScreenRecorderTool> createState() => _ScreenRecorderToolState();
}

class _ScreenRecorderToolState extends State<ScreenRecorderTool> {
  bool _recording = false;
  int _width = 720;
  int _fps = 30;
  int _bitrateMbps = 4;
  bool _withMic = false;
  List<Map<String, dynamic>> _recordings = [];
  Timer? _poll;
  String? _status;

  @override
  void initState() {
    super.initState();
    _syncState();
    _refresh();
  }

  Future<void> _syncState() async {
    try {
      final st = await MediaBridge.isScreenRecording();
      if (mounted) {
        setState(() {
          _recording = (st['recording'] ?? false) as bool;
          final err = st['lastError'] as String?;
          if (err != null && err.isNotEmpty) _status = 'Error: $err';
        });
      }
    } catch (_) {}
  }

  Future<void> _refresh() async {
    try {
      final list = await MediaBridge.listScreenRecordings();
      if (mounted) setState(() => _recordings = list);
    } catch (_) {}
  }

  Future<void> _start() async {
    try {
      if (_withMic) {
        final ok = await MediaBridge.requestMicPermission();
        if (!ok) {
          setState(() => _status = 'Microphone permission denied — recording without mic');
          _withMic = false;
        }
      }
      final res = await MediaBridge.startScreenRecord(
        width: _width,
        fps: _fps,
        bitrateMbps: _bitrateMbps,
        withMic: _withMic,
      );
      if (res['started'] == true) {
        setState(() {
          _recording = true;
          _status = 'Recording ${res['width']}×${res['height']} @ $_fps FPS. Use Stop button or notification.';
        });
        _poll?.cancel();
        _poll = Timer.periodic(const Duration(seconds: 2), (_) async {
          await _syncState();
          if (!_recording) {
            _poll?.cancel();
            _refresh();
          }
        });
      }
    } catch (e) {
      setState(() => _status = 'Error: $e');
    }
  }

  Future<void> _stop() async {
    _poll?.cancel();
    final res = await MediaBridge.stopScreenRecord();
    setState(() {
      _recording = false;
      final err = res['error'] as String?;
      _status = (err != null && err.isNotEmpty) ? 'Error: $err' : 'Screen recording saved locally!';
    });
    _refresh();
  }

  Future<void> _export(Map<String, dynamic> rec) async {
    final ok = await MediaBridge.saveFile(
      sourcePath: rec['path'] as String,
      suggestedName: rec['name'] as String,
      mime: 'video/mp4',
    );
    if (mounted) setState(() => _status = ok ? 'Saved ${rec['name']}!' : 'Save cancelled');
  }

  Future<void> _delete(String path) async {
    await MediaBridge.deleteLocalFile(path);
    _refresh();
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        CanonPanel(
          title: _recording ? 'Recording Active' : 'Screen Capture Settings',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CanonSegmented<int>(
                options: const [(480, '480p'), (720, '720p'), (1080, '1080p')],
                selected: _width,
                onChanged: _recording ? (_) {} : (v) => setState(() => _width = v),
              ),
              const SizedBox(height: 8),
              CanonSegmented<int>(
                options: const [(24, '24 FPS'), (30, '30 FPS'), (60, '60 FPS')],
                selected: _fps,
                onChanged: _recording ? (_) {} : (v) => setState(() => _fps = v),
              ),
              const SizedBox(height: 8),
              CanonSegmented<int>(
                options: const [(2, '2 Mbps'), (4, '4 Mbps'), (8, '8 Mbps')],
                selected: _bitrateMbps,
                onChanged: _recording ? (_) {} : (v) => setState(() => _bitrateMbps = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Record microphone audio', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                value: _withMic,
                onChanged: _recording ? null : (v) => setState(() => _withMic = v),
              ),
              if (!_recording)
                ElevatedButton.icon(
                  onPressed: _start,
                  icon: const Icon(Icons.screen_share_outlined, size: 18),
                  label: const Text('Start Screen Recording'),
                )
              else
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: p.destructive),
                  onPressed: _stop,
                  icon: const Icon(Icons.stop, size: 18),
                  label: const Text('Stop & Save Recording'),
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
          title: 'Local Screen Recordings (${_recordings.length})',
          child: _recordings.isEmpty
              ? Text('No screen recordings yet. Runs locally via Android MediaProjection.', style: TextStyle(color: p.mutedFg, fontSize: 13))
              : Column(
                  children: [
                    for (final r in _recordings)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: p.bg, border: Border.all(color: p.border)),
                        child: Row(
                          children: [
                            Icon(Icons.videocam_outlined, color: p.primary, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                  Text(fmtBytes(((r['size'] ?? 0) as num).toInt()), style: TextStyle(fontSize: 11, color: p.mutedFg, fontFamily: 'monospace')),
                                ],
                              ),
                            ),
                            IconButton(icon: const Icon(Icons.save_alt, size: 18), onPressed: () => _export(r)),
                            IconButton(icon: Icon(Icons.delete_outline, size: 18, color: p.destructive), onPressed: () => _delete(r['path'] as String)),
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

// ---------------------------------------------------------------------------
// 2. Subtitle Studio (Live preview + Media3 burn-in)
// ---------------------------------------------------------------------------
class SubtitleStudioTool extends StatefulWidget {
  const SubtitleStudioTool({super.key});
  @override
  State<SubtitleStudioTool> createState() => _SubtitleStudioToolState();
}

class _SubtitleStudioToolState extends State<SubtitleStudioTool> {
  static const _sampleSrt = '''1
00:00:00,000 --> 00:00:03,000
Welcome to fahmtools Subtitle Studio

2
00:00:03,200 --> 00:00:06,500
Burn crisp captions straight into MP4 offline''';

  final _srtCtrl = TextEditingController(text: _sampleSrt);
  PickedMediaFile? _video;
  Uint8List? _frame;
  double _fontSize = 26;
  double _bgAlpha = 0.68;
  double _bottomMargin = 0.10;
  Color _textColor = const Color(0xFFFFFFFF);
  bool _busy = false;
  Map<String, dynamic>? _out;
  String? _status;

  Future<void> _pickVideo() async {
    try {
      final f = await MediaBridge.pickFile(mime: 'video/*');
      if (f == null) return;
      final meta = await MediaBridge.inspectMedia(f.path);
      final dur = ((meta['durationMs'] ?? 1000) as num).toInt();
      final frame = await MediaBridge.extractFrame(f.path, dur ~/ 4, maxWidth: 720);
      setState(() {
        _video = f;
        _frame = frame;
        _out = null;
        _status = null;
      });
    } catch (e) {
      setState(() => _status = 'Error: $e');
    }
  }

  Future<void> _burn() async {
    if (_video == null) return;
    final cues = parseSubtitles(_srtCtrl.text);
    if (cues.isEmpty) {
      setState(() => _status = 'Add valid SRT/VTT cues first');
      return;
    }
    setState(() {
      _busy = true;
      _out = null;
      _status = 'Burning ${cues.length} subtitle cues via Media3 Transformer...';
    });
    try {
      final bg = Color.fromRGBO(0, 0, 0, _bgAlpha).toARGB32();
      final res = await MediaBridge.burnSubtitles(
        videoPath: _video!.path,
        cues: cues.map((c) => c.toMap()).toList(),
        fontSize: _fontSize,
        textColor: _textColor.toARGB32(),
        bgColor: bg,
        bottomMargin: _bottomMargin,
      );
      setState(() {
        _out = res;
        _status = 'Burned-in MP4 ready (${fmtBytes(((res['size'] ?? 0) as num).toInt())})';
      });
    } catch (e) {
      setState(() => _status = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveVideo() async {
    if (_out == null) return;
    final base = (_video?.name ?? 'video').replaceAll(RegExp(r'\.[^.]+$'), '');
    final ok = await MediaBridge.saveFile(
      sourcePath: _out!['path'] as String,
      suggestedName: '${base}_subtitled.mp4',
      mime: 'video/mp4',
    );
    if (mounted) setState(() => _status = ok ? 'Saved subtitled MP4!' : 'Save cancelled');
  }

  Future<void> _saveSrt(bool vtt) async {
    final cues = parseSubtitles(_srtCtrl.text);
    final txt = vtt ? formatVtt(cues) : formatSrt(cues);
    final ok = await MediaBridge.saveBytes(
      bytes: Uint8List.fromList(utf8.encode(txt)),
      suggestedName: vtt ? 'subtitles.vtt' : 'subtitles.srt',
      mime: 'text/plain',
    );
    if (mounted) setState(() => _status = ok ? 'Exported ${vtt ? "VTT" : "SRT"}!' : 'Export cancelled');
  }

  @override
  void dispose() {
    _srtCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final cues = parseSubtitles(_srtCtrl.text);
    final sampleText = cues.isNotEmpty ? cues.first.text : 'Subtitle preview text';

    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Video & Style Preview',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ElevatedButton.icon(
                onPressed: _busy ? null : _pickVideo,
                icon: const Icon(Icons.subtitles, size: 18),
                label: Text(_video == null ? 'Pick Video File' : _video!.name),
              ),
              const SizedBox(height: 10),
              Container(
                height: 185,
                decoration: BoxDecoration(color: const Color(0xFF151A22), border: Border.all(color: p.borderStrong)),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_frame != null) Image.memory(_frame!, fit: BoxFit.contain),
                    Align(
                      alignment: Alignment(0, 1.0 - _bottomMargin * 2.2),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: _bgAlpha),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          sampleText,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _textColor, fontSize: _fontSize * 0.6, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text('Font Size: ${_fontSize.round()} sp', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
              Slider(min: 16, max: 44, value: _fontSize, onChanged: (v) => setState(() => _fontSize = v)),
              Text('Box Opacity: ${(_bgAlpha * 100).round()}%', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
              Slider(min: 0, max: 1, value: _bgAlpha, onChanged: (v) => setState(() => _bgAlpha = v)),
              Text('Bottom Margin: ${(_bottomMargin * 100).round()}%', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
              Slider(min: 0.02, max: 0.35, value: _bottomMargin, onChanged: (v) => setState(() => _bottomMargin = v)),
              CanonSegmented<int>(
                options: const [(0xFFFFFFFF, 'White'), (0xFFFFE156, 'Yellow'), (0xFF72F1B8, 'Mint')],
                selected: _textColor.toARGB32(),
                onChanged: (v) => setState(() => _textColor = Color(v)),
              ),
            ],
          ),
        ),
        CanonPanel(
          title: 'Captions (SRT / VTT) · ${cues.length} cues',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _srtCtrl,
                maxLines: 7,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                decoration: const InputDecoration(hintText: 'Paste SRT or VTT subtitles...'),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: OutlinedButton(onPressed: () => _saveSrt(false), child: const Text('Export SRT'))),
                  const SizedBox(width: 8),
                  Expanded(child: OutlinedButton(onPressed: () => _saveSrt(true), child: const Text('Export VTT'))),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: (_video == null || _busy) ? null : _burn,
                      icon: const Icon(Icons.local_fire_department_outlined, size: 18),
                      label: Text(_busy ? 'Burning...' : 'Burn Subtitles into MP4'),
                    ),
                  ),
                  if (_busy) ...[
                    const SizedBox(width: 8),
                    OutlinedButton(onPressed: MediaBridge.cancelTransform, child: const Text('Cancel')),
                  ],
                ],
              ),
              if (_out != null) ...[
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: _saveVideo,
                  icon: const Icon(Icons.save_alt, size: 18),
                  label: const Text('Save Subtitled MP4'),
                ),
              ],
              if (_status != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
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
// 3. Auto Subtitle (VAD energy segmenter + Android SpeechRecognizer dictation)
// ---------------------------------------------------------------------------
class AutoSubtitleTool extends StatefulWidget {
  const AutoSubtitleTool({super.key});
  @override
  State<AutoSubtitleTool> createState() => _AutoSubtitleToolState();
}

class _AutoSubtitleToolState extends State<AutoSubtitleTool> {
  String _mode = 'vad'; // 'vad' | 'dictate'
  String _format = 'srt';
  double _thresholdDb = -34.0;
  int _minSegMs = 450;
  final _scriptCtrl = TextEditingController();
  final List<SubtitleCue> _cues = [];
  bool _busy = false;
  bool _listening = false;
  String _partial = '';
  int _dictateStartMs = 0;
  int _segStartMs = 0;
  String? _status;

  @override
  void initState() {
    super.initState();
    MediaBridge.setEventHandler((call) async {
      if (!mounted) return;
      if (call.method == 'onSpeechResult') {
        final map = Map<String, dynamic>.from(call.arguments as Map);
        final text = ((map['text'] ?? '') as String).trim();
        final isFinal = (map['final'] ?? false) as bool;
        if (isFinal && text.isNotEmpty) {
          final now = DateTime.now().millisecondsSinceEpoch - _dictateStartMs;
          setState(() {
            _cues.add(SubtitleCue(startMs: _segStartMs, endMs: now.clamp(_segStartMs + 800, now + 1), text: text));
            _segStartMs = now + 150;
            _partial = '';
            _listening = false;
            _status = 'Added caption cue #${_cues.length}';
          });
        } else {
          setState(() => _partial = text);
        }
      } else if (call.method == 'onSpeechError') {
        setState(() {
          _listening = false;
          _status = 'SpeechRecognizer ended (code ${call.arguments})';
        });
      }
    });
  }

  Future<void> _segmentAudio() async {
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
      final wavData = f.name.toLowerCase().endsWith('.wav')
          ? WavData.parseWav(await MediaBridge.readFileBytes(f.path))
          : WavData.parseWav(
              await MediaBridge.readFileBytes(
                ((await MediaBridge.decodeAudioToWav(f.path, maxSeconds: 180))['path'] ?? '') as String,
                maxBytes: 40 * 1024 * 1024,
              ),
            );
      final segs = wavData.detectSpeechSegments(thresholdDb: _thresholdDb, minSegmentMs: _minSegMs);
      final lines = _scriptCtrl.text
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
      final out = <SubtitleCue>[];
      for (var i = 0; i < segs.length; i++) {
        final s = segs[i];
        final text = i < lines.length ? lines[i] : '[Segment ${i + 1}]';
        out.add(SubtitleCue(startMs: s.$1, endMs: s.$2, text: text));
      }
      setState(() {
        _cues
          ..clear()
          ..addAll(out);
        _status = 'Detected ${segs.length} speech segments in ${f.name}';
      });
    } catch (e) {
      setState(() => _status = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleDictation() async {
    if (_listening) {
      await MediaBridge.stopSpeechDictation();
      setState(() => _listening = false);
      return;
    }
    final ok = await MediaBridge.requestMicPermission();
    if (!ok) {
      setState(() => _status = 'Microphone permission denied');
      return;
    }
    if (_dictateStartMs == 0) _dictateStartMs = DateTime.now().millisecondsSinceEpoch;
    _segStartMs = DateTime.now().millisecondsSinceEpoch - _dictateStartMs;
    try {
      await MediaBridge.startSpeechDictation();
      setState(() {
        _listening = true;
        _partial = '';
        _status = 'Listening... speak a phrase to generate a timestamped cue.';
      });
    } catch (e) {
      setState(() => _status = 'Dictation error: $e');
    }
  }

  Future<void> _saveSubtitles() async {
    final text = _format == 'vtt' ? formatVtt(_cues) : formatSrt(_cues);
    final ok = await MediaBridge.saveBytes(
      bytes: Uint8List.fromList(utf8.encode(text)),
      suggestedName: 'auto_subtitles.$_format',
      mime: 'text/plain',
    );
    if (mounted) setState(() => _status = ok ? 'Saved auto_subtitles.$_format!' : 'Save cancelled');
  }

  @override
  void dispose() {
    MediaBridge.setEventHandler(null);
    MediaBridge.stopSpeechDictation();
    _scriptCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final outText = _cues.isEmpty ? '' : (_format == 'vtt' ? formatVtt(_cues) : formatSrt(_cues));

    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Mode & Info',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CanonSegmented<String>(
                options: const [('vad', 'Audio VAD + Script'), ('dictate', 'Live Dictation')],
                selected: _mode,
                onChanged: (v) => setState(() => _mode = v),
              ),
              const SizedBox(height: 8),
              Text(
                'Uses on-device energy VAD (offline) or Android SpeechRecognizer dictation. Note: full Whisper neural model is not bundled inside this APK to keep download size small.',
                style: TextStyle(fontSize: 12, color: p.mutedFg),
              ),
            ],
          ),
        ),
        if (_mode == 'vad')
          CanonPanel(
            title: 'Speech Segmentation',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Threshold: ${_thresholdDb.toStringAsFixed(0)} dBFS', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                Slider(min: -55, max: -15, value: _thresholdDb, onChanged: (v) => setState(() => _thresholdDb = v)),
                Text('Min Segment: $_minSegMs ms', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                Slider(min: 200, max: 1500, value: _minSegMs.toDouble(), onChanged: (v) => setState(() => _minSegMs = v.round())),
                TextField(
                  controller: _scriptCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(hintText: 'Optional: paste transcript lines (one per segment) to auto-align...'),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: _busy ? null : _segmentAudio,
                  icon: const Icon(Icons.subtitles_outlined, size: 18),
                  label: Text(_busy ? 'Analyzing...' : 'Pick Audio & Generate Cues'),
                ),
              ],
            ),
          )
        else
          CanonPanel(
            title: 'Live Dictation Captioner',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: _listening ? p.destructive : p.primary),
                  onPressed: _toggleDictation,
                  icon: Icon(_listening ? Icons.stop : Icons.mic, size: 18),
                  label: Text(_listening ? 'Stop Listening' : 'Dictate Next Subtitle Cue'),
                ),
                if (_partial.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('Live: $_partial', style: TextStyle(fontStyle: FontStyle.italic, color: p.primary)),
                  ),
              ],
            ),
          ),
        if (_status != null)
          Text(_status!, style: TextStyle(fontSize: 12, color: p.primary)),
        if (outText.isNotEmpty)
          CanonPanel(
            title: 'Generated Subtitles (${_cues.length} cues)',
            trailing: OutlinedButton(
              onPressed: () => setState(() {
                _cues.clear();
                _dictateStartMs = 0;
              }),
              child: const Text('Clear', style: TextStyle(fontSize: 12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CanonSegmented<String>(
                  options: const [('srt', 'SRT'), ('vtt', 'VTT')],
                  selected: _format,
                  onChanged: (v) => setState(() => _format = v),
                ),
                const SizedBox(height: 8),
                CanonCodeBox(text: outText, maxHeight: 220),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => copyWithToast(context, outText),
                        icon: const Icon(Icons.copy, size: 16),
                        label: const Text('Copy'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _saveSubtitles,
                        icon: const Icon(Icons.save_alt, size: 16),
                        label: Text('Save .$_format'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
