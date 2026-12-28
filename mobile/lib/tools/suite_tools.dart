import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/canon_theme.dart';
import '../utils/helpers.dart';
import '../utils/media_bridge.dart';
import '../widgets/canon_widgets.dart';

// ---------------------------------------------------------------------------
// 1. SUBSTRATA (Lightweight Native Image Studio: Brush + Text + Filters)
// ---------------------------------------------------------------------------
class _Stroke {
  _Stroke(this.color, this.width, this.points);
  final Color color;
  final double width;
  final List<Offset> points;
}

class _SubstrataPainter extends CustomPainter {
  _SubstrataPainter({
    required this.strokes,
    required this.label,
    required this.labelColor,
  });

  final List<_Stroke> strokes;
  final String label;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in strokes) {
      if (s.points.length < 2) continue;
      final p = Paint()
        ..color = s.color
        ..strokeWidth = s.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      final path = Path()..moveTo(s.points.first.dx, s.points.first.dy);
      for (var i = 1; i < s.points.length; i++) {
        path.lineTo(s.points[i].dx, s.points[i].dy);
      }
      canvas.drawPath(path, p);
    }
    if (label.trim().isNotEmpty) {
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(color: labelColor, fontSize: 22, fontWeight: FontWeight.w800),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(14, size.height - tp.height - 12));
    }
  }

  @override
  bool shouldRepaint(covariant _SubstrataPainter old) => true;
}

class SubstrataSuiteTool extends StatefulWidget {
  const SubstrataSuiteTool({super.key});
  @override
  State<SubstrataSuiteTool> createState() => _SubstrataSuiteToolState();
}

class _SubstrataSuiteToolState extends State<SubstrataSuiteTool> {
  ui.Image? _base;
  final List<_Stroke> _strokes = [];
  final _labelCtrl = TextEditingController();
  Color _brush = const Color(0xFFDF5A2B);
  double _width = 5;
  double _brightness = 0;
  String? _status;

