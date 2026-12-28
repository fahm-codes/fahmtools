import 'dart:convert';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../theme/canon_theme.dart';
import '../utils/helpers.dart';
import '../widgets/canon_widgets.dart';

// 1. COLOUR CONVERTER
class ColourConverterTool extends StatefulWidget {
  const ColourConverterTool({super.key});
  @override
  State<ColourConverterTool> createState() => _ColourConverterToolState();
}

class _ColourConverterToolState extends State<ColourConverterTool> {
  Color _color = const Color(0xFF1B5288);
  late final _hexCtrl = TextEditingController(text: '#1B5288');

  @override
  void dispose() {
    _hexCtrl.dispose();
    super.dispose();
  }

  void _syncHex(Color c) {
    setState(() {
      _color = c;
      _hexCtrl.text = colorToHex(c);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final r = (_color.r * 255).round();
    final g = (_color.g * 255).round();
    final b = (_color.b * 255).round();
    final hsl = HSLColor.fromColor(_color);
    final hsv = HSVColor.fromColor(_color);
    final cmyk = colorToCmyk(_color);
    final oklch = colorToOklch(_color);
    final on = idealOnColor(_color);
    final hex = colorToHex(_color);

    final rows = [
      ('HEX', hex),
      ('RGB', 'rgb($r, $g, $b)'),
      ('HSL', 'hsl(${hsl.hue.round()}deg ${(hsl.saturation * 100).round()}% ${(hsl.lightness * 100).round()}%)'),
      ('HSV', 'hsv(${hsv.hue.round()}, ${(hsv.saturation * 100).round()}%, ${(hsv.value * 100).round()}%)'),
      ('CMYK', 'cmyk(${cmyk[0]}%, ${cmyk[1]}%, ${cmyk[2]}%, ${cmyk[3]}%)'),
      ('OKLCH', 'oklch(${oklch[0].toStringAsFixed(1)}% ${oklch[1].toStringAsFixed(3)} ${oklch[2].round()})'),
    ];

    return CanonToolScroll(
      children: [
        Container(
          height: 120,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: _color, border: Border.all(color: p.borderStrong)),
          alignment: Alignment.bottomLeft,
          child: Text(hex, style: TextStyle(fontFamily: 'monospace', fontSize: 28, fontWeight: FontWeight.w700, color: on)),
        ),
        TextField(
          controller: _hexCtrl,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 18, fontWeight: FontWeight.w700),
          decoration: const InputDecoration(labelText: 'HEX Colour'),
          onChanged: (v) {
            final parsed = parseHexColor(v);
            if (parsed != null) setState(() => _color = parsed);
          },
        ),
        CanonPanel(
          title: 'RGB Channels',
          child: Column(
            children: [
              Row(children: [
                SizedBox(width: 24, child: Text('R', style: TextStyle(fontWeight: FontWeight.w700, color: p.fg))),
                Expanded(child: Slider(min: 0, max: 255, value: r.toDouble(), onChanged: (v) => _syncHex(Color.fromARGB(255, v.round(), g, b)))),
                SizedBox(width: 34, child: Text('$r', style: const TextStyle(fontFamily: 'monospace'))),
              ]),
              Row(children: [
                SizedBox(width: 24, child: Text('G', style: TextStyle(fontWeight: FontWeight.w700, color: p.fg))),
                Expanded(child: Slider(min: 0, max: 255, value: g.toDouble(), onChanged: (v) => _syncHex(Color.fromARGB(255, r, v.round(), b)))),
                SizedBox(width: 34, child: Text('$g', style: const TextStyle(fontFamily: 'monospace'))),
              ]),
              Row(children: [
                SizedBox(width: 24, child: Text('B', style: TextStyle(fontWeight: FontWeight.w700, color: p.fg))),
                Expanded(child: Slider(min: 0, max: 255, value: b.toDouble(), onChanged: (v) => _syncHex(Color.fromARGB(255, r, g, v.round())))),
                SizedBox(width: 34, child: Text('$b', style: const TextStyle(fontFamily: 'monospace'))),
              ]),
            ],
          ),
        ),
        for (final row in rows)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.border)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(row.$1, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: p.mutedFg)),
                      Text(row.$2, style: const TextStyle(fontFamily: 'monospace', fontSize: 14, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                OutlinedButton(onPressed: () => copyWithToast(context, row.$2, 'Copied ${row.$1}'), child: const Text('Copy')),
              ],
            ),
          ),
      ],
    );
  }
}

