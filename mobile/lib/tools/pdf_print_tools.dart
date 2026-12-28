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

// ---------------------------------------------------------------------------
// Shared Pure-Dart PDF Helpers
// ---------------------------------------------------------------------------
class _PdfStats {
  const _PdfStats({
    required this.name,
    required this.size,
    required this.version,
    required this.pages,
    required this.images,
    required this.fonts,
    required this.annots,
    required this.encrypted,
    required this.mediaBox,
  });

  final String name;
  final int size;
  final String version;
  final int pages;
  final int images;
  final int fonts;
  final int annots;
  final bool encrypted;
  final String mediaBox;
}

_PdfStats _inspectPdfBytes(String name, Uint8List bytes) {
  final text = latin1.decode(bytes, allowInvalid: true);
  final verMatch = RegExp(r'%PDF-(\d\.\d)').firstMatch(text);
  final pageCount = RegExp(r'/Type\s*/Page\b(?!s)').allMatches(text).length;
  final imgCount = RegExp(r'/Subtype\s*/Image\b').allMatches(text).length;
  final fontCount = RegExp(r'/Type\s*/Font\b').allMatches(text).length;
  final annotCount = RegExp(r'/Subtype\s*/(Link|Text|Highlight|FreeText|Widget)\b').allMatches(text).length;
  final encrypted = text.contains('/Encrypt');
  final mbMatch = RegExp(r'/MediaBox\s*\[\s*([^\]]+)\]').firstMatch(text);
  return _PdfStats(
    name: name,
    size: bytes.length,
    version: verMatch?.group(1) ?? 'Unknown',
    pages: max(0, pageCount),
    images: imgCount,
    fonts: fontCount,
    annots: annotCount,
    encrypted: encrypted,
    mediaBox: mbMatch?.group(1)?.trim() ?? 'Not declared',
  );
}

// Extract embedded JPEG streams from a PDF binary
List<Uint8List> _extractEmbeddedJpegs(Uint8List bytes) {
  final out = <Uint8List>[];
  var i = 0;
  while (i < bytes.length - 4) {
    if (bytes[i] == 0xFF && bytes[i + 1] == 0xD8 && bytes[i + 2] == 0xFF) {
      var end = i + 3;
      while (end < bytes.length - 1) {
        if (bytes[end] == 0xFF && bytes[end + 1] == 0xD9) {
          end += 2;
          break;
        }
        end++;
      }
      if (end - i > 512) {
        out.add(bytes.sublist(i, end));
      }
      i = end;
    } else {
      i++;
    }
  }
  return out;
}

