import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../theme/canon_theme.dart';
import '../utils/helpers.dart';
import '../widgets/canon_widgets.dart';

// 1. GRADIENT GENERATOR
class GradientGennyTool extends StatefulWidget {
  const GradientGennyTool({super.key});
  @override
  State<GradientGennyTool> createState() => _GradientGennyToolState();
}

class _GradientGennyToolState extends State<GradientGennyTool> {
  String _type = 'linear';
  double _angle = 135;
  final List<(Color, double)> _stops = [
    (const Color(0xFFDF5A2B), 0),
    (const Color(0xFFF5C04E), 55),
    (const Color(0xFF1B5288), 100),
  ];

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final stopStr = _stops.map((s) => '${colorToHex(s.$1)} ${s.$2.round()}%').join(', ');
    final css = _type == 'linear'
        ? 'background: linear-gradient(${_angle.round()}deg, $stopStr);'
        : _type == 'radial'
            ? 'background: radial-gradient(circle, $stopStr);'
            : 'background: conic-gradient(from ${_angle.round()}deg, $stopStr);';

    final colors = _stops.map((s) => s.$1).toList();
    final frac = _stops.map((s) => s.$2 / 100).toList();
    final rad = _angle * pi / 180;
    final grad = _type == 'radial'
        ? RadialGradient(colors: colors, stops: frac)
        : _type == 'conic'
            ? SweepGradient(colors: [...colors, colors.first], transform: GradientRotation(rad))
            : LinearGradient(
                begin: Alignment(-cos(rad), -sin(rad)),
                end: Alignment(cos(rad), sin(rad)),
                colors: colors,
                stops: frac,
              );

    return CanonToolScroll(
      children: [
        Container(
          height: 170,
          decoration: BoxDecoration(gradient: grad, border: Border.all(color: p.borderStrong)),
        ),
        CanonSegmented<String>(
          options: const [('linear', 'Linear'), ('radial', 'Radial'), ('conic', 'Conic')],
          selected: _type,
          onChanged: (v) => setState(() => _type = v),
        ),
        if (_type != 'radial')
          CanonPanel(
            title: 'Angle · ${_angle.round()}°',
            child: Slider(min: 0, max: 360, value: _angle, onChanged: (v) => setState(() => _angle = v)),
          ),
        CanonPanel(
          title: 'Colour Stops',
          child: Column(
            children: [
              for (var i = 0; i < _stops.length; i++)
                Row(
                  children: [
                    Container(width: 24, height: 24, color: _stops[i].$1),
                    const SizedBox(width: 8),
                    SizedBox(width: 68, child: Text(colorToHex(_stops[i].$1), style: const TextStyle(fontFamily: 'monospace', fontSize: 12))),
                    Expanded(
                      child: Slider(
                        min: 0,
                        max: 100,
                        value: _stops[i].$2,
                        onChanged: (v) => setState(() => _stops[i] = (_stops[i].$1, v)),
                      ),
                    ),
                    SizedBox(width: 34, child: Text('${_stops[i].$2.round()}%', style: const TextStyle(fontFamily: 'monospace', fontSize: 11))),
                  ],
                ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: () {
                  final rng = Random();
                  setState(() {
                    for (var i = 0; i < _stops.length; i++) {
                      final c = HSLColor.fromAHSL(1, rng.nextDouble() * 360, 0.72, 0.52).toColor();
                      _stops[i] = (c, _stops[i].$2);
                    }
                  });
                },
                icon: const Icon(Icons.shuffle, size: 16),
                label: const Text('Randomise Stops'),
              ),
            ],
          ),
        ),
        CanonPanel(title: 'CSS Output', child: CanonCodeBox(text: css)),
        CanonCopyBar(value: css, label: 'Copy CSS'),
      ],
    );
  }
}

// 2. HARMONY GENERATOR
class HarmonyGennyTool extends StatefulWidget {
  const HarmonyGennyTool({super.key});
  @override
  State<HarmonyGennyTool> createState() => _HarmonyGennyToolState();
}

class _HarmonyGennyToolState extends State<HarmonyGennyTool> {
  final _ctrl = TextEditingController(text: '#DF5A2B');
  String _scheme = 'triadic';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final base = parseHexColor(_ctrl.text) ?? const Color(0xFFDF5A2B);
    final hsl = HSLColor.fromColor(base);
    final colors = switch (_scheme) {
      'comp' => [0, 180].map((d) => HSLColor.fromAHSL(1, (hsl.hue + d) % 360, hsl.saturation, hsl.lightness).toColor()).toList(),
      'analog' => [-30, 0, 30].map((d) => HSLColor.fromAHSL(1, (hsl.hue + d + 360) % 360, hsl.saturation, hsl.lightness).toColor()).toList(),
      'split' => [0, 150, 210].map((d) => HSLColor.fromAHSL(1, (hsl.hue + d) % 360, hsl.saturation, hsl.lightness).toColor()).toList(),
      'tetrad' => [0, 90, 180, 270].map((d) => HSLColor.fromAHSL(1, (hsl.hue + d) % 360, hsl.saturation, hsl.lightness).toColor()).toList(),
      'mono' => [0.22, 0.36, 0.50, 0.66, 0.82].map((l) => HSLColor.fromAHSL(1, hsl.hue, hsl.saturation, l).toColor()).toList(),
      _ => [0, 120, 240].map((d) => HSLColor.fromAHSL(1, (hsl.hue + d) % 360, hsl.saturation, hsl.lightness).toColor()).toList(),
    };
    final listText = colors.map(colorToHex).join(', ');

