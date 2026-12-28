import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/canon_theme.dart';
import '../utils/helpers.dart';
import '../utils/media_bridge.dart';
import '../widgets/canon_widgets.dart';

class _ImgAsset {
  _ImgAsset({
    required this.name,
    required this.bytes,
    required this.image,
    required this.rgba,
    required this.width,
    required this.height,
  });

  final String name;
  final Uint8List bytes;
  final ui.Image image;
  final Uint8List rgba;
  final int width;
  final int height;

  void dispose() => image.dispose();
}

Future<_ImgAsset?> _pickImg() async {
  final picked = await MediaBridge.pickFile(mime: 'image/*');
  if (picked == null || picked.path.isEmpty) return null;
  final bytes = await File(picked.path).readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  final img = frame.image;
  final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  codec.dispose();
  if (bd == null) {
    img.dispose();
    return null;
  }
  return _ImgAsset(
    name: picked.name,
    bytes: bytes,
    image: img,
    rgba: bd.buffer.asUint8List(),
    width: img.width,
    height: img.height,
  );
}

Future<ui.Image> _rgbaToImage(Uint8List rgba, int w, int h) async {
  final buf = await ui.ImmutableBuffer.fromUint8List(rgba);
  final desc = ui.ImageDescriptor.raw(buf, width: w, height: h, pixelFormat: ui.PixelFormat.rgba8888);
  final codec = await desc.instantiateCodec();
  final frame = await codec.getNextFrame();
  final img = frame.image;
  codec.dispose();
  desc.dispose();
  buf.dispose();
  return img;
}

Future<Uint8List?> _canvasToPng(int w, int h, void Function(Canvas, Size) draw) async {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()));
  draw(c, Size(w.toDouble(), h.toDouble()));
  final pic = rec.endRecording();
  final out = await pic.toImage(w, h);
  final data = await out.toByteData(format: ui.ImageByteFormat.png);
  out.dispose();
  pic.dispose();
  return data?.buffer.asUint8List();
}

String _detectMime(Uint8List b) {
  if (b.length >= 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) return 'image/png';
  if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return 'image/jpeg';
  if (b.length >= 6 && b[0] == 0x47 && b[1] == 0x49 && b[2] == 0x46) return 'image/gif';
  if (b.length >= 12 && b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x46) return 'image/webp';
  return 'application/octet-stream';
}

// ---------------------------------------------------------------------------
// 1. IMAGE ATLAS
// ---------------------------------------------------------------------------
class ImageAtlasTool extends StatefulWidget {
  const ImageAtlasTool({super.key});
  @override
  State<ImageAtlasTool> createState() => _ImageAtlasToolState();
}

class _ImageAtlasToolState extends State<ImageAtlasTool> {
  _ImgAsset? _img;

  @override
  void dispose() {
    _img?.dispose();
    super.dispose();
  }