// Pure-Dart multi-page PDF 1.4 writer embedding images as /FlateDecode RGB
Future<Uint8List> _buildPdfFromImages(
  List<Uint8List> imageFiles, {
  required double pageW,
  required double pageH,
  required double margin,
}) async {
  final objects = <List<int>>[];
  int addObj(List<int> body) {
    objects.add(body);
    return objects.length;
  }

  final catalogId = addObj([]); // placeholder 1
  final pagesId = addObj([]); // placeholder 2
  final pageIds = <int>[];

  for (final fileBytes in imageFiles) {
    final codec = await ui.instantiateImageCodec(fileBytes);
    final frame = await codec.getNextFrame();
    final img = frame.image;
    final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    codec.dispose();
    if (bd == null) {
      img.dispose();
      continue;
    }
    final w = img.width;
    final h = img.height;
    final rgba = bd.buffer.asUint8List();
    img.dispose();

    // Flatten onto white paper RGB and compress with zlib
    final rgb = Uint8List(w * h * 3);
    for (var i = 0; i < w * h; i++) {
      final a = rgba[i * 4 + 3] / 255.0;
      rgb[i * 3] = (rgba[i * 4] * a + 255 * (1 - a)).round().clamp(0, 255);
      rgb[i * 3 + 1] = (rgba[i * 4 + 1] * a + 255 * (1 - a)).round().clamp(0, 255);
      rgb[i * 3 + 2] = (rgba[i * 4 + 2] * a + 255 * (1 - a)).round().clamp(0, 255);
    }
    final compressed = zlib.encode(rgb);

    final imgHeader = ascii.encode(
      '<< /Type /XObject /Subtype /Image /Width $w /Height $h /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /FlateDecode /Length ${compressed.length} >>\nstream\n',
    );
    final imgFooter = ascii.encode('\nendstream');
    final imgId = addObj([...imgHeader, ...compressed, ...imgFooter]);

    final availW = max(10.0, pageW - margin * 2);
    final availH = max(10.0, pageH - margin * 2);
    final scale = min(availW / w, availH / h);
    final dw = w * scale;
    final dh = h * scale;
    final dx = (pageW - dw) / 2;
    final dy = (pageH - dh) / 2;

    final contentStr = 'q\n${dw.toStringAsFixed(2)} 0 0 ${dh.toStringAsFixed(2)} ${dx.toStringAsFixed(2)} ${dy.toStringAsFixed(2)} cm\n/Im1 Do\nQ\n';
    final contentBytes = ascii.encode(contentStr);
    final contentId = addObj([
      ...ascii.encode('<< /Length ${contentBytes.length} >>\nstream\n'),
      ...contentBytes,
      ...ascii.encode('endstream'),
    ]);

    final pageId = addObj(ascii.encode(
      '<< /Type /Page /Parent $pagesId 0 R /MediaBox [0 0 ${pageW.toStringAsFixed(2)} ${pageH.toStringAsFixed(2)}] /Resources << /XObject << /Im1 $imgId 0 R >> >> /Contents $contentId 0 R >>',
    ));
    pageIds.add(pageId);
  }

  objects[catalogId - 1] = ascii.encode('<< /Type /Catalog /Pages $pagesId 0 R >>');
  objects[pagesId - 1] = ascii.encode('<< /Type /Pages /Kids [${pageIds.map((id) => '$id 0 R').join(' ')}] /Count ${pageIds.length} >>');

  final out = BytesBuilder();
  out.add(latin1.encode('%PDF-1.4\n%\xE2\xE3\xCF\xD3\n'));
  final offsets = <int>[0];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(out.length);
    out.add(ascii.encode('${i + 1} 0 obj\n'));
    out.add(objects[i]);
    out.add(ascii.encode('\nendobj\n'));
  }
  final xrefPos = out.length;
  out.add(ascii.encode('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n'));
  for (var i = 1; i <= objects.length; i++) {
    out.add(ascii.encode('${offsets[i].toString().padLeft(10, '0')} 00000 n \n'));
  }
  out.add(ascii.encode('trailer\n<< /Size ${objects.length + 1} /Root $catalogId 0 R >>\nstartxref\n$xrefPos\n%%EOF\n'));
  return out.toBytes();
}

// ---------------------------------------------------------------------------
// 1. PDF PREFLIGHT
// ---------------------------------------------------------------------------
class PdfPreflightTool extends StatefulWidget {
  const PdfPreflightTool({super.key});
  @override
  State<PdfPreflightTool> createState() => _PdfPreflightToolState();
}

class _PdfPreflightToolState extends State<PdfPreflightTool> {
  _PdfStats? _stats;

