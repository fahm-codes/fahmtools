import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/canon_theme.dart';
import '../utils/helpers.dart';
import '../utils/media_bridge.dart';
import '../widgets/canon_widgets.dart';

class _ImgB {
  _ImgB({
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

Future<_ImgB?> _pickImgB() async {
  final picked = await MediaBridge.pickFile(mime: 'image/*');
  if (picked == null || picked.path.isEmpty) return null;
  final bytes = await File(picked.path).readAsBytes();
  return _decodeImgB(picked.name, bytes);
}

Future<_ImgB?> _decodeImgB(String name, Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  final img = frame.image;
  final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  codec.dispose();
  if (bd == null) {
    img.dispose();
    return null;
  }
  return _ImgB(
    name: name,
    bytes: bytes,
    image: img,
    rgba: bd.buffer.asUint8List(),
    width: img.width,
    height: img.height,
  );
}

Future<ui.Image> _rgbaToImg(Uint8List rgba, int w, int h) async {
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

Future<Uint8List?> _toPng(int w, int h, void Function(Canvas, Size) draw) async {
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

// 24-bit uncompressed BMP encoder (pure Dart)
Uint8List _encodeBmp(Uint8List rgba, int w, int h) {
  final rowStride = ((w * 3 + 3) ~/ 4) * 4;
  final imgSize = rowStride * h;
  final fileSize = 54 + imgSize;
  final out = Uint8List(fileSize);
  final bd = ByteData.sublistView(out);
  out[0] = 0x42; // 'B'
  out[1] = 0x4D; // 'M'
  bd.setUint32(2, fileSize, Endian.little);
  bd.setUint32(10, 54, Endian.little);
  bd.setUint32(14, 40, Endian.little);
  bd.setInt32(18, w, Endian.little);
  bd.setInt32(22, h, Endian.little);
  bd.setUint16(26, 1, Endian.little);
  bd.setUint16(28, 24, Endian.little);
  bd.setUint32(34, imgSize, Endian.little);
  for (var y = 0; y < h; y++) {
    final srcY = h - 1 - y;
    final rowOff = 54 + y * rowStride;
    for (var x = 0; x < w; x++) {
      final si = (srcY * w + x) * 4;
      final di = rowOff + x * 3;
      out[di] = rgba[si + 2]; // B
      out[di + 1] = rgba[si + 1]; // G
      out[di + 2] = rgba[si]; // R
    }
  }
  return out;
}

// ---------------------------------------------------------------------------
// 1. IMAGE DIFF
// ---------------------------------------------------------------------------
class ImageDiffTool extends StatefulWidget {
  const ImageDiffTool({super.key});
  @override
  State<ImageDiffTool> createState() => _ImageDiffToolState();
}

class _ImageDiffToolState extends State<ImageDiffTool> {
  _ImgB? _a;
  _ImgB? _b;
  double _threshold = 24;
  double? _pctChanged;
  bool _busy = false;

  @override
  void dispose() {
    _a?.dispose();
    _b?.dispose();
    super.dispose();
  }

  Future<void> _compareAndExport() async {
    final a = _a, b = _b;
    if (a == null || b == null) return;
    setState(() => _busy = true);
    try {
      final w = min(a.width, b.width);
      final h = min(a.height, b.height);
      final out = Uint8List(w * h * 4);
      var changed = 0;
      final thr = _threshold.round();
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final ia = (y * a.width + x) * 4;
          final ib = (y * b.width + x) * 4;
          final di = (y * w + x) * 4;
          final diff = (a.rgba[ia] - b.rgba[ib]).abs() +
              (a.rgba[ia + 1] - b.rgba[ib + 1]).abs() +
              (a.rgba[ia + 2] - b.rgba[ib + 2]).abs();
          if (diff > thr * 3) {
            changed++;
            out[di] = 229;
            out[di + 1] = 57;
            out[di + 2] = 53;
            out[di + 3] = 255;
          } else {
            final g = ((a.rgba[ia] + a.rgba[ia + 1] + a.rgba[ia + 2]) ~/ 3);
            out[di] = g;
            out[di + 1] = g;
            out[di + 2] = g;
            out[di + 3] = 120;
          }
        }
      }
      final diffImg = await _rgbaToImg(out, w, h);
      final png = await _toPng(w, h, (c, _) => c.drawImage(diffImg, Offset.zero, Paint()));
      diffImg.dispose();
      if (mounted) setState(() => _pctChanged = (changed / max(1, w * h)) * 100);
      if (png != null) {
        await MediaBridge.saveBytes(bytes: png, suggestedName: 'image-diff.png', mime: 'image/png');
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
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ElevatedButton.icon(
              onPressed: () async {
                final l = await _pickImgB();
                if (l != null && mounted) {
                  _a?.dispose();
                  setState(() => _a = l);
                }
              },
              icon: const Icon(Icons.image_outlined, size: 16),
              label: Text(_a == null ? 'Pick Image A' : 'A: ${_a!.name}'),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                final l = await _pickImgB();
                if (l != null && mounted) {
                  _b?.dispose();
                  setState(() => _b = l);
                }
              },
              icon: const Icon(Icons.image_outlined, size: 16),
              label: Text(_b == null ? 'Pick Image B' : 'B: ${_b!.name}'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text('Sensitivity threshold: ${_threshold.round()}', style: TextStyle(color: p.mutedFg)),
        Slider(value: _threshold, min: 4, max: 100, onChanged: (v) => setState(() => _threshold = v)),
        if (_a != null && _b != null)
          ElevatedButton.icon(
            onPressed: _busy ? null : _compareAndExport,
            icon: const Icon(Icons.compare, size: 16),
            label: Text(_busy ? 'Comparing...' : 'Compute Diff & Save PNG'),
          ),
        if (_pctChanged != null) ...[
          const SizedBox(height: 10),
          Text('${_pctChanged!.toStringAsFixed(2)}% of pixels changed.', style: TextStyle(color: p.primary, fontWeight: FontWeight.w700)),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 2. METADATA STRIPPER (Zero EXIF/GPS via clean canvas re-encode)
// ---------------------------------------------------------------------------
class MetadataStripperTool extends StatefulWidget {
  const MetadataStripperTool({super.key});
  @override
  State<MetadataStripperTool> createState() => _MetadataStripperToolState();
}

class _MetadataStripperToolState extends State<MetadataStripperTool> {
  _ImgB? _img;
  String? _status;

  @override
  void dispose() {
    _img?.dispose();
    super.dispose();
  }

  Future<void> _stripAndSave() async {
    final img = _img;
    if (img == null) return;
    final png = await _toPng(img.width, img.height, (c, _) => c.drawImage(img.image, Offset.zero, Paint()));
    if (png != null) {
      final ok = await MediaBridge.saveBytes(bytes: png, suggestedName: 'clean-${img.name}.png', mime: 'image/png');
      if (mounted) {
        setState(() => _status = ok
            ? 'Stripped all EXIF/GPS/XMP metadata (${formatBytes(img.bytes.length)} → ${formatBytes(png.length)})'
            : 'Save cancelled');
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
            final l = await _pickImgB();
            if (l != null && mounted) {
              _img?.dispose();
              setState(() {
                _img = l;
                _status = null;
              });
            }
          },
          icon: const Icon(Icons.security_outlined, size: 16),
          label: Text(_img == null ? 'Pick Image' : '${_img!.name} (${formatBytes(_img!.bytes.length)})'),
        ),
        if (_img != null) ...[
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _stripAndSave,
            icon: const Icon(Icons.cleaning_services_outlined, size: 16),
            label: const Text('Strip Metadata & Save Clean PNG'),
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

// ---------------------------------------------------------------------------
// 3. IMAGE COMPRESSOR (Resize + optional quantization)
// ---------------------------------------------------------------------------
class ImageCompressorTool extends StatefulWidget {
  const ImageCompressorTool({super.key});
  @override
  State<ImageCompressorTool> createState() => _ImageCompressorToolState();
}

class _ImageCompressorToolState extends State<ImageCompressorTool> {
  _ImgB? _img;
  double _scalePct = 60;
  int _posterize = 0; // 0 = off, else levels per channel
  String? _status;

  @override
  void dispose() {
    _img?.dispose();
    super.dispose();
  }

  Future<void> _compress() async {
    final img = _img;
    if (img == null) return;
    final tw = max(1, (img.width * _scalePct / 100).round());
    final th = max(1, (img.height * _scalePct / 100).round());
    ui.Image src = img.image;
    ui.Image? temp;
    if (_posterize > 1) {
      final out = Uint8List.fromList(img.rgba);
      final step = 255.0 / (_posterize - 1);
      for (var i = 0; i < out.length; i += 4) {
        out[i] = ((out[i] / step).round() * step).clamp(0, 255).round();
        out[i + 1] = ((out[i + 1] / step).round() * step).clamp(0, 255).round();
        out[i + 2] = ((out[i + 2] / step).round() * step).clamp(0, 255).round();
      }
      temp = await _rgbaToImg(out, img.width, img.height);
      src = temp;
    }
    final png = await _toPng(tw, th, (c, sz) {
      c.drawImageRect(
        src,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        Offset.zero & sz,
        Paint()..filterQuality = FilterQuality.medium,
      );
    });
    temp?.dispose();
    if (png != null) {
      final ok = await MediaBridge.saveBytes(bytes: png, suggestedName: 'compressed-${img.name}.png', mime: 'image/png');
      if (mounted) {
        setState(() => _status = ok
            ? 'Saved $tw×$th (${formatBytes(img.bytes.length)} → ${formatBytes(png.length)})'
            : 'Save cancelled');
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
            final l = await _pickImgB();
            if (l != null && mounted) {
              _img?.dispose();
              setState(() => _img = l);
            }
          },
          icon: const Icon(Icons.compress, size: 16),
          label: Text(_img == null ? 'Pick Image' : '${_img!.name} (${_img!.width}×${_img!.height})'),
        ),
        const SizedBox(height: 12),
        Text('Resize scale: ${_scalePct.round()}%', style: TextStyle(color: p.mutedFg)),
        Slider(value: _scalePct, min: 10, max: 100, onChanged: (v) => setState(() => _scalePct = v)),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(label: const Text('Full colour'), selected: _posterize == 0, onSelected: (_) => setState(() => _posterize = 0)),
            ChoiceChip(label: const Text('16 levels'), selected: _posterize == 16, onSelected: (_) => setState(() => _posterize = 16)),
            ChoiceChip(label: const Text('8 levels'), selected: _posterize == 8, onSelected: (_) => setState(() => _posterize = 8)),
          ],
        ),
        if (_img != null) ...[
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _compress,
            icon: const Icon(Icons.download, size: 16),
            label: const Text('Compress & Save PNG'),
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

// ---------------------------------------------------------------------------
// 4. IMAGE CONVERTER (PNG / BMP / PPM)
// ---------------------------------------------------------------------------
class ImageConverterTool extends StatefulWidget {
  const ImageConverterTool({super.key});
  @override
  State<ImageConverterTool> createState() => _ImageConverterToolState();
}

class _ImageConverterToolState extends State<ImageConverterTool> {
  _ImgB? _img;
  String _format = 'png';
  String? _status;

  @override
  void dispose() {
    _img?.dispose();
    super.dispose();
  }

  Future<void> _convert() async {
    final img = _img;
    if (img == null) return;
    Uint8List? out;
    var mime = 'image/png';
    if (_format == 'png') {
      out = await _toPng(img.width, img.height, (c, _) => c.drawImage(img.image, Offset.zero, Paint()));
    } else if (_format == 'bmp') {
      out = _encodeBmp(img.rgba, img.width, img.height);
      mime = 'image/bmp';
    } else if (_format == 'ppm') {
      final header = ascii.encode('P6\n${img.width} ${img.height}\n255\n');
      final rgb = Uint8List(img.width * img.height * 3);
      for (var i = 0; i < img.width * img.height; i++) {
        rgb[i * 3] = img.rgba[i * 4];
        rgb[i * 3 + 1] = img.rgba[i * 4 + 1];
        rgb[i * 3 + 2] = img.rgba[i * 4 + 2];
      }
      out = (BytesBuilder()
            ..add(header)
            ..add(rgb))
          .toBytes();
      mime = 'image/x-portable-pixmap';
    }
    if (out != null) {
      final ok = await MediaBridge.saveBytes(bytes: out, suggestedName: 'converted.$_format', mime: mime);
      if (mounted) setState(() => _status = ok ? 'Saved converted.$_format (${formatBytes(out!.length)})' : 'Save cancelled');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            final l = await _pickImgB();
            if (l != null && mounted) {
              _img?.dispose();
              setState(() => _img = l);
            }
          },
          icon: const Icon(Icons.cached, size: 16),
          label: Text(_img == null ? 'Pick Image' : 'Change Image'),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final fmt in const ['png', 'bmp', 'ppm'])
              ChoiceChip(label: Text(fmt.toUpperCase()), selected: _format == fmt, onSelected: (_) => setState(() => _format = fmt)),
          ],
        ),
        if (_img != null) ...[
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _convert,
            icon: const Icon(Icons.download, size: 16),
            label: Text('Convert & Save .$_format'),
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

// ---------------------------------------------------------------------------
// 5. IMAGE DE-SKEWER (Fine Rotation & Straighten)
// ---------------------------------------------------------------------------
class ImageDeskewerTool extends StatefulWidget {
  const ImageDeskewerTool({super.key});
  @override
  State<ImageDeskewerTool> createState() => _ImageDeskewerToolState();
}

class _ImageDeskewerToolState extends State<ImageDeskewerTool> {
  _ImgB? _img;
  double _angleDeg = 0;

  @override
  void dispose() {
    _img?.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    final img = _img;
    if (img == null) return;
    final rad = _angleDeg * pi / 180;
    final cosA = cos(rad).abs();
    final sinA = sin(rad).abs();
    final nw = (img.width * cosA + img.height * sinA).ceil();
    final nh = (img.width * sinA + img.height * cosA).ceil();
    final png = await _toPng(nw, nh, (c, sz) {
      c.drawRect(Offset.zero & sz, Paint()..color = const Color(0xFFFFFDF7));
      c.translate(nw / 2, nh / 2);
      c.rotate(rad);
      c.drawImage(img.image, Offset(-img.width / 2, -img.height / 2), Paint()..filterQuality = FilterQuality.high);
    });
    if (png != null) {
      await MediaBridge.saveBytes(bytes: png, suggestedName: 'deskewed-${img.name}.png', mime: 'image/png');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            final l = await _pickImgB();
            if (l != null && mounted) {
              _img?.dispose();
              setState(() => _img = l);
            }
          },
          icon: const Icon(Icons.crop_rotate, size: 16),
          label: Text(_img == null ? 'Pick Image' : 'Change Image'),
        ),
        const SizedBox(height: 12),
        Text('Angle: ${_angleDeg.toStringAsFixed(1)}°', style: TextStyle(color: p.mutedFg)),
        Slider(value: _angleDeg, min: -45, max: 45, onChanged: (v) => setState(() => _angleDeg = v)),
        Wrap(
          spacing: 8,
          children: [
            ActionChip(label: const Text('-90°'), onPressed: () => setState(() => _angleDeg -= 90)),
            ActionChip(label: const Text('Reset'), onPressed: () => setState(() => _angleDeg = 0)),
            ActionChip(label: const Text('+90°'), onPressed: () => setState(() => _angleDeg += 90)),
          ],
        ),
        if (_img != null) ...[
          const SizedBox(height: 14),
          Container(
            height: 200,
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
            child: Center(
              child: Transform.rotate(
                angle: _angleDeg * pi / 180,
                child: RawImage(image: _img!.image, fit: BoxFit.contain),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _export,
            icon: const Icon(Icons.download, size: 16),
            label: const Text('Export Straightened PNG'),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 6. IMAGE TRACER (Raster → SVG Vector Runs)
// ---------------------------------------------------------------------------
class ImageTracerTool extends StatefulWidget {
  const ImageTracerTool({super.key});
  @override
  State<ImageTracerTool> createState() => _ImageTracerToolState();
}

class _ImageTracerToolState extends State<ImageTracerTool> {
  _ImgB? _img;
  double _threshold = 128;
  String _svg = '';

  @override
  void dispose() {
    _img?.dispose();
    super.dispose();
  }

  void _trace() {
    final img = _img;
    if (img == null) return;
    final step = max(1, (max(img.width, img.height) / 96).ceil());
    final buf = StringBuffer('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${img.width} ${img.height}">\n');
    for (var y = 0; y < img.height; y += step) {
      int? runStart;
      for (var x = 0; x < img.width; x += step) {
        final i = (y * img.width + x) * 4;
        final lum = 0.299 * img.rgba[i] + 0.587 * img.rgba[i + 1] + 0.114 * img.rgba[i + 2];
        final dark = img.rgba[i + 3] > 128 && lum < _threshold;
        if (dark && runStart == null) {
          runStart = x;
        } else if (!dark && runStart != null) {
          buf.writeln('  <rect x="$runStart" y="$y" width="${x - runStart}" height="$step" fill="#111"/>');
          runStart = null;
        }
      }
      if (runStart != null) {
        buf.writeln('  <rect x="$runStart" y="$y" width="${img.width - runStart}" height="$step" fill="#111"/>');
      }
    }
    buf.write('</svg>');
    setState(() => _svg = buf.toString());
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            final l = await _pickImgB();
            if (l != null && mounted) {
              _img?.dispose();
              setState(() => _img = l);
              _trace();
            }
          },
          icon: const Icon(Icons.polyline_outlined, size: 16),
          label: Text(_img == null ? 'Pick Image to Trace' : 'Change Image'),
        ),
        const SizedBox(height: 12),
        Text('Ink threshold: ${_threshold.round()}', style: TextStyle(color: p.mutedFg)),
        Slider(
          value: _threshold,
          min: 20,
          max: 240,
          onChanged: (v) {
            setState(() => _threshold = v);
            _trace();
          },
        ),
        if (_svg.isNotEmpty) ...[
          Text('Generated SVG: ${formatBytes(_svg.length)}', style: TextStyle(color: p.mutedFg, fontFamily: 'monospace')),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: () => copyWithToast(context, _svg, 'SVG copied'),
                icon: const Icon(Icons.copy, size: 16),
                label: const Text('Copy SVG'),
              ),
              OutlinedButton.icon(
                onPressed: () => MediaBridge.saveBytes(
                  bytes: Uint8List.fromList(utf8.encode(_svg)),
                  suggestedName: 'traced.svg',
                  mime: 'image/svg+xml',
                ),
                icon: const Icon(Icons.download, size: 16),
                label: const Text('Save .svg'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 7. BACKGROUND REMOVER (Local Corner/Color-Key Cutout)
// ---------------------------------------------------------------------------
class BackgroundRemoverTool extends StatefulWidget {
  const BackgroundRemoverTool({super.key});
  @override
  State<BackgroundRemoverTool> createState() => _BackgroundRemoverToolState();
}

class _BackgroundRemoverToolState extends State<BackgroundRemoverTool> {
  _ImgB? _img;
  double _tolerance = 42;
  String? _status;

  @override
  void dispose() {
    _img?.dispose();
    super.dispose();
  }

  Future<void> _removeAndSave() async {
    final img = _img;
    if (img == null) return;
    // Sample top-left corner as key background color
    final kr = img.rgba[0], kg = img.rgba[1], kb = img.rgba[2];
    final thrSq = _tolerance * _tolerance * 3;
    final out = Uint8List.fromList(img.rgba);
    var removed = 0;
    for (var i = 0; i < out.length; i += 4) {
      final dr = out[i] - kr;
      final dg = out[i + 1] - kg;
      final db = out[i + 2] - kb;
      if (dr * dr + dg * dg + db * db <= thrSq) {
        out[i + 3] = 0;
        removed++;
      }
    }
    final cut = await _rgbaToImg(out, img.width, img.height);
    final png = await _toPng(img.width, img.height, (c, _) => c.drawImage(cut, Offset.zero, Paint()));
    cut.dispose();
    if (png != null) {
      final ok = await MediaBridge.saveBytes(bytes: png, suggestedName: 'nobg-${img.name}.png', mime: 'image/png');
      final pct = (removed / max(1, img.width * img.height) * 100).toStringAsFixed(1);
      if (mounted) setState(() => _status = ok ? 'Removed $pct% background pixels & saved PNG.' : 'Save cancelled');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        CanonSectionHead(title: 'Background Remover', trailing: 'Local colour-key cutout'),
        const SizedBox(height: 8),
        Text(
          'Samples top-left corner colour and knocks out matching background pixels offline. (Full AI ML segmentation is live on web.)',
          style: TextStyle(fontSize: 12.5, color: p.mutedFg),
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: () async {
            final l = await _pickImgB();
            if (l != null && mounted) {
              _img?.dispose();
              setState(() => _img = l);
            }
          },
          icon: const Icon(Icons.layers_clear_outlined, size: 16),
          label: Text(_img == null ? 'Pick Image' : 'Change Image'),
        ),
        const SizedBox(height: 12),
        Text('Colour tolerance: ${_tolerance.round()}', style: TextStyle(color: p.mutedFg)),
        Slider(value: _tolerance, min: 8, max: 120, onChanged: (v) => setState(() => _tolerance = v)),
        if (_img != null)
          ElevatedButton.icon(
            onPressed: _removeAndSave,
            icon: const Icon(Icons.download, size: 16),
            label: const Text('Remove BG & Save PNG'),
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
// 8. PASTE IMAGE (Decode Base64 / Clipboard Data URI → Save PNG)
// ---------------------------------------------------------------------------
class PasteImageTool extends StatefulWidget {
  const PasteImageTool({super.key});
  @override
  State<PasteImageTool> createState() => _PasteImageToolState();
}

class _PasteImageToolState extends State<PasteImageTool> {
  final _ctrl = TextEditingController();
  _ImgB? _img;
  String? _err;

  @override
  void dispose() {
    _ctrl.dispose();
    _img?.dispose();
    super.dispose();
  }

  Future<void> _decodeText(String raw) async {
    try {
      final clean = raw.trim().replaceFirst(RegExp(r'^data:image/[^;]+;base64,'), '');
      final bytes = base64Decode(clean);
      final loaded = await _decodeImgB('pasted.png', bytes);
      if (loaded != null && mounted) {
        _img?.dispose();
        setState(() {
          _img = loaded;
          _err = null;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _err = 'Could not decode image Base64.');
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
                final data = await Clipboard.getData('text/plain');
                if (data?.text != null) {
                  _ctrl.text = data!.text!;
                  await _decodeText(data.text!);
                }
              },
              icon: const Icon(Icons.content_paste, size: 16),
              label: const Text('Paste Base64 from Clipboard'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final l = await _pickImgB();
                if (l != null && mounted) {
                  _img?.dispose();
                  setState(() {
                    _img = l;
                    _err = null;
                  });
                }
              },
              icon: const Icon(Icons.folder_open, size: 16),
              label: const Text('Pick File'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _ctrl,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Or paste data:image/png;base64,... here'),
          onChanged: _decodeText,
        ),
        if (_err != null) ...[
          const SizedBox(height: 8),
          Text(_err!, style: TextStyle(color: p.destructive)),
        ],
        if (_img != null) ...[
          const SizedBox(height: 12),
          Container(
            height: 200,
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
            child: Center(child: RawImage(image: _img!.image, fit: BoxFit.contain)),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () async {
              final png = await _toPng(_img!.width, _img!.height, (c, _) => c.drawImage(_img!.image, Offset.zero, Paint()));
              if (png != null) {
                await MediaBridge.saveBytes(bytes: png, suggestedName: 'pasted-image.png', mime: 'image/png');
              }
            },
            icon: const Icon(Icons.download, size: 16),
            label: const Text('Save PNG'),
          ),
        ],
      ],
    );
  }
}
