import 'dart:convert';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../theme/canon_theme.dart';
import '../utils/helpers.dart';
import '../widgets/canon_widgets.dart';

// 1. PAPER SIZES
const _kPaperSizes = <(String, String, double, double)>[
  ('A0', 'ISO A', 841, 1189), ('A1', 'ISO A', 594, 841), ('A2', 'ISO A', 420, 594),
  ('A3', 'ISO A', 297, 420), ('A4', 'ISO A', 210, 297), ('A5', 'ISO A', 148, 210),
  ('A6', 'ISO A', 105, 148), ('B4', 'ISO B', 250, 353), ('B5', 'ISO B', 176, 250),
  ('Letter', 'US', 215.9, 279.4), ('Legal', 'US', 215.9, 355.6), ('Tabloid', 'US', 279.4, 431.8),
];

class PaperSizesTool extends StatefulWidget {
  const PaperSizesTool({super.key});
  @override
  State<PaperSizesTool> createState() => _PaperSizesToolState();
}

class _PaperSizesToolState extends State<PaperSizesTool> {
  String _selected = 'A4';

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final cur = _kPaperSizes.firstWhere((e) => e.$1 == _selected);
    final mmW = cur.$3, mmH = cur.$4;
    final inW = (mmW / 25.4).toStringAsFixed(2);
    final inH = (mmH / 25.4).toStringAsFixed(2);
    final pxW = (mmW / 25.4 * 300).round();
    final pxH = (mmH / 25.4 * 300).round();

