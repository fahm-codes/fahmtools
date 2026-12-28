import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import '../theme/canon_theme.dart';
import '../utils/helpers.dart';
import '../widgets/canon_widgets.dart';

// 1. META TAG GENERATOR
class MetaTagGennyTool extends StatefulWidget {
  const MetaTagGennyTool({super.key});
  @override
  State<MetaTagGennyTool> createState() => _MetaTagGennyToolState();
}

class _MetaTagGennyToolState extends State<MetaTagGennyTool> {
  final _title = TextEditingController(text: 'FahmTools — All-in-One Utility Toolkit');
  final _desc = TextEditingController(text: 'Private, offline-first toolkit for Web and Android. Zero logins, zero tracking.');
  final _url = TextEditingController(text: 'https://github.com/fahm-codes/fahmtools');
  final _img = TextEditingController(text: 'https://fahmtools.local/og.png');

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _url.dispose();
    _img.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final html = [
      '<title>${_title.text}</title>',
      '<meta name="description" content="${_desc.text}" />',
      '<meta property="og:type" content="website" />',
      '<meta property="og:url" content="${_url.text}" />',
      '<meta property="og:title" content="${_title.text}" />',
      '<meta property="og:description" content="${_desc.text}" />',
      if (_img.text.trim().isNotEmpty) '<meta property="og:image" content="${_img.text}" />',
      '<meta name="twitter:card" content="summary_large_image" />',
      '<meta name="twitter:title" content="${_title.text}" />',
      '<meta name="twitter:description" content="${_desc.text}" />',
    ].join('\n');

    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Metadata',
          child: Column(
            children: [
              TextField(controller: _title, decoration: InputDecoration(labelText: 'Title (${_title.text.length}/60)'), onChanged: (_) => setState(() {})),
              const SizedBox(height: 8),
              TextField(controller: _desc, maxLines: 2, decoration: InputDecoration(labelText: 'Description (${_desc.text.length}/160)'), onChanged: (_) => setState(() {})),
              const SizedBox(height: 8),
              TextField(controller: _url, decoration: const InputDecoration(labelText: 'Canonical URL'), onChanged: (_) => setState(() {})),
              const SizedBox(height: 8),
              TextField(controller: _img, decoration: const InputDecoration(labelText: 'Social Image URL'), onChanged: (_) => setState(() {})),
            ],
          ),
        ),
        CanonPanel(
          title: 'Search Result Preview',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_url.text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: p.mutedFg)),
              Text(_title.text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Color(0xFF1B5288))),
              Text(_desc.text, style: const TextStyle(fontSize: 13)),
            ],
          ),
        ),
        CanonPanel(title: 'HTML Output', child: CanonCodeBox(text: html)),
        CanonCopyBar(value: html, label: 'Copy Meta Tags'),
      ],
    );
  }
}

// 2. REQUEST BUILDER
class RequestBuilderTool extends StatefulWidget {
  const RequestBuilderTool({super.key});
  @override
  State<RequestBuilderTool> createState() => _RequestBuilderToolState();
}

class _RequestBuilderToolState extends State<RequestBuilderTool> {
  String _method = 'POST';
  String _lang = 'curl';
  final _url = TextEditingController(text: 'https://api.example.com/v1/items');
  final _hdrs = TextEditingController(text: 'Content-Type: application/json\nAuthorization: Bearer TOKEN');
  final _body = TextEditingController(text: '{\n  "name": "fahmtools",\n  "local": true\n}');

