import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import '../theme/canon_theme.dart';
import '../utils/audio_gif_dsp.dart';
import '../utils/media_bridge.dart';
import '../widgets/canon_widgets.dart';

// ---------------------------------------------------------------------------
// 1. Video Atlas
// ---------------------------------------------------------------------------
class VideoAtlasTool extends StatefulWidget {
  const VideoAtlasTool({super.key});
  @override
  State<VideoAtlasTool> createState() => _VideoAtlasToolState();
}

class _VideoAtlasToolState extends State<VideoAtlasTool> {
  PickedMediaFile? _file;
  Map<String, dynamic>? _meta;
  Uint8List? _thumb;
  bool _busy = false;
  String? _err;

  Future<void> _pick() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final f = await MediaBridge.pickFile(mime: 'video/*');
      if (f == null) {
        setState(() => _busy = false);
        return;
      }
      final meta = await MediaBridge.inspectMedia(f.path);
      final dur = ((meta['durationMs'] ?? 0) as num).toInt();
      final thumb = await MediaBridge.extractFrame(f.path, dur ~/ 3, maxWidth: 720);
      setState(() {
        _file = f;
        _meta = meta;
        _thumb = thumb;
      });
    } catch (e) {
      setState(() => _err = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final w = ((_meta?['width'] ?? 0) as num).toInt();
    final h = ((_meta?['height'] ?? 0) as num).toInt();
    final rot = ((_meta?['rotation'] ?? 0) as num).toInt();
    final dur = ((_meta?['durationMs'] ?? 0) as num).toInt();
    final br = ((_meta?['bitrate'] ?? 0) as num).toDouble();
    final report = _meta == null ? '' : const JsonEncoder.withIndent('  ').convert({'file': _file?.name, 'sizeBytes': _file?.size, ..._meta!});

    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Source Video',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ElevatedButton.icon(
                onPressed: _busy ? null : _pick,
                icon: const Icon(Icons.video_file_outlined, size: 18),
                label: Text(_busy ? 'Inspecting...' : 'Pick Video File'),
              ),
              if (_file != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('${_file!.name} (${fmtBytes(_file!.size)})', style: TextStyle(fontSize: 12, color: p.mutedFg, fontFamily: 'monospace')),
                ),
              if (_err != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(_err!, style: TextStyle(color: p.destructive, fontSize: 12)),
                ),
            ],
          ),
        ),
        if (_meta != null) ...[
          if (_thumb != null)
            CanonPanel(
              title: 'Preview Frame',
              child: Container(
                decoration: BoxDecoration(border: Border.all(color: p.borderStrong)),
                child: Image.memory(_thumb!, fit: BoxFit.contain, height: 190),
              ),
            ),
          CanonStatGrid(
            stats: [
              ('Resolution', '$w×$h ($rot°)'),
              ('Duration', fmtDurationMs(dur)),
              ('Bitrate', '${(br / 1000).round()} kbps'),
              ('Audio', (_meta!['hasAudio'] == true) ? '${_meta!['sampleRate'] ?? ''} Hz · ${_meta!['channels'] ?? ''}ch' : 'None'),
            ],
          ),
          CanonPanel(
            title: 'Tracks & Metadata (JSON)',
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
// 2. Audio Extractor (lossless MediaMuxer)
// ---------------------------------------------------------------------------
class AudioExtractorTool extends StatefulWidget {
  const AudioExtractorTool({super.key});
  @override
  State<AudioExtractorTool> createState() => _AudioExtractorToolState();
}

class _AudioExtractorToolState extends State<AudioExtractorTool> {
  PickedMediaFile? _file;
  Map<String, dynamic>? _out;
  bool _busy = false;
  bool _playing = false;
  String? _status;

  Future<void> _pickAndExtract() async {
    setState(() {
      _busy = true;
      _status = null;
      _out = null;
    });
    try {
      final f = await MediaBridge.pickFile(mime: 'video/*');
      if (f == null) {
        setState(() => _busy = false);
        return;
      }
      setState(() => _file = f);
      final res = await MediaBridge.extractAudio(f.path);
      setState(() {
        _out = res;
        _status = 'Extracted audio track losslessly (.m4a)';
      });
    } catch (e) {
      setState(() => _status = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _togglePlay() async {
    if (_out == null) return;
    if (_playing) {
      await MediaBridge.stopAudio();
      setState(() => _playing = false);
    } else {
      await MediaBridge.playAudio(_out!['path'] as String);
      setState(() => _playing = true);
    }
  }

  Future<void> _save() async {
    if (_out == null) return;
    final base = (_file?.name ?? 'video').replaceAll(RegExp(r'\.[^.]+$'), '');
    final ok = await MediaBridge.saveFile(
      sourcePath: _out!['path'] as String,
      suggestedName: '${base}_audio.m4a',
      mime: 'audio/mp4',
    );
    if (mounted) setState(() => _status = ok ? 'Saved .m4a file!' : 'Save cancelled');
  }

  @override
  void dispose() {
    MediaBridge.stopAudio();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Lossless Audio Extraction',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Copies the original audio track straight out of MP4/MOV/MKV using native Android MediaMuxer — zero re-encoding.', style: TextStyle(fontSize: 13, color: p.mutedFg)),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _busy ? null : _pickAndExtract,
                icon: const Icon(Icons.library_music_outlined, size: 18),
                label: Text(_busy ? 'Extracting...' : 'Pick Video & Extract Audio'),
              ),
              if (_file != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Source: ${_file!.name} (${fmtBytes(_file!.size)})', style: TextStyle(fontSize: 12, color: p.mutedFg, fontFamily: 'monospace')),
                ),
            ],
          ),
        ),
        if (_out != null)
          CanonPanel(
            title: 'Extracted Track',
            child: Column(
              children: [
                CanonStatGrid(
                  stats: [
                    ('Source Size', fmtBytes(_file?.size ?? 0)),
                    ('Audio Size', fmtBytes(((_out!['size'] ?? 0) as num).toInt())),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _togglePlay,
                        icon: Icon(_playing ? Icons.stop : Icons.play_arrow, size: 18),
                        label: Text(_playing ? 'Stop' : 'Preview'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _save,
                        icon: const Icon(Icons.save_alt, size: 18),
                        label: const Text('Save M4A'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (_status != null)
          Text(_status!, style: TextStyle(fontSize: 12, color: p.primary)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 3. Video Muter (lossless MediaMuxer)
// ---------------------------------------------------------------------------
class VideoMuterTool extends StatefulWidget {
  const VideoMuterTool({super.key});
  @override
  State<VideoMuterTool> createState() => _VideoMuterToolState();
}

class _VideoMuterToolState extends State<VideoMuterTool> {
  PickedMediaFile? _file;
  Map<String, dynamic>? _out;
  bool _busy = false;
  String? _status;

  Future<void> _pickAndMute() async {
    setState(() {
      _busy = true;
      _status = null;
      _out = null;
    });
    try {
      final f = await MediaBridge.pickFile(mime: 'video/*');
      if (f == null) {
        setState(() => _busy = false);
        return;
      }
      setState(() => _file = f);
      final res = await MediaBridge.muteVideo(f.path);
      setState(() {
        _out = res;
        _status = 'Audio track removed losslessly!';
      });
    } catch (e) {
      setState(() => _status = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_out == null) return;
    final base = (_file?.name ?? 'video').replaceAll(RegExp(r'\.[^.]+$'), '');
    final ok = await MediaBridge.saveFile(
      sourcePath: _out!['path'] as String,
      suggestedName: '${base}_muted.mp4',
      mime: 'video/mp4',
    );
    if (mounted) setState(() => _status = ok ? 'Saved muted MP4!' : 'Save cancelled');
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final srcSize = _file?.size ?? 0;
    final outSize = ((_out?['size'] ?? 0) as num).toInt();
    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Strip Audio Track',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Remuxes only the video stream without re-encoding — instant and preserves 100% original quality & rotation.', style: TextStyle(fontSize: 13, color: p.mutedFg)),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _busy ? null : _pickAndMute,
                icon: const Icon(Icons.volume_off_outlined, size: 18),
                label: Text(_busy ? 'Stripping audio...' : 'Pick Video & Mute'),
              ),
            ],
          ),
        ),
        if (_out != null)
          CanonPanel(
            title: 'Result',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CanonStatGrid(
                  stats: [
                    ('Before', fmtBytes(srcSize)),
                    ('After', fmtBytes(outSize)),
                  ],
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_alt, size: 18),
                  label: const Text('Save Muted MP4'),
                ),
              ],
            ),
          ),
        if (_status != null)
          Text(_status!, style: TextStyle(fontSize: 12, color: p.primary)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 4. Video Trimmer (lossless MediaMuxer)
// ---------------------------------------------------------------------------
class VideoTrimmerTool extends StatefulWidget {
  const VideoTrimmerTool({super.key});
  @override
  State<VideoTrimmerTool> createState() => _VideoTrimmerToolState();
}

class _VideoTrimmerToolState extends State<VideoTrimmerTool> {
  PickedMediaFile? _file;
  int _durationMs = 0;
  double _startFrac = 0.0;
  double _endFrac = 1.0;
  Uint8List? _startFrame;
  Uint8List? _endFrame;
  Map<String, dynamic>? _out;
  bool _busy = false;
  String? _status;

  Future<void> _pick() async {
    setState(() {
      _busy = true;
      _status = null;
      _out = null;
    });
    try {
      final f = await MediaBridge.pickFile(mime: 'video/*');
      if (f == null) {
        setState(() => _busy = false);
        return;
      }
      final meta = await MediaBridge.inspectMedia(f.path);
      final dur = ((meta['durationMs'] ?? 0) as num).toInt();
      final sf = await MediaBridge.extractFrame(f.path, 0, maxWidth: 360);
      final ef = await MediaBridge.extractFrame(f.path, (dur - 200).clamp(0, dur), maxWidth: 360);
      setState(() {
        _file = f;
        _durationMs = dur;
        _startFrac = 0;
        _endFrac = 1;
        _startFrame = sf;
        _endFrame = ef;
      });
    } catch (e) {
      setState(() => _status = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refreshThumbs() async {
    if (_file == null) return;
    final sf = await MediaBridge.extractFrame(_file!.path, (_startFrac * _durationMs).round(), maxWidth: 360);
    final ef = await MediaBridge.extractFrame(_file!.path, (_endFrac * _durationMs).round(), maxWidth: 360);
    if (mounted) {
      setState(() {
        _startFrame = sf;
        _endFrame = ef;
      });
    }
  }

  Future<void> _trim() async {
    if (_file == null) return;
    setState(() {
      _busy = true;
      _status = 'Trimming losslessly (keyframe-synced)...';
    });
    try {
      final res = await MediaBridge.trimVideo(
        _file!.path,
        (_startFrac * _durationMs).round(),
        (_endFrac * _durationMs).round(),
      );
      setState(() {
        _out = res;
        _status = 'Trimmed MP4 ready (${fmtBytes(((res['size'] ?? 0) as num).toInt())})';
      });
    } catch (e) {
      setState(() => _status = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_out == null) return;
    final base = (_file?.name ?? 'video').replaceAll(RegExp(r'\.[^.]+$'), '');
    final ok = await MediaBridge.saveFile(
      sourcePath: _out!['path'] as String,
      suggestedName: '${base}_trimmed.mp4',
      mime: 'video/mp4',
    );
    if (mounted) setState(() => _status = ok ? 'Saved trimmed MP4!' : 'Save cancelled');
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final inMs = (_startFrac * _durationMs).round();
    final outMs = (_endFrac * _durationMs).round();

    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Source Video',
          child: ElevatedButton.icon(
            onPressed: _busy ? null : _pick,
            icon: const Icon(Icons.movie_edit, size: 18),
            label: Text(_file == null ? 'Pick Video File' : _file!.name),
          ),
        ),
        if (_file != null) ...[
          CanonPanel(
            title: 'In / Out Preview',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 110,
                        decoration: BoxDecoration(border: Border.all(color: p.borderStrong), color: p.bg),
                        child: _startFrame != null ? Image.memory(_startFrame!, fit: BoxFit.contain) : const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        height: 110,
                        decoration: BoxDecoration(border: Border.all(color: p.borderStrong), color: p.bg),
                        child: _endFrame != null ? Image.memory(_endFrame!, fit: BoxFit.contain) : const SizedBox.shrink(),
                      ),
                    ),
                  ],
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
                  onChangeEnd: (_) => _refreshThumbs(),
                ),
                CanonStatGrid(
                  columns: 3,
                  stats: [
                    ('In', fmtDurationMs(inMs)),
                    ('Out', fmtDurationMs(outMs)),
                    ('Clip', fmtDurationMs(outMs - inMs)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _busy ? null : _trim,
                        icon: const Icon(Icons.content_cut, size: 18),
                        label: Text(_busy ? 'Working...' : 'Trim Video'),
                      ),
                    ),
                    if (_out != null) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _save,
                          icon: const Icon(Icons.save_alt, size: 18),
                          label: const Text('Save MP4'),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
        if (_status != null)
          Text(_status!, style: TextStyle(fontSize: 12, color: p.primary)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 5. Frame Extractor (Single Still + Contact Sheet PNG)
// ---------------------------------------------------------------------------
class FrameExtractorTool extends StatefulWidget {
  const FrameExtractorTool({super.key});
  @override
  State<FrameExtractorTool> createState() => _FrameExtractorToolState();
}

class _FrameExtractorToolState extends State<FrameExtractorTool> {
  PickedMediaFile? _file;
  int _durationMs = 0;
  String _mode = 'still';
  double _timeFrac = 0.25;
  int _cols = 3;
  int _rows = 3;
  bool _showTs = true;
  Uint8List? _preview;
  bool _busy = false;
  String? _status;

  Future<void> _pick() async {
    setState(() {
      _busy = true;
      _status = null;
      _preview = null;
    });
    try {
      final f = await MediaBridge.pickFile(mime: 'video/*');
      if (f == null) {
        setState(() => _busy = false);
        return;
      }
      final meta = await MediaBridge.inspectMedia(f.path);
      final dur = ((meta['durationMs'] ?? 0) as num).toInt();
      setState(() {
        _file = f;
        _durationMs = dur;
      });
      await _grab();
    } catch (e) {
      setState(() => _status = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _grab() async {
    if (_file == null) return;
    setState(() => _busy = true);
    try {
      if (_mode == 'still') {
        final png = await MediaBridge.extractFrame(_file!.path, (_timeFrac * _durationMs).round(), maxWidth: 1080);
        setState(() {
          _preview = png;
          _status = 'Captured frame at ${fmtDurationMs((_timeFrac * _durationMs).round())}';
        });
      } else {
        final sheet = await MediaBridge.buildContactSheet(
          path: _file!.path,
          cols: _cols,
          rows: _rows,
          tileWidth: 320,
          showTimestamps: _showTs,
        );
        setState(() {
          _preview = sheet['bytes'] as Uint8List?;
          _status = 'Contact sheet ${sheet['width']}×${sheet['height']} px ready';
        });
      }
    } catch (e) {
      setState(() => _status = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_preview == null) return;
    final base = (_file?.name ?? 'video').replaceAll(RegExp(r'\.[^.]+$'), '');
    final name = _mode == 'still' ? '${base}_frame.png' : '${base}_sheet_${_cols}x$_rows.png';
    final ok = await MediaBridge.saveBytes(bytes: _preview!, suggestedName: name, mime: 'image/png');
    if (mounted) setState(() => _status = ok ? 'Saved $name!' : 'Save cancelled');
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Source Video',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ElevatedButton.icon(
                onPressed: _busy ? null : _pick,
                icon: const Icon(Icons.burst_mode_outlined, size: 18),
                label: Text(_file == null ? 'Pick Video File' : _file!.name),
              ),
              const SizedBox(height: 10),
              CanonSegmented<String>(
                options: const [('still', 'Single Frame'), ('sheet', 'Contact Sheet')],
                selected: _mode,
                onChanged: (v) {
                  setState(() => _mode = v);
                  if (_file != null) _grab();
                },
              ),
            ],
          ),
        ),
        if (_file != null) ...[
          CanonPanel(
            title: _mode == 'still' ? 'Timestamp' : 'Grid Layout',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_mode == 'still') ...[
                  Text('Position: ${fmtDurationMs((_timeFrac * _durationMs).round())} / ${fmtDurationMs(_durationMs)}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                  Slider(
                    value: _timeFrac,
                    onChanged: (v) => setState(() => _timeFrac = v),
                    onChangeEnd: (_) => _grab(),
                  ),
                ] else ...[
                  CanonSegmented<int>(
                    options: const [(2, '2×2'), (3, '3×3'), (4, '4×3')],
                    selected: _cols,
                    onChanged: (v) {
                      setState(() {
                        _cols = v;
                        _rows = v == 2 ? 2 : 3;
                      });
                      _grab();
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Burn timestamps onto tiles', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    value: _showTs,
                    onChanged: (v) {
                      setState(() => _showTs = v);
                      _grab();
                    },
                  ),
                ],
                ElevatedButton.icon(
                  onPressed: _busy ? null : _grab,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(_busy ? 'Rendering...' : 'Render Preview'),
                ),
              ],
            ),
          ),
          if (_preview != null)
            CanonPanel(
              title: 'Output PNG',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    decoration: BoxDecoration(border: Border.all(color: p.borderStrong)),
                    child: Image.memory(_preview!, fit: BoxFit.contain),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save_alt, size: 18),
                    label: const Text('Save PNG'),
                  ),
                ],
              ),
            ),
        ],
        if (_status != null)
          Text(_status!, style: TextStyle(fontSize: 12, color: p.primary)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 6. Video Compressor (Media3 Transformer H.264/AAC)
// ---------------------------------------------------------------------------
class VideoCompressorTool extends StatefulWidget {
  const VideoCompressorTool({super.key});
  @override
  State<VideoCompressorTool> createState() => _VideoCompressorToolState();
}

class _VideoCompressorToolState extends State<VideoCompressorTool> {
  PickedMediaFile? _file;
  int _durationMs = 10000;
  int _maxHeight = 720;
  double _targetMb = 10.0;
  Map<String, dynamic>? _out;
  bool _busy = false;
  String? _status;

  int get _computedBitrateBps {
    final sec = (_durationMs / 1000.0).clamp(1.0, 7200.0);
    final totalBits = _targetMb * 8 * 1024 * 1024;
    final videoBps = (totalBits / sec) - 128000;
    return videoBps.round().clamp(300000, 14000000);
  }

  Future<void> _pick() async {
    try {
      final f = await MediaBridge.pickFile(mime: 'video/*');
      if (f == null) return;
      final meta = await MediaBridge.inspectMedia(f.path);
      final dur = ((meta['durationMs'] ?? 10000) as num).toInt().clamp(1000, 7200000);
      final origMb = f.size / (1024 * 1024);
      setState(() {
        _file = f;
        _durationMs = dur;
        _targetMb = (origMb * 0.45).clamp(2.0, 120.0);
        _out = null;
        _status = null;
      });
    } catch (e) {
      setState(() => _status = 'Error: $e');
    }
  }

  Future<void> _compress() async {
    if (_file == null) return;
    setState(() {
      _busy = true;
      _out = null;
      _status = 'Transcoding with hardware Media3 H.264...';
    });
    try {
      final res = await MediaBridge.compressVideo(
        videoPath: _file!.path,
        maxHeight: _maxHeight,
        bitrateBps: _computedBitrateBps,
      );
      setState(() {
        _out = res;
        _status = 'Compression complete!';
      });
    } catch (e) {
      setState(() => _status = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_out == null) return;
    final base = (_file?.name ?? 'video').replaceAll(RegExp(r'\.[^.]+$'), '');
    final ok = await MediaBridge.saveFile(
      sourcePath: _out!['path'] as String,
      suggestedName: '${base}_${_maxHeight}p.mp4',
      mime: 'video/mp4',
    );
    if (mounted) setState(() => _status = ok ? 'Saved compressed MP4!' : 'Save cancelled');
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final srcSize = _file?.size ?? 0;
    final outSize = ((_out?['size'] ?? 0) as num).toInt();
    final savedPct = srcSize > 0 && outSize > 0 ? ((1 - outSize / srcSize) * 100) : 0.0;

    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Source Video',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ElevatedButton.icon(
                onPressed: _busy ? null : _pick,
                icon: const Icon(Icons.video_settings_outlined, size: 18),
                label: Text(_file == null ? 'Pick Video File' : '${_file!.name} (${fmtBytes(_file!.size)})'),
              ),
              if (_file != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Duration: ${fmtDurationMs(_durationMs)} · Computed video bitrate: ${(_computedBitrateBps / 1000).round()} kbps', style: TextStyle(fontSize: 12, color: p.mutedFg, fontFamily: 'monospace')),
                ),
            ],
          ),
        ),
        CanonPanel(
          title: 'Compression Target',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CanonSegmented<int>(
                options: const [(360, '360p'), (480, '480p'), (720, '720p'), (1080, '1080p')],
                selected: _maxHeight,
                onChanged: (v) => setState(() => _maxHeight = v),
              ),
              const SizedBox(height: 12),
              Text('Target Max Size: ${_targetMb.toStringAsFixed(1)} MB', style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700)),
              Slider(
                min: 1,
                max: 120,
                value: _targetMb.clamp(1, 120),
                onChanged: (v) => setState(() => _targetMb = v),
              ),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: (_file == null || _busy) ? null : _compress,
                      icon: const Icon(Icons.compress, size: 18),
                      label: Text(_busy ? 'Compressing...' : 'Compress Video'),
                    ),
                  ),
                  if (_busy) ...[
                    const SizedBox(width: 8),
                    OutlinedButton(onPressed: MediaBridge.cancelTransform, child: const Text('Cancel')),
                  ],
                ],
              ),
            ],
          ),
        ),
        if (_out != null)
          CanonPanel(
            title: 'Compressed Result',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CanonStatGrid(
                  columns: 3,
                  stats: [
                    ('Before', fmtBytes(srcSize)),
                    ('After', fmtBytes(outSize)),
                    ('Saved', '${savedPct.toStringAsFixed(1)}%'),
                  ],
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_alt, size: 18),
                  label: const Text('Save Compressed MP4'),
                ),
              ],
            ),
          ),
        if (_status != null)
          Text(_status!, style: TextStyle(fontSize: 12, color: p.primary)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 7. Video to GIF (Native frame extract + pure-Dart GIF89a LZW encoder)
// ---------------------------------------------------------------------------
class VideoToGifTool extends StatefulWidget {
  const VideoToGifTool({super.key});
  @override
  State<VideoToGifTool> createState() => _VideoToGifToolState();
}

class _VideoToGifToolState extends State<VideoToGifTool> {
  PickedMediaFile? _file;
  int _durationMs = 5000;
  double _startFrac = 0.0;
  double _endFrac = 0.5;
  int _fps = 8;
  int _width = 240;
  bool _dither = true;
  bool _loop = true;
  Uint8List? _gifBytes;
  int _frameCount = 0;
  bool _busy = false;
  String? _status;

  Future<void> _pick() async {
    try {
      final f = await MediaBridge.pickFile(mime: 'video/*');
      if (f == null) return;
      final meta = await MediaBridge.inspectMedia(f.path);
      final dur = ((meta['durationMs'] ?? 5000) as num).toInt().clamp(500, 3600000);
      setState(() {
        _file = f;
        _durationMs = dur;
        _startFrac = 0;
        _endFrac = (3500 / dur).clamp(0.1, 1.0);
        _gifBytes = null;
        _status = null;
      });
    } catch (e) {
      setState(() => _status = 'Error: $e');
    }
  }

  Future<Uint8List> _pngToRgba(Uint8List pngBytes, int targetW, int targetH) async {
    final codec = await ui.instantiateImageCodec(pngBytes, targetWidth: targetW, targetHeight: targetH);
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
    frame.image.dispose();
    codec.dispose();
    return data!.buffer.asUint8List();
  }

  Future<void> _convert() async {
    if (_file == null) return;
    setState(() {
      _busy = true;
      _gifBytes = null;
      _status = 'Extracting frames from video...';
    });
    try {
      final sMs = (_startFrac * _durationMs).round();
      final eMs = (_endFrac * _durationMs).round().clamp(sMs + 250, _durationMs);
      final ext = await MediaBridge.extractFramesForGif(
        path: _file!.path,
        startMs: sMs,
        endMs: eMs,
        fps: _fps,
        maxWidth: _width,
      );
      final paths = (ext['frames'] as List).cast<String>();
      final w = ((ext['width'] ?? _width) as num).toInt();
      final h = ((ext['height'] ?? _width) as num).toInt();
      final delayMs = ((ext['delayMs'] ?? 125) as num).toInt();
      if (paths.isEmpty) throw StateError('No frames could be extracted');

      setState(() => _status = 'Encoding ${paths.length} frames to GIF89a...');
      final rgbaFrames = <Uint8List>[];
      for (final path in paths) {
        final png = await MediaBridge.readFileBytes(path);
        rgbaFrames.add(await _pngToRgba(png, w, h));
      }
      final gif = GifEncoder.encode(
        width: w,
        height: h,
        rgbaFrames: rgbaFrames,
        delayMs: delayMs,
        dither: _dither,
        loopForever: _loop,
      );
      setState(() {
        _gifBytes = gif;
        _frameCount = rgbaFrames.length;
        _status = 'GIF ready: $w×$h · $_frameCount frames · ${fmtBytes(gif.length)}';
      });
    } catch (e) {
      setState(() => _status = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_gifBytes == null) return;
    final base = (_file?.name ?? 'clip').replaceAll(RegExp(r'\.[^.]+$'), '');
    final ok = await MediaBridge.saveBytes(bytes: _gifBytes!, suggestedName: '$base.gif', mime: 'image/gif');
    if (mounted) setState(() => _status = ok ? 'Saved $base.gif!' : 'Save cancelled');
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final sMs = (_startFrac * _durationMs).round();
    final eMs = (_endFrac * _durationMs).round();

    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Source Video',
          child: ElevatedButton.icon(
            onPressed: _busy ? null : _pick,
            icon: const Icon(Icons.gif_box_outlined, size: 18),
            label: Text(_file == null ? 'Pick Video File' : _file!.name),
          ),
        ),
        if (_file != null)
          CanonPanel(
            title: 'GIF Options',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Clip: ${fmtDurationMs(sMs)} → ${fmtDurationMs(eMs)} (${fmtDurationMs(eMs - sMs)})', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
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
                const SizedBox(height: 6),
                CanonSegmented<int>(
                  options: const [(5, '5 FPS'), (8, '8 FPS'), (10, '10 FPS'), (12, '12 FPS')],
                  selected: _fps,
                  onChanged: (v) => setState(() => _fps = v),
                ),
                const SizedBox(height: 8),
                CanonSegmented<int>(
                  options: const [(240, '240 px'), (320, '320 px'), (420, '420 px')],
                  selected: _width,
                  onChanged: (v) => setState(() => _width = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Bayer 4×4 dithering', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  value: _dither,
                  onChanged: (v) => setState(() => _dither = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Loop forever', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  value: _loop,
                  onChanged: (v) => setState(() => _loop = v),
                ),
                ElevatedButton.icon(
                  onPressed: _busy ? null : _convert,
                  icon: const Icon(Icons.animation, size: 18),
                  label: Text(_busy ? 'Encoding GIF...' : 'Create Animated GIF'),
                ),
              ],
            ),
          ),
        if (_gifBytes != null)
          CanonPanel(
            title: 'Animated GIF Preview',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  decoration: BoxDecoration(border: Border.all(color: p.borderStrong)),
                  child: Image.memory(_gifBytes!, fit: BoxFit.contain),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_alt, size: 18),
                  label: const Text('Save GIF'),
                ),
              ],
            ),
          ),
        if (_status != null)
          Text(_status!, style: TextStyle(fontSize: 12, color: p.primary)),
      ],
    );
  }
}