// 2. CONTRAST CHECKER
class ContrastCheckerTool extends StatefulWidget {
  const ContrastCheckerTool({super.key});
  @override
  State<ContrastCheckerTool> createState() => _ContrastCheckerToolState();
}

class _ContrastCheckerToolState extends State<ContrastCheckerTool> {
  final _fgCtrl = TextEditingController(text: '#0F2035');
  final _bgCtrl = TextEditingController(text: '#F3F6FA');

  @override
  void dispose() {
    _fgCtrl.dispose();
    _bgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final fg = parseHexColor(_fgCtrl.text) ?? p.fg;
    final bg = parseHexColor(_bgCtrl.text) ?? p.bg;
    final ratio = wcagContrast(fg, bg);

    return CanonToolScroll(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _fgCtrl,
                style: const TextStyle(fontFamily: 'monospace'),
                decoration: const InputDecoration(labelText: 'Foreground HEX'),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _bgCtrl,
                style: const TextStyle(fontFamily: 'monospace'),
                decoration: const InputDecoration(labelText: 'Background HEX'),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        OutlinedButton.icon(
          onPressed: () => setState(() {
            final tmp = _fgCtrl.text;
            _fgCtrl.text = _bgCtrl.text;
            _bgCtrl.text = tmp;
          }),
          icon: const Icon(Icons.swap_horiz, size: 18),
          label: const Text('Swap Colours'),
        ),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: bg, border: Border.all(color: p.borderStrong)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('The quick brown fox jumps', style: TextStyle(color: fg, fontSize: 22, fontWeight: FontWeight.w700, fontStyle: FontStyle.italic)),
              const SizedBox(height: 6),
              Text('Clear legibility is the foundation of honest, calm tools that run locally.', style: TextStyle(color: fg, fontSize: 14)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: p.card, border: Border.all(color: p.border)),
          alignment: Alignment.center,
          child: Column(
            children: [
              Text('CONTRAST RATIO', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.mutedFg)),
              Text(
                '${ratio.toStringAsFixed(2)}:1',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 40,
                  fontWeight: FontWeight.w700,
                  color: ratio >= 4.5 ? p.success : (ratio >= 3 ? p.warning : p.destructive),
                ),
              ),
            ],
          ),
        ),
        CanonStatGrid(
          stats: [
            ('AA Normal (4.5)', ratio >= 4.5 ? 'PASS' : 'FAIL'),
            ('AA Large (3.0)', ratio >= 3.0 ? 'PASS' : 'FAIL'),
            ('AAA Normal (7.0)', ratio >= 7.0 ? 'PASS' : 'FAIL'),
            ('AAA Large (4.5)', ratio >= 4.5 ? 'PASS' : 'FAIL'),
          ],
        ),
      ],
    );
  }
}

// 3. PALETTE GENERATOR
class PaletteGeneratorTool extends StatefulWidget {
  const PaletteGeneratorTool({super.key});
  @override
  State<PaletteGeneratorTool> createState() => _PaletteGeneratorToolState();
}

class _PaletteGeneratorToolState extends State<PaletteGeneratorTool> {
  final _rng = Random();
  final _colors = [
    const Color(0xFF0F2035),
    const Color(0xFF1B5288),
    const Color(0xFF5A8BB8),
    const Color(0xFFD5A03A),
    const Color(0xFFF3F6FA),
  ];
  final _locked = [false, false, false, false, false];