  @override
  void dispose() {
    _base?.dispose();
    _labelCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickBase() async {
    final f = await MediaBridge.pickFile(mime: 'image/*');
    if (f == null || f.path.isEmpty) return;
    final bytes = await File(f.path).readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    codec.dispose();
    if (mounted) {
      _base?.dispose();
      setState(() {
        _base = frame.image;
        _strokes.clear();
        _status = null;
      });
    }
  }

  Future<void> _export(Size previewSize) async {
    final base = _base;
    final w = base?.width ?? 1080;
    final h = base?.height ?? 1080;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()));
    if (base != null) {
      final b = _brightness * 120;
      c.drawImage(
        base,
        Offset.zero,
        Paint()
          ..colorFilter = ColorFilter.matrix([
            1, 0, 0, 0, b,
            0, 1, 0, 0, b,
            0, 0, 1, 0, b,
            0, 0, 0, 1, 0,
          ]),
      );
    } else {
      c.drawRect(Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), Paint()..color = const Color(0xFFFFFDF7));
    }
    final sx = previewSize.width > 0 ? w / previewSize.width : 1.0;
    final sy = previewSize.height > 0 ? h / previewSize.height : 1.0;
    for (final s in _strokes) {
      if (s.points.length < 2) continue;
      final paint = Paint()
        ..color = s.color
        ..strokeWidth = s.width * ((sx + sy) / 2)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      final path = Path()..moveTo(s.points.first.dx * sx, s.points.first.dy * sy);
      for (var i = 1; i < s.points.length; i++) {
        path.lineTo(s.points[i].dx * sx, s.points[i].dy * sy);
      }
      c.drawPath(path, paint);
    }
    if (_labelCtrl.text.trim().isNotEmpty) {
      final tp = TextPainter(
        text: TextSpan(
          text: _labelCtrl.text,
          style: TextStyle(color: _brush, fontSize: 22 * sy, fontWeight: FontWeight.w800),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(c, Offset(14 * sx, h - tp.height - 12 * sy));
    }
    final pic = rec.endRecording();
    final out = await pic.toImage(w, h);
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    out.dispose();
    pic.dispose();
    if (png != null) {
      final ok = await MediaBridge.saveBytes(
        bytes: png.buffer.asUint8List(),
        suggestedName: 'substrata-export.png',
        mime: 'image/png',
      );
      if (mounted) setState(() => _status = ok ? 'Exported ${w}×$h PNG.' : 'Save cancelled');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    Size lastSize = const Size(320, 260);
    return CanonToolScroll(
      children: [
        CanonSectionHead(title: 'Substrata Image Studio', trailing: 'Layers · Brush · Text'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ElevatedButton.icon(
              onPressed: _pickBase,
              icon: const Icon(Icons.photo_library_outlined, size: 16),
              label: Text(_base == null ? 'Open Image' : 'Change Base Image'),
            ),
            OutlinedButton.icon(
              onPressed: _strokes.isEmpty ? null : () => setState(() => _strokes.removeLast()),
              icon: const Icon(Icons.undo, size: 16),
              label: const Text('Undo'),
            ),
            OutlinedButton.icon(
              onPressed: _strokes.isEmpty ? null : () => setState(() => _strokes.clear()),
              icon: const Icon(Icons.clear, size: 16),
              label: const Text('Clear Ink'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            for (final c in const [Color(0xFFDF5A2B), Color(0xFF1B5E35), Color(0xFF1B5288), Color(0xFF111111), Color(0xFFFFFFFF)])
              GestureDetector(
                onTap: () => setState(() => _brush = c),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(color: _brush == c ? p.primary : p.borderStrong, width: _brush == c ? 3 : 1),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text('Brush size: ${_width.round()} px · Brightness: ${(_brightness * 100).round()}%', style: TextStyle(fontSize: 12, color: p.mutedFg)),
        Slider(value: _width, min: 1, max: 24, onChanged: (v) => setState(() => _width = v)),
        Slider(value: _brightness, min: -0.6, max: 0.6, onChanged: (v) => setState(() => _brightness = v)),
        TextField(
          controller: _labelCtrl,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(labelText: 'Overlay text stamp'),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, cons) {
            final h = _base == null ? 240.0 : (cons.maxWidth * _base!.height / max(1, _base!.width)).clamp(180.0, 340.0);
            lastSize = Size(cons.maxWidth, h);
            return GestureDetector(
              onPanStart: (d) => setState(() => _strokes.add(_Stroke(_brush, _width, [d.localPosition]))),
              onPanUpdate: (d) => setState(() => _strokes.last.points.add(d.localPosition)),
              child: Container(
                width: cons.maxWidth,
                height: h,
                decoration: BoxDecoration(color: const Color(0xFFFFFDF7), border: Border.all(color: p.borderStrong)),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_base != null) RawImage(image: _base, fit: BoxFit.fill),
                    CustomPaint(
                      painter: _SubstrataPainter(strokes: _strokes, label: _labelCtrl.text, labelColor: _brush),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: () => _export(lastSize),
          icon: const Icon(Icons.download, size: 16),
          label: const Text('Export Flattened PNG'),
        ),
        if (_status != null) ...[
          const SizedBox(height: 8),
          Text(_status!, style: TextStyle(color: p.success)),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 2. ERRATA (PDF Studio Hub: Inspect + Rotate + Extract Embedded JPEGs)
// ---------------------------------------------------------------------------
class ErrataSuiteTool extends StatefulWidget {
  const ErrataSuiteTool({super.key});
  @override
  State<ErrataSuiteTool> createState() => _ErrataSuiteToolState();
}

class _ErrataSuiteToolState extends State<ErrataSuiteTool> {
  String? _name;
  Uint8List? _bytes;
  String? _status;

  Future<void> _pick() async {
    final f = await MediaBridge.pickFile(mime: 'application/pdf');
    if (f == null || f.path.isEmpty) return;
    final b = await File(f.path).readAsBytes();
    if (mounted) {
      setState(() {
        _name = f.name;
        _bytes = b;
        _status = null;
      });
    }
  }

  Future<void> _rotate(int deg) async {
    final b = _bytes;
    if (b == null) return;
    var text = latin1.decode(b, allowInvalid: true);
    if (text.contains('/Rotate')) {
      text = text.replaceAll(RegExp(r'/Rotate\s+\d+'), '/Rotate $deg');
    } else {
      text = text.replaceAll(RegExp(r'/Type\s*/Page\b(?!s)'), '/Type /Page /Rotate $deg');
    }
    final out = Uint8List.fromList(latin1.encode(text));
    final ok = await MediaBridge.saveBytes(bytes: out, suggestedName: 'errata-${_name ?? "doc.pdf"}', mime: 'application/pdf');
    if (mounted) setState(() => _status = ok ? 'Saved rotated ($deg°) PDF.' : 'Save cancelled');
  }

  Future<void> _extractJpegs() async {
    final b = _bytes;
    if (b == null) return;
    var i = 0;
    var count = 0;
    while (i < b.length - 4) {
      if (b[i] == 0xFF && b[i + 1] == 0xD8 && b[i + 2] == 0xFF) {
        var end = i + 3;
        while (end < b.length - 1) {
          if (b[end] == 0xFF && b[end + 1] == 0xD9) {
            end += 2;
            break;
          }
          end++;
        }
        if (end - i > 512) {
          count++;
          await MediaBridge.saveBytes(bytes: b.sublist(i, end), suggestedName: 'errata-img-$count.jpg', mime: 'image/jpeg');
        }
        i = end;
      } else {
        i++;
      }
    }
    if (mounted) setState(() => _status = 'Extracted $count embedded JPEG(s).');
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final b = _bytes;
    final text = b == null ? '' : latin1.decode(b, allowInvalid: true);
    final ver = RegExp(r'%PDF-(\d\.\d)').firstMatch(text)?.group(1) ?? '—';
    final pages = RegExp(r'/Type\s*/Page\b(?!s)').allMatches(text).length;
    return CanonToolScroll(
      children: [
        CanonSectionHead(title: 'Errata PDF Studio', trailing: 'Inspect · Rotate · Extract'),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: _pick,
          icon: const Icon(Icons.description_outlined, size: 16),
          label: Text(_name == null ? 'Open PDF Document' : 'Change PDF ($_name)'),
        ),
        if (b != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Version: PDF $ver', style: const TextStyle(fontFamily: 'monospace')),
                Text('Size: ${formatBytes(b.length)}', style: const TextStyle(fontFamily: 'monospace')),
                Text('Pages (est.): $pages', style: const TextStyle(fontFamily: 'monospace')),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton(onPressed: () => _rotate(90), child: const Text('Rotate 90° & Save')),
              ElevatedButton(onPressed: () => _rotate(180), child: const Text('Rotate 180° & Save')),
              OutlinedButton(onPressed: _extractJpegs, child: const Text('Extract Embedded JPGs')),
            ],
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
// 3. SCHEMATA (Universal File Inspector, Magic Bytes, Hex Dump & Checksums)
// ---------------------------------------------------------------------------
String _magicType(Uint8List b) {
  if (b.length >= 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) return 'PNG Image';
  if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return 'JPEG Image';
  if (b.length >= 4 && b[0] == 0x25 && b[1] == 0x50 && b[2] == 0x44 && b[3] == 0x46) return 'PDF Document';
  if (b.length >= 4 && b[0] == 0x50 && b[1] == 0x4B && b[2] == 0x03 && b[3] == 0x04) return 'ZIP / DOCX / APK / EPUB';
  if (b.length >= 6 && b[0] == 0x47 && b[1] == 0x49 && b[2] == 0x46) return 'GIF Image';
  if (b.length >= 12 && b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x46) return 'RIFF (WAV / WebP / AVI)';
  if (b.length >= 4 && b[0] == 0x4F && b[1] == 0x54 && b[2] == 0x54 && b[3] == 0x4F) return 'OpenType Font (OTF)';
  if (b.length >= 4 && b[0] == 0x00 && b[1] == 0x01 && b[2] == 0x00 && b[3] == 0x00) return 'TrueType Font (TTF)';
  if (b.length >= 16 && ascii.decode(b.sublist(0, 15), allowInvalid: true).startsWith('SQLite format')) return 'SQLite Database';
  return 'Binary / Text File';
}

String _hexDump(Uint8List bytes, {int limit = 256}) {
  final n = min(bytes.length, limit);
  final buf = StringBuffer();
  for (var i = 0; i < n; i += 8) {
    final addr = i.toRadixString(16).padLeft(4, '0');
    final hex = <String>[];
    final asc = StringBuffer();
    for (var j = 0; j < 8; j++) {
      if (i + j < n) {
        final v = bytes[i + j];
        hex.add(v.toRadixString(16).padLeft(2, '0'));
        asc.write(v >= 32 && v <= 126 ? String.fromCharCode(v) : '.');
      } else {
        hex.add('  ');
      }
    }
    buf.writeln('$addr  ${hex.join(' ')}  $asc');
  }
  return buf.toString().trimRight();
}

class SchemataSuiteTool extends StatefulWidget {
  const SchemataSuiteTool({super.key});
  @override
  State<SchemataSuiteTool> createState() => _SchemataSuiteToolState();
}

class _SchemataSuiteToolState extends State<SchemataSuiteTool> {
  String? _name;
  Uint8List? _bytes;

  Future<void> _pick() async {
    final f = await MediaBridge.pickFile(mime: '*/*');
    if (f == null || f.path.isEmpty) return;
    final b = await File(f.path).readAsBytes();
    if (mounted) {
      setState(() {
        _name = f.name;
        _bytes = b;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final b = _bytes;
    return CanonToolScroll(
      children: [
        CanonSectionHead(title: 'Schemata File Suite', trailing: 'Magic · Hashes · Hex'),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: _pick,
          icon: const Icon(Icons.swap_horiz, size: 16),
          label: Text(_name == null ? 'Open Any File' : 'Change File ($_name)'),
        ),
        if (b != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Type: ${_magicType(b)}', style: TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700, color: p.primary)),
                Text('Size: ${formatBytes(b.length)} (${b.length} bytes)', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                const SizedBox(height: 6),
                SelectableText('MD5:    ${md5.convert(b)}', style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
                SelectableText('SHA-1:  ${sha1.convert(b)}', style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
                SelectableText('SHA-256:${sha256.convert(b)}', style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CanonSectionHead(title: 'Hex Preview (First 256 Bytes)'),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SelectableText(_hexDump(b), style: const TextStyle(fontFamily: 'monospace', fontSize: 11, height: 1.4)),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: () => copyWithToast(context, sha256.convert(b).toString(), 'SHA-256 copied'),
                icon: const Icon(Icons.copy, size: 16),
                label: const Text('Copy SHA-256'),
              ),
              OutlinedButton.icon(
                onPressed: () => MediaBridge.saveBytes(
                  bytes: Uint8List.fromList(utf8.encode(base64Encode(b))),
                  suggestedName: '${_name ?? "file"}.b64.txt',
                  mime: 'text/plain',
                ),
                icon: const Icon(Icons.download, size: 16),
                label: const Text('Export Base64'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