    return CanonToolScroll(
      children: [
        TextField(controller: _ctrl, style: const TextStyle(fontFamily: 'monospace', fontSize: 18), decoration: const InputDecoration(labelText: 'Base HEX'), onChanged: (_) => setState(() {})),
        CanonSegmented<String>(
          options: const [('comp', 'Comp'), ('analog', 'Analog'), ('triadic', 'Triad'), ('split', 'Split'), ('tetrad', 'Tetrad'), ('mono', 'Mono')],
          selected: _scheme,
          onChanged: (v) => setState(() => _scheme = v),
        ),
        for (final c in colors)
          InkWell(
            onTap: () => copyWithToast(context, colorToHex(c), 'Copied ${colorToHex(c)}'),
            child: Container(
              height: 58,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(color: c, border: Border.all(color: p.borderStrong)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(colorToHex(c), style: TextStyle(fontFamily: 'monospace', fontSize: 18, fontWeight: FontWeight.w700, color: idealOnColor(c))),
                  Text('Tap to copy', style: TextStyle(fontSize: 12, color: idealOnColor(c).withValues(alpha: 0.8))),
                ],
              ),
            ),
          ),
        CanonCopyBar(value: listText, label: 'Copy All HEX'),
      ],
    );
  }
}

// 3. COLOUR ATLAS
class ColourAtlasTool extends StatefulWidget {
  const ColourAtlasTool({super.key});
  @override
  State<ColourAtlasTool> createState() => _ColourAtlasToolState();
}

class _ColourAtlasToolState extends State<ColourAtlasTool> {
  final _ctrl = TextEditingController(text: '#DF5A2B');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = parseHexColor(_ctrl.text) ?? const Color(0xFFDF5A2B);
    final hex = colorToHex(c);
    final hsl = HSLColor.fromColor(c);
    final cmyk = colorToCmyk(c);
    final oklch = colorToOklch(c);
    final vsWhite = wcagContrast(c, Colors.white);
    final vsBlack = wcagContrast(c, Colors.black);
    final shades = [0.92, 0.78, 0.64, 0.50, 0.36, 0.22, 0.12]
        .map((l) => HSLColor.fromAHSL(1, hsl.hue, hsl.saturation, l).toColor())
        .toList();

    return CanonToolScroll(
      children: [
        Container(
          height: 110,
          color: c,
          padding: const EdgeInsets.all(14),
          alignment: Alignment.bottomLeft,
          child: Text(hex, style: TextStyle(fontFamily: 'monospace', fontSize: 28, fontWeight: FontWeight.w700, color: idealOnColor(c))),
        ),
        TextField(controller: _ctrl, style: const TextStyle(fontFamily: 'monospace', fontSize: 18), decoration: const InputDecoration(labelText: 'Inspect HEX'), onChanged: (_) => setState(() {})),
        CanonStatGrid(
          stats: [
            ('RGB', '${(c.r * 255).round()}, ${(c.g * 255).round()}, ${(c.b * 255).round()}'),
            ('HSL', '${hsl.hue.round()}° ${(hsl.saturation * 100).round()}% ${(hsl.lightness * 100).round()}%'),
            ('CMYK', '${cmyk[0]} ${cmyk[1]} ${cmyk[2]} ${cmyk[3]}'),
            ('OKLCH', '${oklch[0].toStringAsFixed(0)}% ${oklch[1].toStringAsFixed(2)} ${oklch[2].round()}'),
            ('vs White', '${vsWhite.toStringAsFixed(2)}:1'),
            ('vs Black', '${vsBlack.toStringAsFixed(2)}:1'),
          ],
        ),
        CanonPanel(
          title: 'Lightness Ramp',
          padding: EdgeInsets.zero,
          child: Row(
            children: [
              for (final s in shades)
                Expanded(
                  child: InkWell(
                    onTap: () => copyWithToast(context, colorToHex(s)),
                    child: Container(height: 54, color: s),
                  ),
                ),
            ],
          ),
        ),
        CanonCopyBar(value: hex, label: 'Copy HEX'),
      ],
    );
  }
}

// 4. COLOUR BLINDNESS SIMULATOR
class ColorblindSimTool extends StatefulWidget {
  const ColorblindSimTool({super.key});
  @override
  State<ColorblindSimTool> createState() => _ColorblindSimToolState();
}