  @override
  void dispose() {
    _url.dispose();
    _hdrs.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hdrMap = <String, String>{};
    for (final line in _hdrs.text.split('\n')) {
      final idx = line.indexOf(':');
      if (idx > 0) hdrMap[line.substring(0, idx).trim()] = line.substring(idx + 1).trim();
    }
    final hasBody = !['GET', 'HEAD'].contains(_method) && _body.text.trim().isNotEmpty;
    final String out;
    if (_lang == 'curl') {
      final parts = ['curl -X $_method "${_url.text}"'];
      hdrMap.forEach((k, v) => parts.add('  -H "$k: $v"'));
      if (hasBody) parts.add("  -d '${_body.text.replaceAll("'", "'\\''")}'");
      out = parts.join(' \\\n');
    } else if (_lang == 'fetch') {
      final hJson = const JsonEncoder.withIndent('  ').convert(hdrMap);
      out = 'const res = await fetch(${jsonEncode(_url.text)}, {\n  method: ${jsonEncode(_method)},\n  headers: ${hJson.replaceAll('\n', '\n  ')}${hasBody ? ',\n  body: JSON.stringify(${_body.text})' : ''}\n});\nconst data = await res.json();';
    } else {
      final hJson = const JsonEncoder.withIndent('  ').convert(hdrMap);
      out = 'import requests\n\nres = requests.${_method.toLowerCase()}(\n  ${jsonEncode(_url.text)},\n  headers=${hJson.replaceAll('\n', '\n  ')}${hasBody ? ',\n  json=${_body.text}' : ''}\n)\nprint(res.json())';
    }

    return CanonToolScroll(
      children: [
        Row(
          children: [
            SizedBox(
              width: 112,
              child: DropdownButtonFormField<String>(
                initialValue: _method,
                items: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'HEAD'].map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                onChanged: (v) => setState(() => _method = v!),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _url, style: const TextStyle(fontFamily: 'monospace', fontSize: 13), onChanged: (_) => setState(() {}))),
          ],
        ),
        CanonPanel(title: 'Headers', child: TextField(controller: _hdrs, maxLines: 3, style: const TextStyle(fontFamily: 'monospace', fontSize: 12), onChanged: (_) => setState(() {}))),
        if (!['GET', 'HEAD'].contains(_method))
          CanonPanel(title: 'JSON Body', child: TextField(controller: _body, maxLines: 4, style: const TextStyle(fontFamily: 'monospace', fontSize: 12), onChanged: (_) => setState(() {}))),
        CanonSegmented<String>(
          options: const [('curl', 'cURL'), ('fetch', 'fetch()'), ('py', 'Python')],
          selected: _lang,
          onChanged: (v) => setState(() => _lang = v),
        ),
        CanonPanel(title: 'Snippet', child: CanonCodeBox(text: out)),
        CanonCopyBar(value: out, label: 'Copy Snippet'),
      ],
    );
  }
}

// 3. TAILWIND CHEAT SHEET
const _kTwEntries = <(String, String, String)>[
  ('Layout', 'flex', 'display: flex'),
  ('Layout', 'grid', 'display: grid'),
  ('Layout', 'grid-cols-2', 'grid-template-columns: repeat(2, minmax(0, 1fr))'),
  ('Layout', 'items-center', 'align-items: center'),
  ('Layout', 'justify-between', 'justify-content: space-between'),
  ('Layout', 'gap-4', 'gap: 1rem (16px)'),
  ('Spacing', 'p-4', 'padding: 1rem (16px)'),
  ('Spacing', 'px-6', 'padding-inline: 1.5rem (24px)'),
  ('Spacing', 'py-2', 'padding-block: 0.5rem (8px)'),
  ('Spacing', 'm-auto', 'margin: auto'),
  ('Spacing', 'space-y-4', 'margin-top: 1rem between children'),
  ('Sizing', 'w-full', 'width: 100%'),
  ('Sizing', 'h-screen', 'height: 100vh'),
  ('Sizing', 'max-w-xl', 'max-width: 36rem (576px)'),
  ('Type', 'text-sm / base / lg / xl', '0.875 / 1 / 1.125 / 1.25rem'),
  ('Type', 'font-bold', 'font-weight: 700'),
  ('Type', 'tracking-wide', 'letter-spacing: 0.025em'),
  ('Type', 'truncate', 'overflow: hidden; text-overflow: ellipsis; nowrap'),
  ('Border', 'rounded-md / lg / full', '6px / 8px / 9999px'),
  ('Border', 'border / border-2', '1px / 2px solid'),
  ('FX', 'shadow-md', 'medium elevation drop shadow'),
  ('FX', 'opacity-50', 'opacity: 0.5'),
];

class TailwindCheatsheetTool extends StatefulWidget {
  const TailwindCheatsheetTool({super.key});
  @override
  State<TailwindCheatsheetTool> createState() => _TailwindCheatsheetToolState();
}