  void _randomize() {
    final baseHue = _rng.nextDouble() * 360;
    setState(() {
      for (var i = 0; i < 5; i++) {
        if (_locked[i]) continue;
        final h = (baseHue + i * 28 + _rng.nextDouble() * 18) % 360;
        final s = 0.35 + _rng.nextDouble() * 0.35;
        final l = (0.16 + i * 0.17).clamp(0.12, 0.94);
        _colors[i] = HSLColor.fromAHSL(1, h, s, l).toColor();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final css = ':root {\n${[for (var i = 0; i < 5; i++) '  --color-${i + 1}: ${colorToHex(_colors[i])};'].join('\n')}\n}';

    return CanonToolScroll(
      children: [
        for (var i = 0; i < 5; i++)
          InkWell(
            onTap: () => copyWithToast(context, colorToHex(_colors[i]), 'Copied ${colorToHex(_colors[i])}'),
            child: Container(
              height: 68,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(color: _colors[i], border: Border.all(color: p.borderStrong)),
              child: Row(
                children: [
                  Text(
                    colorToHex(_colors[i]),
                    style: TextStyle(fontFamily: 'monospace', fontSize: 19, fontWeight: FontWeight.w700, color: idealOnColor(_colors[i])),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(_locked[i] ? Icons.lock : Icons.lock_open, color: idealOnColor(_colors[i])),
                    onPressed: () => setState(() => _locked[i] = !_locked[i]),
                  ),
                ],
              ),
            ),
          ),
        CanonPanel(title: 'CSS Variables', child: CanonCodeBox(text: css)),
        CanonCopyBar(
          value: css,
          label: 'Copy CSS',
          secondaryLabel: 'Generate New',
          onSecondary: _randomize,
        ),
      ],
    );
  }
}

// 4. TAILWIND SHADES
class TailwindShadesTool extends StatefulWidget {
  const TailwindShadesTool({super.key});
  @override
  State<TailwindShadesTool> createState() => _TailwindShadesToolState();
}

class _TailwindShadesToolState extends State<TailwindShadesTool> {
  final _hexCtrl = TextEditingController(text: '#1B5288');
  final _nameCtrl = TextEditingController(text: 'brand');

  @override
  void dispose() {
    _hexCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = parseHexColor(_hexCtrl.text) ?? const Color(0xFF1B5288);
    final hsl = HSLColor.fromColor(base);
    const steps = [(50, 0.96), (100, 0.91), (200, 0.82), (300, 0.70), (400, 0.56), (500, 0.44), (600, 0.35), (700, 0.27), (800, 0.20), (900, 0.14), (950, 0.09)];
    final name = _nameCtrl.text.trim().isEmpty ? 'brand' : _nameCtrl.text.trim();
    final scale = steps.map((s) {
      final col = HSLColor.fromAHSL(1, hsl.hue, (hsl.saturation + (s.$1 < 300 ? -0.06 : 0.04)).clamp(0, 1), s.$2).toColor();
      return (s.$1, col, colorToHex(col));
    }).toList();
    final css = scale.map((e) => '--color-$name-${e.$1}: ${e.$3};').join('\n');

    return CanonToolScroll(
      children: [
        Row(
          children: [
            Expanded(child: TextField(controller: _hexCtrl, style: const TextStyle(fontFamily: 'monospace'), decoration: const InputDecoration(labelText: 'Base HEX'), onChanged: (_) => setState(() {}))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Token Name'), onChanged: (_) => setState(() {}))),
          ],
        ),
        for (final e in scale)
          InkWell(
            onTap: () => copyWithToast(context, e.$3, 'Copied $name-${e.$1}'),
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              color: e.$2,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${e.$1}', style: TextStyle(fontWeight: FontWeight.w700, color: idealOnColor(e.$2))),
                  Text(e.$3, style: TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700, color: idealOnColor(e.$2))),
                ],
              ),
            ),
          ),
        CanonCopyBar(value: css, label: 'Copy CSS Tokens'),
      ],
    );
  }
}

// 5. WORD COUNTER
class WordCounterTool extends StatefulWidget {
  const WordCounterTool({super.key});
  @override
  State<WordCounterTool> createState() => _WordCounterToolState();
}