  String _gcdRatio(int w, int h) {
    int gcd(int a, int b) => b == 0 ? a : gcd(b, a % b);
    final g = gcd(w, h);
    return '${w ~/ g}:${h ~/ g}';
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final img = _img;
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            final loaded = await _pickImg();
            if (loaded != null && mounted) {
              _img?.dispose();
              setState(() => _img = loaded);
            }
          },
          icon: const Icon(Icons.info_outline, size: 16),
          label: Text(img == null ? 'Pick Image to Inspect' : 'Change Image'),
        ),
        if (img != null) ...[
          const SizedBox(height: 12),
          Container(
            height: 200,
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
            child: Center(child: RawImage(image: img.image, fit: BoxFit.contain)),
          ),
          const SizedBox(height: 12),
          CanonSectionHead(title: 'Image Summary'),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('File: ${img.name}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5)),
                Text('MIME: ${_detectMime(img.bytes)}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5)),
                Text('Size: ${formatBytes(img.bytes.length)}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5)),
                Text('Dimensions: ${img.width} × ${img.height} px', style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5)),
                Text('Megapixels: ${((img.width * img.height) / 1e6).toStringAsFixed(2)} MP', style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5)),
                Text('Aspect Ratio: ${_gcdRatio(img.width, img.height)} (${(img.width / img.height).toStringAsFixed(2)})', style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 2. BASE64 IMAGE ENCODER
// ---------------------------------------------------------------------------
class Base64ImageEncoderTool extends StatefulWidget {
  const Base64ImageEncoderTool({super.key});
  @override
  State<Base64ImageEncoderTool> createState() => _Base64ImageEncoderToolState();
}

class _Base64ImageEncoderToolState extends State<Base64ImageEncoderTool> {
  String _output = '';
  bool _dataUri = true;

  Future<void> _pick() async {
    final f = await MediaBridge.pickFile(mime: 'image/*');
    if (f == null || f.path.isEmpty) return;
    final bytes = await File(f.path).readAsBytes();
    final b64 = base64Encode(bytes);
    final mime = _detectMime(bytes);
    if (mounted) {
      setState(() => _output = _dataUri ? 'data:$mime;base64,$b64' : b64);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Include data URI prefix'),
          value: _dataUri,
          onChanged: (v) => setState(() => _dataUri = v),
        ),
        ElevatedButton.icon(
          onPressed: _pick,
          icon: const Icon(Icons.data_array, size: 16),
          label: const Text('Pick Image & Encode'),
        ),
        if (_output.isNotEmpty) ...[
          const SizedBox(height: 12),
          CanonSectionHead(title: 'Base64 Output', trailing: '${_output.length} chars'),
          const SizedBox(height: 6),
          Container(
            height: 160,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
            child: SingleChildScrollView(
              child: SelectableText(
                _output.length > 2000 ? '${_output.substring(0, 2000)}…' : _output,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: () => copyWithToast(context, _output, 'Base64 copied'),
                icon: const Icon(Icons.copy, size: 16),
                label: const Text('Copy All'),
              ),
              OutlinedButton.icon(
                onPressed: () => MediaBridge.saveBytes(
                  bytes: Uint8List.fromList(utf8.encode(_output)),
                  suggestedName: 'image-base64.txt',
                  mime: 'text/plain',
                ),
                icon: const Icon(Icons.download, size: 16),
                label: const Text('Save .txt'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 3. ARTWORK ENHANCER (Grain / Noise Overlay)
// ---------------------------------------------------------------------------
class ArtworkEnhancerTool extends StatefulWidget {
  const ArtworkEnhancerTool({super.key});
  @override
  State<ArtworkEnhancerTool> createState() => _ArtworkEnhancerToolState();
}

class _ArtworkEnhancerToolState extends State<ArtworkEnhancerTool> {
  _ImgAsset? _img;
  double _amount = 22;
  bool _mono = false;
  bool _busy = false;

  @override
  void dispose() {
    _img?.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    final img = _img;
    if (img == null) return;
    setState(() => _busy = true);
    try {
      final out = Uint8List.fromList(img.rgba);
      final rng = Random();
      final amp = _amount.round();
      for (var i = 0; i < out.length; i += 4) {
        if (out[i + 3] == 0) continue;
        if (_mono) {
          final n = rng.nextInt(amp * 2 + 1) - amp;
          out[i] = (out[i] + n).clamp(0, 255);
          out[i + 1] = (out[i + 1] + n).clamp(0, 255);
          out[i + 2] = (out[i + 2] + n).clamp(0, 255);
        } else {
          out[i] = (out[i] + rng.nextInt(amp * 2 + 1) - amp).clamp(0, 255);
          out[i + 1] = (out[i + 1] + rng.nextInt(amp * 2 + 1) - amp).clamp(0, 255);
          out[i + 2] = (out[i + 2] + rng.nextInt(amp * 2 + 1) - amp).clamp(0, 255);
        }
      }
      final noisy = await _rgbaToImage(out, img.width, img.height);
      final png = await _canvasToPng(img.width, img.height, (c, _) => c.drawImage(noisy, Offset.zero, Paint()));
      noisy.dispose();
      if (png != null) {
        await MediaBridge.saveBytes(bytes: png, suggestedName: 'grain-${img.name}.png', mime: 'image/png');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            final loaded = await _pickImg();
            if (loaded != null && mounted) {
              _img?.dispose();
              setState(() => _img = loaded);
            }
          },
          icon: const Icon(Icons.auto_fix_high, size: 16),
          label: Text(_img == null ? 'Pick Artwork' : 'Change Image'),
        ),
        const SizedBox(height: 12),
        Text('Noise intensity: ${_amount.round()}', style: TextStyle(color: p.mutedFg)),
        Slider(value: _amount, min: 4, max: 64, onChanged: (v) => setState(() => _amount = v)),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Monochrome film grain'),
          value: _mono,
          onChanged: (v) => setState(() => _mono = v),
        ),
        if (_img != null) ...[
          const SizedBox(height: 10),
          ElevatedButton.icon(
            onPressed: _busy ? null : _export,
            icon: const Icon(Icons.download, size: 16),
            label: Text(_busy ? 'Applying...' : 'Export Enhanced PNG'),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 4. IMAGE CLIPPER (Auto-trim Transparent Edges)
// ---------------------------------------------------------------------------
class ImageClipperTool extends StatefulWidget {
  const ImageClipperTool({super.key});
  @override
  State<ImageClipperTool> createState() => _ImageClipperToolState();
}

class _ImageClipperToolState extends State<ImageClipperTool> {
  _ImgAsset? _img;
  int _alphaThreshold = 10;
  String? _status;

  @override
  void dispose() {
    _img?.dispose();
    super.dispose();
  }

  Future<void> _trimAndSave() async {
    final img = _img;
    if (img == null) return;
    int minX = img.width, minY = img.height, maxX = -1, maxY = -1;
    for (var y = 0; y < img.height; y++) {
      for (var x = 0; x < img.width; x++) {
        if (img.rgba[(y * img.width + x) * 4 + 3] > _alphaThreshold) {
          if (x < minX) minX = x;
          if (y < minY) minY = y;
          if (x > maxX) maxX = x;
          if (y > maxY) maxY = y;
        }
      }
    }
    if (maxX < minX || maxY < minY) {
      setState(() => _status = 'Image is completely transparent.');
      return;
    }
    final cw = maxX - minX + 1;
    final ch = maxY - minY + 1;
    final png = await _canvasToPng(cw, ch, (c, _) {
      c.drawImageRect(
        img.image,
        Rect.fromLTWH(minX.toDouble(), minY.toDouble(), cw.toDouble(), ch.toDouble()),
        Rect.fromLTWH(0, 0, cw.toDouble(), ch.toDouble()),
        Paint(),
      );
    });
    if (png != null) {
      final ok = await MediaBridge.saveBytes(bytes: png, suggestedName: 'trimmed-${img.name}.png', mime: 'image/png');
      if (mounted) {
        setState(() => _status = ok ? 'Trimmed ${img.width}×${img.height} → $cw×$ch px' : 'Save cancelled');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            final loaded = await _pickImg();
            if (loaded != null && mounted) {
              _img?.dispose();
              setState(() {
                _img = loaded;
                _status = null;
              });
            }
          },
          icon: const Icon(Icons.content_cut, size: 16),
          label: Text(_img == null ? 'Pick PNG to Trim' : 'Change Image'),
        ),
        const SizedBox(height: 12),
        Text('Alpha threshold: $_alphaThreshold', style: TextStyle(color: p.mutedFg)),
        Slider(value: _alphaThreshold.toDouble(), min: 0, max: 120, onChanged: (v) => setState(() => _alphaThreshold = v.round())),
        if (_img != null)
          ElevatedButton.icon(
            onPressed: _trimAndSave,
            icon: const Icon(Icons.download, size: 16),
            label: const Text('Trim & Save PNG'),
          ),
        if (_status != null) ...[
          const SizedBox(height: 10),
          Text(_status!, style: TextStyle(color: p.success)),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 5. IMAGE DITHERER (Floyd-Steinberg 1-bit / Quantized)
// ---------------------------------------------------------------------------
class ImageDithererTool extends StatefulWidget {
  const ImageDithererTool({super.key});
  @override
  State<ImageDithererTool> createState() => _ImageDithererToolState();
}

class _ImageDithererToolState extends State<ImageDithererTool> {
  _ImgAsset? _img;
  int _levels = 2; // 2 = B&W, 4 = retro, 8 = subtle
  bool _busy = false;

  @override
  void dispose() {
    _img?.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    final img = _img;
    if (img == null) return;
    setState(() => _busy = true);
    try {
      final w = img.width, h = img.height;
      final lum = Float32List(w * h);
      for (var i = 0; i < w * h; i++) {
        lum[i] = 0.299 * img.rgba[i * 4] + 0.587 * img.rgba[i * 4 + 1] + 0.114 * img.rgba[i * 4 + 2];
      }
      final step = 255.0 / (_levels - 1);
      final out = Uint8List(w * h * 4);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final idx = y * w + x;
          final oldVal = lum[idx];
          final newVal = (oldVal / step).round() * step;
          final err = oldVal - newVal;
          final v = newVal.clamp(0, 255).round();
          out[idx * 4] = v;
          out[idx * 4 + 1] = v;
          out[idx * 4 + 2] = v;
          out[idx * 4 + 3] = img.rgba[idx * 4 + 3];
          if (x + 1 < w) lum[idx + 1] += err * 7 / 16;
          if (y + 1 < h) {
            if (x > 0) lum[idx + w - 1] += err * 3 / 16;
            lum[idx + w] += err * 5 / 16;
            if (x + 1 < w) lum[idx + w + 1] += err * 1 / 16;
          }
        }
      }
      final dith = await _rgbaToImage(out, w, h);
      final png = await _canvasToPng(w, h, (c, _) => c.drawImage(dith, Offset.zero, Paint()));
      dith.dispose();
      if (png != null) {
        await MediaBridge.saveBytes(bytes: png, suggestedName: 'dithered-${img.name}.png', mime: 'image/png');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            final loaded = await _pickImg();
            if (loaded != null && mounted) {
              _img?.dispose();
              setState(() => _img = loaded);
            }
          },
          icon: const Icon(Icons.grid_on, size: 16),
          label: Text(_img == null ? 'Pick Image' : 'Change Image'),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final lvl in const [2, 4, 8])
              ChoiceChip(label: Text('$lvl tones'), selected: _levels == lvl, onSelected: (_) => setState(() => _levels = lvl)),
          ],
        ),
        if (_img != null) ...[
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _busy ? null : _export,
            icon: const Icon(Icons.download, size: 16),
            label: Text(_busy ? 'Dithering...' : 'Export Dithered PNG'),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 6. IMAGE MASKER (Shape Cutouts)
// ---------------------------------------------------------------------------
class ImageMaskerTool extends StatefulWidget {
  const ImageMaskerTool({super.key});
  @override
  State<ImageMaskerTool> createState() => _ImageMaskerToolState();
}

class _ImageMaskerToolState extends State<ImageMaskerTool> {
  _ImgAsset? _img;
  String _shape = 'circle';

  @override
  void dispose() {
    _img?.dispose();
    super.dispose();
  }

  Path _maskPath(Size sz) {
    final s = min(sz.width, sz.height);
    final cx = sz.width / 2, cy = sz.height / 2;
    final r = s / 2;
    final rect = Rect.fromCenter(center: Offset(cx, cy), width: s, height: s);
    return switch (_shape) {
      'rounded' => Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(s * 0.2))),
      'diamond' => Path()
        ..moveTo(cx, cy - r)
        ..lineTo(cx + r, cy)
        ..lineTo(cx, cy + r)
        ..lineTo(cx - r, cy)
        ..close(),
      'hex' => Path()
        ..addPolygon(List.generate(6, (i) {
          final a = (pi / 3) * i - pi / 6;
          return Offset(cx + r * cos(a), cy + r * sin(a));
        }), true),
      'star' => Path()
        ..addPolygon(List.generate(10, (i) {
          final rad = i.isEven ? r : r * 0.45;
          final a = (pi / 5) * i - pi / 2;
          return Offset(cx + rad * cos(a), cy + rad * sin(a));
        }), true),
      _ => Path()..addOval(rect),
    };
  }

  Future<void> _export() async {
    final img = _img;
    if (img == null) return;
    final s = min(img.width, img.height);
    final png = await _canvasToPng(s, s, (canvas, sz) {
      canvas.clipPath(_maskPath(sz));
      final sx = (img.width - s) / 2;
      final sy = (img.height - s) / 2;
      canvas.drawImageRect(
        img.image,
        Rect.fromLTWH(sx, sy, s.toDouble(), s.toDouble()),
        Offset.zero & sz,
        Paint()..filterQuality = FilterQuality.high,
      );
    });
    if (png != null) {
      await MediaBridge.saveBytes(bytes: png, suggestedName: 'masked-$_shape.png', mime: 'image/png');
    }
  }

  @override
  Widget build(BuildContext context) {
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            final loaded = await _pickImg();
            if (loaded != null && mounted) {
              _img?.dispose();
              setState(() => _img = loaded);
            }
          },
          icon: const Icon(Icons.filter_b_and_w, size: 16),
          label: Text(_img == null ? 'Pick Image' : 'Change Image'),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final sh in const ['circle', 'rounded', 'diamond', 'hex', 'star'])
              ChoiceChip(label: Text(sh), selected: _shape == sh, onSelected: (_) => setState(() => _shape = sh)),
          ],
        ),
        if (_img != null) ...[
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _export,
            icon: const Icon(Icons.download, size: 16),
            label: const Text('Export Masked PNG'),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 7. IMAGE SPLITTER (Grid Tiles)
// ---------------------------------------------------------------------------
class ImageSplitterTool extends StatefulWidget {
  const ImageSplitterTool({super.key});
  @override
  State<ImageSplitterTool> createState() => _ImageSplitterToolState();
}

class _ImageSplitterToolState extends State<ImageSplitterTool> {
  _ImgAsset? _img;
  int _cols = 2;
  int _rows = 2;
  String? _status;

  @override
  void dispose() {
    _img?.dispose();
    super.dispose();
  }

  Future<void> _exportTiles() async {
    final img = _img;
    if (img == null) return;
    final tw = img.width ~/ _cols;
    final th = img.height ~/ _rows;
    var saved = 0;
    for (var r = 0; r < _rows; r++) {
      for (var c = 0; c < _cols; c++) {
        final png = await _canvasToPng(tw, th, (canvas, _) {
          canvas.drawImageRect(
            img.image,
            Rect.fromLTWH((c * tw).toDouble(), (r * th).toDouble(), tw.toDouble(), th.toDouble()),
            Rect.fromLTWH(0, 0, tw.toDouble(), th.toDouble()),
            Paint(),
          );
        });
        if (png != null) {
          final ok = await MediaBridge.saveBytes(bytes: png, suggestedName: 'tile-${r + 1}x${c + 1}.png', mime: 'image/png');
          if (ok) saved++;
        }
      }
    }
    if (mounted) setState(() => _status = 'Saved $saved / ${_cols * _rows} tiles.');
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            final loaded = await _pickImg();
            if (loaded != null && mounted) {
              _img?.dispose();
              setState(() => _img = loaded);
            }
          },
          icon: const Icon(Icons.grid_view, size: 16),
          label: Text(_img == null ? 'Pick Image' : 'Change Image'),
        ),
        const SizedBox(height: 12),
        Text('Columns: $_cols', style: TextStyle(color: p.mutedFg)),
        Slider(value: _cols.toDouble(), min: 1, max: 6, divisions: 5, onChanged: (v) => setState(() => _cols = v.round())),
        Text('Rows: $_rows', style: TextStyle(color: p.mutedFg)),
        Slider(value: _rows.toDouble(), min: 1, max: 6, divisions: 5, onChanged: (v) => setState(() => _rows = v.round())),
        if (_img != null)
          ElevatedButton.icon(
            onPressed: _exportTiles,
            icon: const Icon(Icons.download, size: 16),
            label: Text('Export ${_cols * _rows} Tiles'),
          ),
        if (_status != null) ...[
          const SizedBox(height: 10),
          Text(_status!, style: TextStyle(color: p.success)),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 8. IMAGE STITCHER (Combine Horizontal / Vertical)
// ---------------------------------------------------------------------------
class ImageStitcherTool extends StatefulWidget {
  const ImageStitcherTool({super.key});
  @override
  State<ImageStitcherTool> createState() => _ImageStitcherToolState();
}

class _ImageStitcherToolState extends State<ImageStitcherTool> {
  final List<_ImgAsset> _imgs = [];
  bool _horizontal = true;
  double _gap = 12;

  @override
  void dispose() {
    for (final i in _imgs) {
      i.dispose();
    }
    super.dispose();
  }

  Future<void> _export() async {
    if (_imgs.length < 2) return;
    final g = _gap.round();
    final outW = _horizontal
        ? _imgs.fold<int>(0, (s, i) => s + i.width) + g * (_imgs.length - 1)
        : _imgs.map((i) => i.width).reduce(max);
    final outH = _horizontal
        ? _imgs.map((i) => i.height).reduce(max)
        : _imgs.fold<int>(0, (s, i) => s + i.height) + g * (_imgs.length - 1);
    final png = await _canvasToPng(outW, outH, (canvas, sz) {
      canvas.drawRect(Offset.zero & sz, Paint()..color = const Color(0xFFFFFDF7));
      var pos = 0.0;
      for (final i in _imgs) {
        if (_horizontal) {
          canvas.drawImage(i.image, Offset(pos, (outH - i.height) / 2), Paint());
          pos += i.width + g;
        } else {
          canvas.drawImage(i.image, Offset((outW - i.width) / 2, pos), Paint());
          pos += i.height + g;
        }
      }
    });
    if (png != null) {
      await MediaBridge.saveBytes(bytes: png, suggestedName: 'stitched.png', mime: 'image/png');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        Wrap(
          spacing: 8,
          children: [
            ElevatedButton.icon(
              onPressed: () async {
                final loaded = await _pickImg();
                if (loaded != null && mounted) setState(() => _imgs.add(loaded));
              },
              icon: const Icon(Icons.add_photo_alternate_outlined, size: 16),
              label: const Text('Add Image'),
            ),
            if (_imgs.isNotEmpty)
              OutlinedButton.icon(
                onPressed: () {
                  for (final i in _imgs) {
                    i.dispose();
                  }
                  setState(() => _imgs.clear());
                },
                icon: const Icon(Icons.clear, size: 16),
                label: const Text('Clear'),
              ),
          ],
        ),
        const SizedBox(height: 10),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Stitch horizontally (side-by-side)'),
          value: _horizontal,
          onChanged: (v) => setState(() => _horizontal = v),
        ),
        Text('Gap: ${_gap.round()} px', style: TextStyle(color: p.mutedFg)),
        Slider(value: _gap, min: 0, max: 64, onChanged: (v) => setState(() => _gap = v)),
        if (_imgs.isNotEmpty)
          Text('${_imgs.length} images queued: ${_imgs.map((e) => e.name).join(", ")}', style: TextStyle(fontSize: 12, color: p.mutedFg)),
        const SizedBox(height: 12),
        if (_imgs.length >= 2)
          ElevatedButton.icon(
            onPressed: _export,
            icon: const Icon(Icons.download, size: 16),
            label: const Text('Stitch & Save PNG'),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 9. FAVICON GENERATOR
// ---------------------------------------------------------------------------
class FaviconGennyTool extends StatefulWidget {
  const FaviconGennyTool({super.key});
  @override
  State<FaviconGennyTool> createState() => _FaviconGennyToolState();
}

class _FaviconGennyToolState extends State<FaviconGennyTool> {
  _ImgAsset? _img;
  final Set<int> _sizes = {16, 32, 48, 180, 192, 512};
  String? _status;

  @override
  void dispose() {
    _img?.dispose();
    super.dispose();
  }

  Future<void> _exportAll() async {
    final img = _img;
    if (img == null) return;
    final side = min(img.width, img.height);
    final sx = (img.width - side) / 2;
    final sy = (img.height - side) / 2;
    var saved = 0;
    for (final sz in _sizes.toList()..sort()) {
      final png = await _canvasToPng(sz, sz, (canvas, _) {
        canvas.drawImageRect(
          img.image,
          Rect.fromLTWH(sx, sy, side.toDouble(), side.toDouble()),
          Rect.fromLTWH(0, 0, sz.toDouble(), sz.toDouble()),
          Paint()..filterQuality = FilterQuality.high,
        );
      });
      if (png != null) {
        final ok = await MediaBridge.saveBytes(bytes: png, suggestedName: 'favicon-${sz}x$sz.png', mime: 'image/png');
        if (ok) saved++;
      }
    }
    if (mounted) setState(() => _status = 'Saved $saved / ${_sizes.length} favicon PNGs.');
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            final loaded = await _pickImg();
            if (loaded != null && mounted) {
              _img?.dispose();
              setState(() => _img = loaded);
            }
          },
          icon: const Icon(Icons.star_outline, size: 16),
          label: Text(_img == null ? 'Pick Logo / Square Image' : 'Change Image'),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final sz in const [16, 32, 48, 64, 180, 192, 512])
              FilterChip(
                label: Text('${sz}×$sz'),
                selected: _sizes.contains(sz),
                onSelected: (v) => setState(() => v ? _sizes.add(sz) : _sizes.remove(sz)),
              ),
          ],
        ),
        if (_img != null && _sizes.isNotEmpty) ...[
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _exportAll,
            icon: const Icon(Icons.download, size: 16),
            label: Text('Export ${_sizes.length} Favicon PNGs'),
          ),
        ],
        if (_status != null) ...[
          const SizedBox(height: 10),
          Text(_status!, style: TextStyle(color: p.success)),
        ],
      ],
    );
  }
}