class _TailwindCheatsheetToolState extends State<TailwindCheatsheetTool> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final list = _kTwEntries.where((e) {
      if (_q.trim().isEmpty) return true;
      final s = _q.toLowerCase();
      return e.$1.toLowerCase().contains(s) || e.$2.toLowerCase().contains(s) || e.$3.toLowerCase().contains(s);
    }).toList();

    return CanonToolScroll(
      children: [
        TextField(decoration: const InputDecoration(hintText: 'Filter classes (e.g. flex, gap, text)...'), onChanged: (v) => setState(() => _q = v)),
        for (final item in list)
          InkWell(
            onTap: () => copyWithToast(context, item.$2, 'Copied ${item.$2}'),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: p.card, border: Border.all(color: p.border)),
              child: Row(
                children: [
                  CanonBadge(text: item.$1),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.$2, style: TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700, color: p.primary)),
                        Text(item.$3, style: TextStyle(fontSize: 12, color: p.mutedFg)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// 4. LINE HEIGHT CALCULATOR
class LineHeightCalcTool extends StatefulWidget {
  const LineHeightCalcTool({super.key});
  @override
  State<LineHeightCalcTool> createState() => _LineHeightCalcToolState();
}

class _LineHeightCalcToolState extends State<LineHeightCalcTool> {
  double _size = 16;
  double _ratio = 1.55;
  double _measure = 60;

  @override
  Widget build(BuildContext context) {
    final pxLine = (_size * _ratio).round();
    final css = 'font-size: ${_size.round()}px;\nline-height: ${_ratio.toStringAsFixed(2)};\nmax-width: ${_measure.round()}ch;';
    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Controls',
          child: Column(
            children: [
              Row(children: [const SizedBox(width: 90, child: Text('Font Size')), Expanded(child: Slider(min: 12, max: 36, value: _size, onChanged: (v) => setState(() => _size = v))), Text('${_size.round()}px', style: const TextStyle(fontFamily: 'monospace'))]),
              Row(children: [const SizedBox(width: 90, child: Text('Ratio')), Expanded(child: Slider(min: 1.0, max: 2.2, value: _ratio, onChanged: (v) => setState(() => _ratio = v))), Text(_ratio.toStringAsFixed(2), style: const TextStyle(fontFamily: 'monospace'))]),
              Row(children: [const SizedBox(width: 90, child: Text('Measure')), Expanded(child: Slider(min: 35, max: 85, value: _measure, onChanged: (v) => setState(() => _measure = v))), Text('${_measure.round()}ch', style: const TextStyle(fontFamily: 'monospace'))]),
            ],
          ),
        ),
        CanonStatGrid(stats: [('Computed Leading', '${pxLine}px'), ('Ratio', _ratio.toStringAsFixed(2))]),
        CanonPanel(
          title: 'Specimen',
          child: Text(
            'Good typography feels effortless. When vertical rhythm and line length align naturally, even technical prose stays calm and inviting to read.',
            style: TextStyle(fontSize: _size, height: _ratio),
          ),
        ),
        CanonPanel(title: 'CSS', child: CanonCodeBox(text: css)),
        CanonCopyBar(value: css, label: 'Copy CSS'),
      ],
    );
  }
}

// 5. TYPOGRAPHY CALCULATOR
class TypoCalcTool extends StatefulWidget {
  const TypoCalcTool({super.key});
  @override
  State<TypoCalcTool> createState() => _TypoCalcToolState();
}

class _TypoCalcToolState extends State<TypoCalcTool> {
  final _ctrl = TextEditingController(text: '16');
  String _unit = 'px';
  static const _toPx = {'px': 1.0, 'pt': 96 / 72, 'pc': 16.0, 'in': 96.0, 'cm': 96 / 2.54, 'mm': 96 / 25.4, 'rem': 16.0, 'em': 16.0};

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final val = double.tryParse(_ctrl.text) ?? 0;
    final px = val * (_toPx[_unit] ?? 1);
    return CanonToolScroll(
      children: [
        Row(
          children: [
            Expanded(child: TextField(controller: _ctrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), style: const TextStyle(fontFamily: 'monospace', fontSize: 22), onChanged: (_) => setState(() {}))),
            const SizedBox(width: 8),
            SizedBox(
              width: 96,
              child: DropdownButtonFormField<String>(
                initialValue: _unit,
                items: _toPx.keys.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
                onChanged: (v) => setState(() => _unit = v!),
              ),
            ),
          ],
        ),
        CanonStatGrid(
          stats: [
            for (final e in _toPx.entries)
              (e.key, (px / e.value).toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '')),
          ],
        ),
      ],
    );
  }
}

// 6. LARGE TYPE
class LargeTypeTool extends StatefulWidget {
  const LargeTypeTool({super.key});
  @override
  State<LargeTypeTool> createState() => _LargeTypeToolState();
}