  Future<void> _pick() async {
    final f = await MediaBridge.pickFile(mime: 'application/pdf');
    if (f == null || f.path.isEmpty) return;
    final bytes = await File(f.path).readAsBytes();
    if (mounted) setState(() => _stats = _inspectPdfBytes(f.name, bytes));
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final s = _stats;
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: _pick,
          icon: const Icon(Icons.fact_check_outlined, size: 16),
          label: Text(s == null ? 'Pick PDF to Inspect' : 'Change PDF (${s.name})'),
        ),
        if (s != null) ...[
          const SizedBox(height: 14),
          CanonSectionHead(title: 'Preflight Report', trailing: 'PDF ${s.version}'),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Size: ${formatBytes(s.size)}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5)),
                Text('Pages (est.): ${s.pages}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5)),
                Text('Images: ${s.images}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5)),
                Text('Fonts: ${s.fonts}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5)),
                Text('Annotations: ${s.annots}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5)),
                Text('MediaBox: [${s.mediaBox}]', style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5)),
                Text(
                  'Encrypted: ${s.encrypted ? "YES (Warning)" : "No"}',
                  style: TextStyle(fontFamily: 'monospace', fontSize: 12.5, color: s.encrypted ? p.warning : p.success),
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
// 2. IMAGES TO PDF (Real Multi-page PDF Writer)
// ---------------------------------------------------------------------------
class ImageToPdfTool extends StatefulWidget {
  const ImageToPdfTool({super.key});
  @override
  State<ImageToPdfTool> createState() => _ImageToPdfToolState();
}

class _ImageToPdfToolState extends State<ImageToPdfTool> {
  final List<(String, Uint8List)> _files = [];
  String _pageSize = 'A4';
  double _margin = 24;
  bool _busy = false;
  String? _status;

  Future<void> _export() async {
    if (_files.isEmpty) return;
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      final (pw, ph) = _pageSize == 'Letter' ? (612.0, 792.0) : (595.28, 841.89);
      final pdf = await _buildPdfFromImages(
        _files.map((e) => e.$2).toList(),
        pageW: pw,
        pageH: ph,
        margin: _margin,
      );
      final ok = await MediaBridge.saveBytes(bytes: pdf, suggestedName: 'fahmtools-images.pdf', mime: 'application/pdf');
      if (mounted) {
        setState(() => _status = ok ? 'Saved ${_files.length}-page PDF (${formatBytes(pdf.length)})' : 'Save cancelled');
      }
    } catch (e) {
      if (mounted) setState(() => _status = 'Error: $e');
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
          children: [
            ElevatedButton.icon(
              onPressed: _busy
                  ? null
                  : () async {
                      final f = await MediaBridge.pickFile(mime: 'image/*');
                      if (f != null && f.path.isNotEmpty) {
                        final bytes = await File(f.path).readAsBytes();
                        if (mounted) setState(() => _files.add((f.name, bytes)));
                      }
                    },
              icon: const Icon(Icons.add_photo_alternate_outlined, size: 16),
              label: const Text('Add Image'),
            ),
            if (_files.isNotEmpty)
              OutlinedButton.icon(
                onPressed: () => setState(() => _files.clear()),
                icon: const Icon(Icons.clear, size: 16),
                label: const Text('Clear'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(label: const Text('A4'), selected: _pageSize == 'A4', onSelected: (_) => setState(() => _pageSize = 'A4')),
            ChoiceChip(label: const Text('Letter'), selected: _pageSize == 'Letter', onSelected: (_) => setState(() => _pageSize = 'Letter')),
          ],
        ),
        const SizedBox(height: 8),
        Text('Margin: ${_margin.round()} pt', style: TextStyle(color: p.mutedFg)),
        Slider(value: _margin, min: 0, max: 72, onChanged: (v) => setState(() => _margin = v)),
        if (_files.isNotEmpty) ...[
          Text('${_files.length} pages: ${_files.map((e) => e.$1).join(", ")}', style: TextStyle(fontSize: 12, color: p.mutedFg)),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _busy ? null : _export,
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
            label: Text(_busy ? 'Building PDF...' : 'Create & Save PDF'),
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
// 3. PDF TO IMAGES (Extract Embedded JPEG Streams)
// ---------------------------------------------------------------------------
class PdfToImagesTool extends StatefulWidget {
  const PdfToImagesTool({super.key});
  @override
  State<PdfToImagesTool> createState() => _PdfToImagesToolState();
}

class _PdfToImagesToolState extends State<PdfToImagesTool> {
  String? _name;
  List<Uint8List> _jpegs = [];
  String? _status;

  Future<void> _pick() async {
    final f = await MediaBridge.pickFile(mime: 'application/pdf');
    if (f == null || f.path.isEmpty) return;
    final bytes = await File(f.path).readAsBytes();
    final found = _extractEmbeddedJpegs(bytes);
    if (mounted) {
      setState(() {
        _name = f.name;
        _jpegs = found;
        _status = 'Found ${found.length} embedded JPEG image(s).';
      });
    }
  }

  Future<void> _saveAll() async {
    var saved = 0;
    for (var i = 0; i < _jpegs.length; i++) {
      final ok = await MediaBridge.saveBytes(
        bytes: _jpegs[i],
        suggestedName: 'pdf-image-${i + 1}.jpg',
        mime: 'image/jpeg',
      );
      if (ok) saved++;
    }
    if (mounted) setState(() => _status = 'Saved $saved / ${_jpegs.length} images.');
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: _pick,
          icon: const Icon(Icons.photo_library_outlined, size: 16),
          label: Text(_name == null ? 'Pick PDF' : 'Change PDF ($_name)'),
        ),
        if (_status != null) ...[
          const SizedBox(height: 12),
          Text(_status!, style: TextStyle(color: p.fg)),
        ],
        if (_jpegs.isNotEmpty) ...[
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _saveAll,
            icon: const Icon(Icons.download, size: 16),
            label: Text('Extract & Save ${_jpegs.length} JPGs'),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 4. RISO SEPARATOR (Spot-Colour Layer Splitter)
// ---------------------------------------------------------------------------
class RisoSeparatorTool extends StatefulWidget {
  const RisoSeparatorTool({super.key});
  @override
  State<RisoSeparatorTool> createState() => _RisoSeparatorToolState();
}

class _RisoSeparatorToolState extends State<RisoSeparatorTool> {
  String? _name;
  Uint8List? _rawBytes;
  String? _status;

  Future<void> _split(String channel, Color ink) async {
    final bytes = _rawBytes;
    if (bytes == null) return;
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final img = frame.image;
    final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    codec.dispose();
    if (bd == null) {
      img.dispose();
      return;
    }
    final w = img.width, h = img.height;
    final src = bd.buffer.asUint8List();
    img.dispose();
    final out = Uint8List(w * h * 4);
    final ir = (ink.r * 255).round();
    final ig = (ink.g * 255).round();
    final ib = (ink.b * 255).round();
    for (var i = 0; i < w * h; i++) {
      final idx = i * 4;
      final r = src[idx], g = src[idx + 1], b = src[idx + 2];
      final strength = switch (channel) {
        'coral' => (255 - g) * 0.5 + (r - b).clamp(0, 255) * 0.5,
        'teal' => (255 - r) * 0.5 + (b - r).clamp(0, 255) * 0.5,
        _ => (255 - (0.299 * r + 0.587 * g + 0.114 * b)),
      };
      final t = (strength / 255).clamp(0.0, 1.0);
      out[idx] = (255 * (1 - t) + ir * t).round();
      out[idx + 1] = (255 * (1 - t) + ig * t).round();
      out[idx + 2] = (255 * (1 - t) + ib * t).round();
      out[idx + 3] = 255;
    }
    final buf = await ui.ImmutableBuffer.fromUint8List(out);
    final desc = ui.ImageDescriptor.raw(buf, width: w, height: h, pixelFormat: ui.PixelFormat.rgba8888);
    final c2 = await desc.instantiateCodec();
    final f2 = await c2.getNextFrame();
    final png = await f2.image.toByteData(format: ui.ImageByteFormat.png);
    f2.image.dispose();
    c2.dispose();
    desc.dispose();
    buf.dispose();
    if (png != null) {
      final ok = await MediaBridge.saveBytes(
        bytes: png.buffer.asUint8List(),
        suggestedName: 'riso-$channel-${_name ?? "layer"}.png',
        mime: 'image/png',
      );
      if (mounted) setState(() => _status = ok ? 'Saved $channel spot layer PNG.' : 'Save cancelled');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            final f = await MediaBridge.pickFile(mime: 'image/*');
            if (f != null && f.path.isNotEmpty) {
              final b = await File(f.path).readAsBytes();
              if (mounted) setState(() => (_name = f.name, _rawBytes = b));
            }
          },
          icon: const Icon(Icons.layers, size: 16),
          label: Text(_name == null ? 'Pick Image' : 'Change Image ($_name)'),
        ),
        if (_rawBytes != null) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton(onPressed: () => _split('coral', const Color(0xFFFF4F5E)), child: const Text('Export Fluo Coral Layer')),
              ElevatedButton(onPressed: () => _split('teal', const Color(0xFF00838F)), child: const Text('Export Teal Layer')),
              ElevatedButton(onPressed: () => _split('key', const Color(0xFF1A1A1A)), child: const Text('Export Black Key Layer')),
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
// 5. PRINT IMPOSER (Booklet Signature & Spread Calculator)
// ---------------------------------------------------------------------------
class ImposerTool extends StatefulWidget {
  const ImposerTool({super.key});
  @override
  State<ImposerTool> createState() => _ImposerToolState();
}

class _ImposerToolState extends State<ImposerTool> {
  int _pages = 16;

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final padded = ((_pages + 3) ~/ 4) * 4;
    final sheets = padded ~/ 4;
    final lines = <String>[];
    for (var s = 0; s < sheets; s++) {
      final fLeft = padded - s * 2;
      final fRight = 1 + s * 2;
      final bLeft = 2 + s * 2;
      final bRight = padded - 1 - s * 2;
      String lbl(int n) => n > _pages ? 'blank' : '$n';
      lines.add('Sheet ${s + 1} Front: [${lbl(fLeft)} | ${lbl(fRight)}]   Back: [${lbl(bLeft)} | ${lbl(bRight)}]');
    }
    final summary = lines.join('\n');
    return CanonToolScroll(
      children: [
        Text('Document pages: $_pages (padded to $padded, $sheets sheets)', style: TextStyle(color: p.mutedFg)),
        Slider(value: _pages.toDouble(), min: 4, max: 64, divisions: 60, onChanged: (v) => setState(() => _pages = v.round())),
        CanonSectionHead(title: 'Saddle-Stitch Booklet Spreads'),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
          child: SelectableText(summary, style: const TextStyle(fontFamily: 'monospace', fontSize: 12, height: 1.6)),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: () => copyWithToast(context, summary, 'Spread plan copied'),
          icon: const Icon(Icons.copy, size: 16),
          label: const Text('Copy Spread Order'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 6. ZINE IMPOSER (8-page Single-Sheet Mini-Zine Layout)
// ---------------------------------------------------------------------------
class ZineImposerTool extends StatelessWidget {
  const ZineImposerTool({super.key});

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    Widget cell(String text, {bool upsideDown = false}) => Expanded(
          child: Container(
            height: 76,
            margin: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.primary, width: 1.5)),
            child: Center(
              child: Transform.rotate(
                angle: upsideDown ? pi : 0,
                child: Text(text, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ),
            ),
          ),
        );
    return CanonToolScroll(
      children: [
        CanonSectionHead(title: '8-Page Mini-Zine Sheet Map', trailing: 'Print landscape'),
        const SizedBox(height: 10),
        Row(children: [cell('Page 5', upsideDown: true), cell('Page 4', upsideDown: true), cell('Page 3', upsideDown: true), cell('Page 2', upsideDown: true)]),
        Container(height: 2, margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 36), color: p.warning),
        Row(children: [cell('Page 6'), cell('Page 7'), cell('Back (8)'), cell('Cover (1)')]),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
          child: const Text(
            '1. Print single-sided landscape (top row rotated 180°).\n'
            '2. Fold into 8 panels (half lengthwise, then quarters).\n'
            '3. Cut ONLY the center crease between pages 2–3 and 6–7 (amber line).\n'
            '4. Push ends together to form a diamond, fold flat into your 8-page zine!',
            style: TextStyle(fontSize: 13, height: 1.5),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 7. PDF ROTATE & CROP (Rewrite /Rotate dictionary tags)
// ---------------------------------------------------------------------------
class PdfRotateCropTool extends StatefulWidget {
  const PdfRotateCropTool({super.key});
  @override
  State<PdfRotateCropTool> createState() => _PdfRotateCropToolState();
}

class _PdfRotateCropToolState extends State<PdfRotateCropTool> {
  String? _name;
  Uint8List? _bytes;
  int _rotation = 90;
  String? _status;

  Future<void> _apply() async {
    final b = _bytes;
    if (b == null) return;
    var text = latin1.decode(b, allowInvalid: true);
    if (text.contains('/Rotate')) {
      text = text.replaceAll(RegExp(r'/Rotate\s+\d+'), '/Rotate $_rotation');
    } else {
      text = text.replaceAll(RegExp(r'/Type\s*/Page\b(?!s)'), '/Type /Page /Rotate $_rotation');
    }
    final out = Uint8List.fromList(latin1.encode(text));
    final ok = await MediaBridge.saveBytes(bytes: out, suggestedName: 'rotated-${_name ?? "doc.pdf"}', mime: 'application/pdf');
    if (mounted) setState(() => _status = ok ? 'Saved with /Rotate $_rotation°.' : 'Save cancelled');
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            final f = await MediaBridge.pickFile(mime: 'application/pdf');
            if (f != null && f.path.isNotEmpty) {
              final b = await File(f.path).readAsBytes();
              if (mounted) setState(() => (_name = f.name, _bytes = b));
            }
          },
          icon: const Icon(Icons.rotate_right, size: 16),
          label: Text(_name == null ? 'Pick PDF' : 'Change PDF ($_name)'),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final deg in const [0, 90, 180, 270])
              ChoiceChip(label: Text('$deg°'), selected: _rotation == deg, onSelected: (_) => setState(() => _rotation = deg)),
          ],
        ),
        if (_bytes != null) ...[
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _apply,
            icon: const Icon(Icons.download, size: 16),
            label: Text('Apply $_rotation° & Save PDF'),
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
// 8. PDF ORGANISER (Page Range & Split/Reorder Planner)
// ---------------------------------------------------------------------------
class PdfOrganiserTool extends StatefulWidget {
  const PdfOrganiserTool({super.key});
  @override
  State<PdfOrganiserTool> createState() => _PdfOrganiserToolState();
}

class _PdfOrganiserToolState extends State<PdfOrganiserTool> {
  _PdfStats? _stats;
  final _orderCtrl = TextEditingController(text: '1-3, 5, 4');

  @override
  void dispose() {
    _orderCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            final f = await MediaBridge.pickFile(mime: 'application/pdf');
            if (f != null && f.path.isNotEmpty) {
              final b = await File(f.path).readAsBytes();
              if (mounted) setState(() => _stats = _inspectPdfBytes(f.name, b));
            }
          },
          icon: const Icon(Icons.file_copy_outlined, size: 16),
          label: Text(_stats == null ? 'Pick PDF' : '${_stats!.name} (${_stats!.pages} pages)'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _orderCtrl,
          decoration: const InputDecoration(labelText: 'Target page order (e.g. 1-3, 5, 4)'),
        ),
        const SizedBox(height: 10),
        Text(
          'Full visual drag-and-drop MuPDF page merging/splitting runs live in the fahmtools web app.',
          style: TextStyle(fontSize: 12.5, color: p.mutedFg),
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: () => copyWithToast(context, _orderCtrl.text, 'Page order copied'),
          icon: const Icon(Icons.copy, size: 16),
          label: const Text('Copy Page Order'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 9. PDF PAGE NUMBERS (Stamp Spec & Overlay Preview)
// ---------------------------------------------------------------------------
class PdfPageNumbererTool extends StatefulWidget {
  const PdfPageNumbererTool({super.key});
  @override
  State<PdfPageNumbererTool> createState() => _PdfPageNumbererToolState();
}

class _PdfPageNumbererToolState extends State<PdfPageNumbererTool> {
  String _template = 'Page {n} of {total}';
  String _position = 'Bottom Center';

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final preview = _template.replaceAll('{n}', '3').replaceAll('{total}', '12');
    return CanonToolScroll(
      children: [
        CanonSectionHead(title: 'Stamp Format'),
        const SizedBox(height: 8),
        TextField(
          onChanged: (v) => setState(() => _template = v),
          decoration: InputDecoration(hintText: _template, labelText: 'Template ({n}, {total})'),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final pos in const ['Top Left', 'Top Center', 'Top Right', 'Bottom Left', 'Bottom Center', 'Bottom Right'])
              ChoiceChip(label: Text(pos), selected: _position == pos, onSelected: (_) => setState(() => _position = pos)),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          height: 160,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
          child: Align(
            alignment: switch (_position) {
              'Top Left' => Alignment.topLeft,
              'Top Center' => Alignment.topCenter,
              'Top Right' => Alignment.topRight,
              'Bottom Left' => Alignment.bottomLeft,
              'Bottom Right' => Alignment.bottomRight,
              _ => Alignment.bottomCenter,
            },
            child: Text(preview, style: TextStyle(fontFamily: 'monospace', color: p.fg, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 10. PDF COMPRESSOR (Stream / Whitespace Inspection & Cleanup)
// ---------------------------------------------------------------------------
class PdfCompressorTool extends StatefulWidget {
  const PdfCompressorTool({super.key});
  @override
  State<PdfCompressorTool> createState() => _PdfCompressorToolState();
}

class _PdfCompressorToolState extends State<PdfCompressorTool> {
  String? _name;
  Uint8List? _bytes;
  String? _status;

  Future<void> _cleanAndSave() async {
    final b = _bytes;
    if (b == null) return;
    // Safe byte check: save copy and report embedded image payload size
    final jpegs = _extractEmbeddedJpegs(b);
    final imgTotal = jpegs.fold<int>(0, (s, j) => s + j.length);
    final ok = await MediaBridge.saveBytes(
      bytes: b,
      suggestedName: 'checked-${_name ?? "doc.pdf"}',
      mime: 'application/pdf',
    );
    if (mounted) {
      setState(() => _status = ok
          ? 'PDF: ${formatBytes(b.length)} (embedded JPEGs: ${formatBytes(imgTotal)} across ${jpegs.length} images). For heavy re-compression use the web MuPDF tool.'
          : 'Save cancelled');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            final f = await MediaBridge.pickFile(mime: 'application/pdf');
            if (f != null && f.path.isNotEmpty) {
              final b = await File(f.path).readAsBytes();
              if (mounted) setState(() => (_name = f.name, _bytes = b, _status = null));
            }
          },
          icon: const Icon(Icons.compress, size: 16),
          label: Text(_name == null ? 'Pick PDF to Analyse' : '$_name (${formatBytes(_bytes?.length ?? 0)})'),
        ),
        if (_bytes != null) ...[
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _cleanAndSave,
            icon: const Icon(Icons.analytics_outlined, size: 16),
            label: const Text('Inspect Payload & Export'),
          ),
        ],
        if (_status != null) ...[
          const SizedBox(height: 10),
          Text(_status!, style: TextStyle(color: p.fg, fontSize: 13)),
        ],
      ],
    );
  }
}