    return CanonToolScroll(
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _kPaperSizes.map((s) {
            final active = s.$1 == _selected;
            return InkWell(
              onTap: () => setState(() => _selected = s.$1),
              child: Container(
                width: 84,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: active ? p.primary : p.card, border: Border.all(color: active ? p.primary : p.borderStrong)),
                child: Column(
                  children: [
                    Text(s.$1, style: TextStyle(fontWeight: FontWeight.w700, color: active ? p.primaryFg : p.fg)),
                    Text(s.$2, style: TextStyle(fontSize: 10, color: active ? p.primaryFg.withValues(alpha: 0.8) : p.mutedFg)),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        CanonStatGrid(
          columns: 3,
          stats: [('Millimetres', '$mmW×$mmH'), ('Inches', '$inW×$inH'), ('@300 DPI', '$pxW×$pxH')],
        ),
        Center(
          child: Container(
            width: 190,
            height: 268,
            decoration: BoxDecoration(color: p.muted, border: Border.all(color: p.borderStrong)),
            alignment: Alignment.bottomLeft,
            child: Container(
              width: (mmW / 1189 * 268).clamp(24, 190),
              height: (mmH / 1189 * 268).clamp(32, 268),
              color: p.primary,
              alignment: Alignment.center,
              child: Text(_selected, style: TextStyle(color: p.primaryFg, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      ],
    );
  }
}

// 2. TIMECODE CALCULATOR
class TimecodeCalcTool extends StatefulWidget {
  const TimecodeCalcTool({super.key});
  @override
  State<TimecodeCalcTool> createState() => _TimecodeCalcToolState();
}

class _TimecodeCalcToolState extends State<TimecodeCalcTool> {
  final _a = TextEditingController(text: '00:01:30:12');
  final _b = TextEditingController(text: '00:00:45:18');
  int _fps = 24;
  String _op = '+';

  int _toFrames(String tc) {
    final p = tc.trim().split(RegExp(r'[:;]')).map((s) => int.tryParse(s) ?? 0).toList();
    while (p.length < 4) {
      p.insert(0, 0);
    }
    return ((p[0] * 3600 + p[1] * 60 + p[2]) * _fps) + p[3];
  }

  String _fromFrames(int f) {
    final neg = f < 0;
    var rem = f.abs();
    final ff = rem % _fps;
    rem ~/= _fps;
    final ss = rem % 60;
    rem ~/= 60;
    final mm = rem % 60;
    final hh = rem ~/ 60;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${neg ? '-' : ''}${two(hh)}:${two(mm)}:${two(ss)}:${two(ff)}';
  }

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fa = _toFrames(_a.text);
    final fb = _toFrames(_b.text);
    final res = _op == '+' ? fa + fb : fa - fb;
    final out = _fromFrames(res);

    return CanonToolScroll(
      children: [
        CanonSegmented<int>(
          options: const [(24, '24fps'), (25, '25fps'), (30, '30fps'), (50, '50fps'), (60, '60fps')],
          selected: _fps,
          onChanged: (v) => setState(() => _fps = v),
        ),
        TextField(controller: _a, style: const TextStyle(fontFamily: 'monospace', fontSize: 18), decoration: const InputDecoration(labelText: 'Timecode A (HH:MM:SS:FF)'), onChanged: (_) => setState(() {})),
        CanonSegmented<String>(options: const [('+', 'Add (+)'), ('-', 'Subtract (-)')], selected: _op, onChanged: (v) => setState(() => _op = v)),
        TextField(controller: _b, style: const TextStyle(fontFamily: 'monospace', fontSize: 18), decoration: const InputDecoration(labelText: 'Timecode B (HH:MM:SS:FF)'), onChanged: (_) => setState(() {})),
        CanonStatGrid(stats: [('Result TC', out), ('Total Frames', '$res')]),
        CanonCopyBar(value: out, label: 'Copy Timecode'),
      ],
    );
  }
}

// 3. SUBTITLE CONVERTER (SRT <-> VTT + Shift)
class SubtitleConverterTool extends StatefulWidget {
  const SubtitleConverterTool({super.key});
  @override
  State<SubtitleConverterTool> createState() => _SubtitleConverterToolState();
}

class _SubtitleConverterToolState extends State<SubtitleConverterTool> {
  final _ctrl = TextEditingController(
    text: '1\n00:00:01,000 --> 00:00:04,500\nWelcome to FahmTools.\n\n2\n00:00:05,000 --> 00:00:08,200\nEvery tool runs offline.',
  );
  String _mode = 'vtt';
  double _shiftSec = 0;

  String _shiftTs(String ts, int deltaMs, bool vtt) {
    final m = RegExp(r'(\d{2}):(\d{2}):(\d{2})[,.](\d{3})').firstMatch(ts);
    if (m == null) return ts;
    final total = ((int.parse(m.group(1)!) * 3600 + int.parse(m.group(2)!) * 60 + int.parse(m.group(3)!)) * 1000) + int.parse(m.group(4)!) + deltaMs;
    final clamped = max(0, total);
    final ms = clamped % 1000;
    var rem = clamped ~/ 1000;
    final s = rem % 60;
    rem ~/= 60;
    final min = rem % 60;
    final h = rem ~/ 60;
    final sep = vtt ? '.' : ',';
    return '${h.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}$sep${ms.toString().padLeft(3, '0')}';
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deltaMs = (_shiftSec * 1000).round();
    var body = _ctrl.text.replaceFirst(RegExp(r'^WEBVTT\s*\n+'), '');
    body = body.replaceAllMapped(
      RegExp(r'\d{2}:\d{2}:\d{2}[,.]\d{3}'),
      (m) => _shiftTs(m.group(0)!, deltaMs, _mode == 'vtt'),
    );
    final out = _mode == 'vtt' ? 'WEBVTT\n\n$body' : body;

    return CanonToolScroll(
      children: [
        CanonSegmented<String>(options: const [('vtt', 'Export WebVTT'), ('srt', 'Export SRT')], selected: _mode, onChanged: (v) => setState(() => _mode = v)),
        CanonPanel(title: 'Time Shift · ${_shiftSec.toStringAsFixed(1)}s', child: Slider(min: -10, max: 10, divisions: 40, value: _shiftSec, onChanged: (v) => setState(() => _shiftSec = v))),
        CanonPanel(title: 'Input SRT / VTT', child: TextField(controller: _ctrl, maxLines: 6, style: const TextStyle(fontFamily: 'monospace', fontSize: 12), onChanged: (_) => setState(() {}))),
        CanonPanel(title: 'Output', child: CanonCodeBox(text: out)),
        CanonCopyBar(value: out, label: 'Copy Subtitles'),
      ],
    );
  }
}

// 4. PLACEHOLDER GENERATOR (SVG)
class PlaceholderGennyTool extends StatefulWidget {
  const PlaceholderGennyTool({super.key});
  @override
  State<PlaceholderGennyTool> createState() => _PlaceholderGennyToolState();
}

class _PlaceholderGennyToolState extends State<PlaceholderGennyTool> {
  final _w = TextEditingController(text: '800');
  final _h = TextEditingController(text: '500');
  final _label = TextEditingController(text: '');

  @override
  void dispose() {
    _w.dispose();
    _h.dispose();
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final w = max(16, int.tryParse(_w.text) ?? 800);
    final h = max(16, int.tryParse(_h.text) ?? 500);
    final txt = _label.text.trim().isEmpty ? '$w × $h' : _label.text.trim();
    final bg = colorToHex(p.muted);
    final fg = colorToHex(p.primary);
    final svg = '<svg xmlns="http://www.w3.org/2000/svg" width="$w" height="$h" viewBox="0 0 $w $h"><rect width="100%" height="100%" fill="$bg"/><rect x="8" y="8" width="${max(0, w - 16)}" height="${max(0, h - 16)}" fill="none" stroke="$fg" stroke-width="2" stroke-dasharray="8 6"/><text x="50%" y="50%" dominant-baseline="middle" text-anchor="middle" fill="$fg" font-family="sans-serif" font-weight="700" font-size="${max(14, min(w, h) ~/ 8)}">$txt</text></svg>';

    return CanonToolScroll(
      children: [
        Row(
          children: [
            Expanded(child: TextField(controller: _w, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Width (px)'), onChanged: (_) => setState(() {}))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _h, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Height (px)'), onChanged: (_) => setState(() {}))),
          ],
        ),
        TextField(controller: _label, decoration: const InputDecoration(labelText: 'Custom Label (optional)'), onChanged: (_) => setState(() {})),
        AspectRatio(
          aspectRatio: (w / h).clamp(0.4, 3.0),
          child: Container(
            decoration: BoxDecoration(color: p.muted, border: Border.all(color: p.primary, width: 2)),
            alignment: Alignment.center,
            child: Text(txt, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: p.primary)),
          ),
        ),
        CanonPanel(title: 'SVG Markup', child: CanonCodeBox(text: svg)),
        CanonCopyBar(value: svg, label: 'Copy SVG'),
      ],
    );
  }
}

// 5. SVG OPTIMISER
class SvgOptimiserTool extends StatefulWidget {
  const SvgOptimiserTool({super.key});
  @override
  State<SvgOptimiserTool> createState() => _SvgOptimiserToolState();
}

class _SvgOptimiserToolState extends State<SvgOptimiserTool> {
  final _ctrl = TextEditingController(
    text: '<svg xmlns="http://www.w3.org/2000/svg" width="120" height="120">\n  <!-- emblem -->\n  <metadata>fahmtools</metadata>\n  <rect   x="10.0000" y="10.0000" width="100.000" height="100.000" fill="#DF5A2B" />\n</svg>',
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final orig = utf8.encode(_ctrl.text).length;
    final out = _ctrl.text
        .replaceAll(RegExp(r'<!--[\s\S]*?-->'), '')
        .replaceAll(RegExp(r'<metadata[\s\S]*?</metadata>', caseSensitive: false), '')
        .replaceAll(RegExp(r'<title[\s\S]*?</title>', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'>\s+<'), '><')
        .replaceAllMapped(RegExp(r'(\d+\.\d{2})\d+'), (m) => m.group(1)!)
        .replaceAll(RegExp(r'\.00(?=[^\d])'), '')
        .trim();
    final opt = utf8.encode(out).length;
    final pct = orig == 0 ? 0 : (((orig - opt) / orig) * 100).round();

    return CanonToolScroll(
      children: [
        CanonPanel(title: 'Input SVG', child: TextField(controller: _ctrl, maxLines: 6, style: const TextStyle(fontFamily: 'monospace', fontSize: 12), onChanged: (_) => setState(() {}))),
        CanonStatGrid(columns: 3, stats: [('Original', formatBytes(orig)), ('Optimised', formatBytes(opt)), ('Saved', '$pct%')]),
        CanonPanel(title: 'Minified SVG', child: CanonCodeBox(text: out)),
        CanonCopyBar(value: out, label: 'Copy SVG'),
      ],
    );
  }
}

// 6. CERTIFICATE DECODER (Local PEM X.509 Inspector)
class CertDecoderTool extends StatefulWidget {
  const CertDecoderTool({super.key});
  @override
  State<CertDecoderTool> createState() => _CertDecoderToolState();
}

class _CertDecoderToolState extends State<CertDecoderTool> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final raw = _ctrl.text.trim();
    String? typeLabel;
    int? derBytes;
    String? err;
    String hexHead = '';
    if (raw.isNotEmpty) {
      final m = RegExp(r'-----BEGIN ([A-Z0-9 ]+)-----([\s\S]*?)-----END \1-----').firstMatch(raw);
      if (m == null) {
        err = 'Paste a valid PEM block (-----BEGIN CERTIFICATE----- ... -----END CERTIFICATE-----).';
      } else {
        try {
          typeLabel = m.group(1);
          final b64 = m.group(2)!.replaceAll(RegExp(r'\s+'), '');
          final bytes = base64Decode(b64);
          derBytes = bytes.length;
          hexHead = bytes.take(64).map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
        } catch (e) {
          err = 'Base64 decode error: $e';
        }
      }
    }

    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'PEM Certificate / CSR (decoded locally)',
          child: TextField(controller: _ctrl, maxLines: 6, style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5), decoration: const InputDecoration(hintText: '-----BEGIN CERTIFICATE-----\n...\n-----END CERTIFICATE-----'), onChanged: (_) => setState(() {})),
        ),
        if (err != null)
          CanonBadge(text: err, tone: p.destructive)
        else if (typeLabel != null) ...[
          CanonStatGrid(stats: [('PEM Type', typeLabel), ('DER Size', formatBytes(derBytes ?? 0))]),
          CanonPanel(title: 'DER Header (first 64 bytes)', child: CanonCodeBox(text: hexHead)),
          CanonCopyBar(value: hexHead, label: 'Copy Hex'),
        ],
      ],
    );
  }
}