class _LargeTypeToolState extends State<LargeTypeTool> {
  final _ctrl = TextEditingController(text: 'HELLO!');
  double _size = 86;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        TextField(controller: _ctrl, decoration: const InputDecoration(hintText: 'Display text...'), onChanged: (_) => setState(() {})),
        Slider(min: 28, max: 160, value: _size, onChanged: (v) => setState(() => _size = v)),
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 320),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: p.primary, border: Border.all(color: p.borderStrong)),
          alignment: Alignment.center,
          child: Text(
            _ctrl.text,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: _size, fontWeight: FontWeight.w800, fontStyle: FontStyle.italic, color: p.primaryFg, height: 1.05),
          ),
        ),
      ],
    );
  }
}

// 7. UNICODE INSPECTOR
class UnicodeInspectorTool extends StatefulWidget {
  const UnicodeInspectorTool({super.key});
  @override
  State<UnicodeInspectorTool> createState() => _UnicodeInspectorToolState();
}

class _UnicodeInspectorToolState extends State<UnicodeInspectorTool> {
  final _ctrl = TextEditingController(text: 'Hi\u200Bthere! — “quoted” ✨');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final runes = _ctrl.text.runes.toList();
    final hidden = runes.where((r) => r == 0x200B || r == 0x200C || r == 0x200D || r == 0xFEFF || r == 0x00A0).length;
    final nonAscii = runes.where((r) => r > 127).length;
    final cleaned = String.fromCharCodes(runes.where((r) => ![0x200B, 0x200C, 0x200D, 0xFEFF].contains(r)));

    return CanonToolScroll(
      children: [
        TextField(controller: _ctrl, maxLines: 2, onChanged: (_) => setState(() {})),
        CanonStatGrid(
          columns: 3,
          stats: [('Codepoints', '${runes.length}'), ('Non-ASCII', '$nonAscii'), ('Hidden ZW', '$hidden')],
        ),
        CanonPanel(
          title: 'Character Breakdown',
          child: Column(
            children: [
              for (final r in runes.take(40))
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.border))),
                  child: Row(
                    children: [
                      SizedBox(width: 44, child: Text(r == 0x200B ? 'ZWSP' : (r < 32 ? 'CTL' : String.fromCharCode(r)), style: TextStyle(fontWeight: FontWeight.w700, color: r > 127 ? p.primary : p.fg))),
                      Text('U+${r.toRadixString(16).toUpperCase().padLeft(4, '0')}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                      const Spacer(),
                      CanonBadge(text: r == 0x200B || r == 0xFEFF ? 'Hidden' : (r > 127 ? 'Non-ASCII' : 'ASCII'), tone: r == 0x200B || r == 0xFEFF ? p.destructive : (r > 127 ? p.warning : p.mutedFg)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        CanonCopyBar(value: cleaned, label: 'Copy Cleaned'),
      ],
    );
  }
}

// 8. GLYPH BROWSER
const _kGlyphGroups = <(String, String)>[
  ('Arrows', '← ↑ → ↓ ↔ ↕ ↖ ↗ ↘ ↙ ⇐ ⇑ ⇒ ⇓ ⇔ ↺ ↻ ↵ ⇥'),
  ('Math', '± × ÷ ≠ ≈ ≤ ≥ ∞ √ ∑ ∏ ∫ ∂ ∆ ∇ ∈ ∉ ∩ ∪ ∅ ° ′ ″'),
  ('Currency', '\$ € £ ¥ ₹ ৳ ¢ ₿ ₩ ₽ ₪ ₫ ฿ ₺ ₱'),
  ('Punctuation', '— – … • · « » ‹ › “ ” ‘ ’ † ‡ § ¶ № © ® ™'),
  ('Shapes', '■ □ ▲ △ ▼ ▽ ◆ ◇ ● ○ ★ ☆ ♠ ♣ ♥ ♦ ☀ ☁ ☂'),
  ('Box', '─ │ ┌ ┐ └ ┘ ├ ┤ ┬ ┴ ┼ ═ ║ ╔ ╗ ╚ ╝ ░ ▒ ▓ █'),
];

class GlyphBrowserTool extends StatelessWidget {
  const GlyphBrowserTool({super.key});

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        for (final g in _kGlyphGroups)
          CanonPanel(
            title: g.$1,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: g.$2.split(' ').map((ch) {
                return InkWell(
                  onTap: () => copyWithToast(context, ch, 'Copied "$ch"'),
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: p.bg, border: Border.all(color: p.borderStrong)),
                    child: Text(ch, style: const TextStyle(fontSize: 20)),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }
}