class _WordCounterToolState extends State<WordCounterTool> {
  final _ctrl = TextEditingController(
    text: 'fahmtools is a collection of small, low-stakes, local-first tools that run right on your phone.\n\nNo logins, no paywalls, no tracking.',
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = _ctrl.text;
    final words = t.trim().isEmpty ? <String>[] : t.trim().split(RegExp(r'\s+'));
    final sentences = t.split(RegExp(r'[.!?]+')).where((s) => s.trim().isNotEmpty).length;
    final paragraphs = t.split(RegExp(r'\n\s*\n')).where((s) => s.trim().isNotEmpty).length;
    final readMin = (words.length / 220).ceil();
    final speakMin = (words.length / 130).ceil();
    final freq = <String, int>{};
    for (final w in words) {
      final clean = w.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
      if (clean.length > 2) freq[clean] = (freq[clean] ?? 0) + 1;
    }
    final top = freq.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Text Input',
          child: TextField(controller: _ctrl, maxLines: 8, onChanged: (_) => setState(() {})),
        ),
        CanonStatGrid(
          stats: [
            ('Words', '${words.length}'),
            ('Characters', '${t.length}'),
            ('No Spaces', '${t.replaceAll(RegExp(r'\s'), '').length}'),
            ('Sentences', '$sentences'),
            ('Paragraphs', '$paragraphs'),
            ('Read / Speak', '${readMin}m / ${speakMin}m'),
          ],
        ),
        CanonPanel(
          title: 'Top Keywords',
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: top.take(8).map((e) => CanonBadge(text: '${e.key} · ${e.value}')).toList(),
          ),
        ),
      ],
    );
  }
}

// 6. TEXT DIFF (LCS)
class TextDiffTool extends StatefulWidget {
  const TextDiffTool({super.key});
  @override
  State<TextDiffTool> createState() => _TextDiffToolState();
}

class _TextDiffToolState extends State<TextDiffTool> {
  final _a = TextEditingController(text: 'name: delphitools\ntheme: forest\nlogins: false');
  final _b = TextEditingController(text: 'name: fahmtools\ntheme: blueprint\nlogins: false\nplatform: flutter');

  List<(String, String)> _diff(String aText, String bText) {
    final a = aText.split('\n');
    final b = bText.split('\n');
    final n = a.length, m = b.length;
    final dp = List.generate(n + 1, (_) => List.filled(m + 1, 0));
    for (var i = n - 1; i >= 0; i--) {
      for (var j = m - 1; j >= 0; j--) {
        dp[i][j] = a[i] == b[j] ? 1 + dp[i + 1][j + 1] : max(dp[i + 1][j], dp[i][j + 1]);
      }
    }
    final out = <(String, String)>[];
    var i = 0, j = 0;
    while (i < n && j < m) {
      if (a[i] == b[j]) {
        out.add((' ', a[i]));
        i++;
        j++;
      } else if (dp[i + 1][j] >= dp[i][j + 1]) {
        out.add(('-', a[i++]));
      } else {
        out.add(('+', b[j++]));
      }
    }
    while (i < n) {
      out.add(('-', a[i++]));
    }
    while (j < m) {
      out.add(('+', b[j++]));
    }
    return out;
  }

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final diff = _diff(_a.text, _b.text);
    final added = diff.where((d) => d.$1 == '+').length;
    final removed = diff.where((d) => d.$1 == '-').length;
    final unified = diff.map((d) => '${d.$1} ${d.$2}').join('\n');

    return CanonToolScroll(
      children: [
        CanonPanel(title: 'Original', child: TextField(controller: _a, maxLines: 4, style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5), onChanged: (_) => setState(() {}))),
        CanonPanel(title: 'Modified', child: TextField(controller: _b, maxLines: 4, style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5), onChanged: (_) => setState(() {}))),
        Row(
          children: [
            CanonBadge(text: '+$added added', tone: p.success),
            const SizedBox(width: 8),
            CanonBadge(text: '-$removed removed', tone: p.destructive),
          ],
        ),
        CanonPanel(
          title: 'Diff Output',
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final d in diff)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  color: d.$1 == '+'
                      ? p.success.withValues(alpha: 0.14)
                      : d.$1 == '-'
                          ? p.destructive.withValues(alpha: 0.14)
                          : Colors.transparent,
                  child: Text(
                    '${d.$1} ${d.$2}',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12.5,
                      color: d.$1 == '+' ? p.success : (d.$1 == '-' ? p.destructive : p.fg),
                    ),
                  ),
                ),
            ],
          ),
        ),
        CanonCopyBar(value: unified, label: 'Copy Unified Diff'),
      ],
    );
  }
}