class _ColorblindSimToolState extends State<ColorblindSimTool> {
  String _mode = 'deut';
  static const _swatches = [
    Color(0xFFDF5A2B),
    Color(0xFF1E6626),
    Color(0xFF1B5288),
    Color(0xFFF5C04E),
    Color(0xFFB02A46),
    Color(0xFFFAF6F1),
  ];

  Color _sim(Color c, String m) {
    final mat = switch (m) {
      'prot' => [0.567, 0.433, 0.0, 0.558, 0.442, 0.0, 0.0, 0.242, 0.758],
      'deut' => [0.625, 0.375, 0.0, 0.700, 0.300, 0.0, 0.0, 0.300, 0.700],
      'trit' => [0.950, 0.050, 0.0, 0.0, 0.433, 0.567, 0.0, 0.475, 0.525],
      _ => [0.299, 0.587, 0.114, 0.299, 0.587, 0.114, 0.299, 0.587, 0.114],
    };
    final r = c.r * 255, g = c.g * 255, b = c.b * 255;
    return Color.fromARGB(
      255,
      (r * mat[0] + g * mat[1] + b * mat[2]).round().clamp(0, 255),
      (r * mat[3] + g * mat[4] + b * mat[5]).round().clamp(0, 255),
      (r * mat[6] + g * mat[7] + b * mat[8]).round().clamp(0, 255),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CanonToolScroll(
      children: [
        CanonSegmented<String>(
          options: const [('prot', 'Protan'), ('deut', 'Deutan'), ('trit', 'Tritan'), ('achr', 'Mono')],
          selected: _mode,
          onChanged: (v) => setState(() => _mode = v),
        ),
        CanonPanel(
          title: 'Original Swatches',
          padding: EdgeInsets.zero,
          child: Row(children: [for (final c in _swatches) Expanded(child: Container(height: 82, color: c))]),
        ),
        CanonPanel(
          title: 'Simulated Vision',
          padding: EdgeInsets.zero,
          child: Row(children: [for (final c in _swatches) Expanded(child: Container(height: 82, color: _sim(c, _mode)))]),
        ),
        CanonPanel(
          title: 'Hex Comparison',
          child: Column(
            children: [
              for (final c in _swatches)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(children: [Container(width: 18, height: 18, color: c), const SizedBox(width: 8), Text(colorToHex(c), style: const TextStyle(fontFamily: 'monospace'))]),
                      const Text('→'),
                      Row(children: [Text(colorToHex(_sim(c, _mode)), style: const TextStyle(fontFamily: 'monospace')), const SizedBox(width: 8), Container(width: 18, height: 18, color: _sim(c, _mode))]),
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

// 5. PALETTE COLLECTION
const _kCuratedPalettes = <(String, List<int>)>[
  ('FahmTools Brand', [0xFF0F141D, 0xFF1D2534, 0xFFDF5A2B, 0xFFF5C04E, 0xFFFAF6F1]),
  ('Blueprint Studio', [0xFF08131F, 0xFF1B5288, 0xFF72B6EC, 0xFFD6E3F0, 0xFFF3F6FA]),
  ('Archival Forest', [0xFF14270F, 0xFF1E6626, 0xFF6E9463, 0xFFC2AD61, 0xFFFAF5E6]),
  ('Risograph Zine', [0xFF2C1419, 0xFFB02A46, 0xFFEB768C, 0xFFF0E1DA, 0xFFFAF2EE]),
  ('Warm Espresso', [0xFF24160F, 0xFF6E3B23, 0xFFB96F08, 0xFFE3C8A8, 0xFFFBF5EC]),
  ('Nordic Slate', [0xFF1A202C, 0xFF2D3748, 0xFF4A5568, 0xFFCBD5E0, 0xFFF7FAFC]),
];

class PaletteCollectionTool extends StatelessWidget {
  const PaletteCollectionTool({super.key});

  @override
  Widget build(BuildContext context) {
    return CanonToolScroll(
      children: [
        for (final pal in _kCuratedPalettes)
          CanonPanel(
            title: pal.$1,
            trailing: InkWell(
              onTap: () => copyWithToast(context, pal.$2.map((c) => colorToHex(Color(c))).join(', ')),
              child: const CanonBadge(text: 'Copy All'),
            ),
            padding: EdgeInsets.zero,
            child: Row(
              children: [
                for (final hex in pal.$2)
                  Expanded(
                    child: InkWell(
                      onTap: () => copyWithToast(context, colorToHex(Color(hex)), 'Copied ${colorToHex(Color(hex))}'),
                      child: Container(
                        height: 62,
                        color: Color(hex),
                        alignment: Alignment.bottomCenter,
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          colorToHex(Color(hex)).substring(1),
                          style: TextStyle(fontFamily: 'monospace', fontSize: 9, fontWeight: FontWeight.w700, color: idealOnColor(Color(hex))),
                        ),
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