// 7. PX TO REM
class PxToRemTool extends StatefulWidget {
  const PxToRemTool({super.key});
  @override
  State<PxToRemTool> createState() => _PxToRemToolState();
}

class _PxToRemToolState extends State<PxToRemTool> {
  double _px = 24;
  double _base = 16;

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final rem = _px / _base;
    final pt = _px * 0.75;
    const scale = [10, 12, 13, 14, 15, 16, 18, 20, 24, 28, 32, 40, 48, 64];

    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Pixels · ${_px.round()}px  /  Base · ${_base.round()}px',
          child: Column(
            children: [
              Slider(min: 4, max: 96, value: _px, onChanged: (v) => setState(() => _px = v.roundToDouble())),
              Slider(min: 8, max: 32, divisions: 24, value: _base, onChanged: (v) => setState(() => _base = v.roundToDouble())),
            ],
          ),
        ),
        CanonStatGrid(
          stats: [
            ('REM / EM', '${rem.toStringAsFixed(4).replaceFirst(RegExp(r'\.?0+$'), '')}rem'),
            ('Points (pt)', '${pt.toStringAsFixed(2)}pt'),
          ],
        ),
        CanonCopyBar(value: '${rem.toStringAsFixed(4).replaceFirst(RegExp(r'\.?0+$'), '')}rem', label: 'Copy REM'),
        CanonPanel(
          title: 'Quick Scale (base ${_base.round()}px)',
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final s in scale)
                InkWell(
                  onTap: () => setState(() => _px = s.toDouble()),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.border))),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${s}px', style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700)),
                        Text('${(s / _base).toStringAsFixed(4).replaceFirst(RegExp(r'\.?0+$'), '')}rem', style: TextStyle(fontFamily: 'monospace', color: p.primary)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// 8. TEXT SCRATCHPAD
class TextScratchpadTool extends StatefulWidget {
  const TextScratchpadTool({super.key});
  @override
  State<TextScratchpadTool> createState() => _TextScratchpadToolState();
}

class _TextScratchpadToolState extends State<TextScratchpadTool> {
  final _ctrl = TextEditingController(text: 'Banana\nApple\nCherry\nApple\nHello   World');

  void _apply(String Function(String) fn) {
    setState(() => _ctrl.text = fn(_ctrl.text));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CanonToolScroll(
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            OutlinedButton(onPressed: () => _apply((t) => t.toUpperCase()), child: const Text('UPPER')),
            OutlinedButton(onPressed: () => _apply((t) => t.toLowerCase()), child: const Text('lower')),
            OutlinedButton(
              onPressed: () => _apply((t) => t.replaceAllMapped(RegExp(r'\b\w'), (m) => m.group(0)!.toUpperCase())),
              child: const Text('Title Case'),
            ),
            OutlinedButton(
              onPressed: () => _apply((t) => t.toLowerCase().trim().replaceAll(RegExp(r'[^a-z0-9\s-]'), '').replaceAll(RegExp(r'\s+'), '-')),
              child: const Text('slugify'),
            ),
            OutlinedButton(onPressed: () => _apply((t) => t.split('\n').map((l) => l.trim()).join('\n')), child: const Text('Trim')),
            OutlinedButton(onPressed: () => _apply((t) => (t.split('\n')..sort()).join('\n')), child: const Text('Sort A–Z')),
            OutlinedButton(onPressed: () => _apply((t) => t.split('\n').toSet().join('\n')), child: const Text('Dedupe')),
            OutlinedButton(onPressed: () => _apply((t) => t.split('\n').where((l) => l.trim().isNotEmpty).join('\n')), child: const Text('No Blanks')),
            OutlinedButton(onPressed: () => _apply((t) => t.split('\n').reversed.join('\n')), child: const Text('Reverse')),
            OutlinedButton(onPressed: () => _apply((t) => jsonEncode(t)), child: const Text('JSON Esc')),
          ],
        ),
        CanonPanel(
          title: 'Scratchpad',
          child: TextField(controller: _ctrl, maxLines: 10, style: const TextStyle(fontFamily: 'monospace', fontSize: 13), onChanged: (_) => setState(() {})),
        ),
        CanonCopyBar(value: _ctrl.text),
      ],
    );
  }
}
