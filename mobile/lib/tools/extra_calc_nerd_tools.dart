import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../theme/canon_theme.dart';
import '../widgets/canon_widgets.dart';

// 1. GRAPH CALCULATOR (Interactive CustomPainter Plotter)
class _GraphPainter extends CustomPainter {
  _GraphPainter({required this.a, required this.b, required this.range, required this.bg, required this.grid, required this.axis, required this.c1, required this.c2});
  final double a, b, range;
  final Color bg, grid, axis, c1, c2;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = bg);
    final w = size.width, h = size.height;
    final yRange = range * (h / w);
    double px(double x) => ((x + range) / (range * 2)) * w;
    double py(double y) => h - ((y + yRange) / (yRange * 2)) * h;

    final gPaint = Paint()..color = grid..strokeWidth = 1;
    for (var x = -range.ceil(); x <= range.ceil(); x++) {
      canvas.drawLine(Offset(px(x.toDouble()), 0), Offset(px(x.toDouble()), h), gPaint);
    }
    for (var y = -yRange.ceil(); y <= yRange.ceil(); y++) {
      canvas.drawLine(Offset(0, py(y.toDouble())), Offset(w, py(y.toDouble())), gPaint);
    }
    final aPaint = Paint()..color = axis..strokeWidth = 1.8;
    canvas.drawLine(Offset(0, py(0)), Offset(w, py(0)), aPaint);
    canvas.drawLine(Offset(px(0), 0), Offset(px(0), h), aPaint);

    void plot(double Function(double) fn, Color color) {
      final path = Path();
      var started = false;
      for (var i = 0; i <= w; i += 2) {
        final x = (i / w) * range * 2 - range;
        final y = fn(x);
        if (!y.isFinite || y.abs() > yRange * 4) {
          started = false;
          continue;
        }
        if (!started) {
          path.moveTo(i.toDouble(), py(y));
          started = true;
        } else {
          path.lineTo(i.toDouble(), py(y));
        }
      }
      canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 2.6);
    }

    plot((x) => a * sin(x), c1);
    plot((x) => b * x * x - 2, c2);
  }

  @override
  bool shouldRepaint(covariant _GraphPainter old) => old.a != a || old.b != b || old.range != range || old.bg != bg;
}

class GraphCalcTool extends StatefulWidget {
  const GraphCalcTool({super.key});
  @override
  State<GraphCalcTool> createState() => _GraphCalcToolState();
}

class _GraphCalcToolState extends State<GraphCalcTool> {
  double _a = 2.0;
  double _b = 0.2;
  double _range = 8;

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        Container(
          height: 280,
          decoration: BoxDecoration(border: Border.all(color: p.borderStrong)),
          child: CustomPaint(
            painter: _GraphPainter(a: _a, b: _b, range: _range, bg: p.card, grid: p.border, axis: p.fg, c1: p.primary, c2: const Color(0xFF1B5288)),
            child: const SizedBox.expand(),
          ),
        ),
        CanonPanel(
          title: 'Curves',
          child: Column(
            children: [
              Row(children: [SizedBox(width: 96, child: Text('f(x) = a·sin(x)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.primary))), Expanded(child: Slider(min: -5, max: 5, value: _a, onChanged: (v) => setState(() => _a = v))), Text(_a.toStringAsFixed(1), style: const TextStyle(fontFamily: 'monospace'))]),
              Row(children: [const SizedBox(width: 96, child: Text('g(x) = b·x² - 2', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF1B5288)))), Expanded(child: Slider(min: -1, max: 1, value: _b, onChanged: (v) => setState(() => _b = v))), Text(_b.toStringAsFixed(2), style: const TextStyle(fontFamily: 'monospace'))]),
              Row(children: [const SizedBox(width: 96, child: Text('X Range')), Expanded(child: Slider(min: 2, max: 20, value: _range, onChanged: (v) => setState(() => _range = v))), Text('±${_range.round()}', style: const TextStyle(fontFamily: 'monospace'))]),
            ],
          ),
        ),
      ],
    );
  }
}

// 2. ALGEBRA CALCULATOR (Quadratic solver, derivative & prime factors)
class AlgebraCalcTool extends StatefulWidget {
  const AlgebraCalcTool({super.key});
  @override
  State<AlgebraCalcTool> createState() => _AlgebraCalcToolState();
}

class _AlgebraCalcToolState extends State<AlgebraCalcTool> {
  final _a = TextEditingController(text: '1');
  final _b = TextEditingController(text: '-5');
  final _c = TextEditingController(text: '6');
  final _n = TextEditingController(text: '360');

  List<int> _factors(int n) {
    var x = n.abs();
    if (x < 2) return [x];
    final out = <int>[];
    var d = 2;
    while (d * d <= x) {
      while (x % d == 0) {
        out.add(d);
        x ~/= d;
      }
      d++;
    }
    if (x > 1) out.add(x);
    return out;
  }

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    _c.dispose();
    _n.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = double.tryParse(_a.text) ?? 1;
    final b = double.tryParse(_b.text) ?? 0;
    final c = double.tryParse(_c.text) ?? 0;
    final disc = b * b - 4 * a * c;
    String roots;
    if (a == 0) {
      roots = b == 0 ? 'No variable x' : 'x = ${(-c / b).toStringAsFixed(4)}';
    } else if (disc >= 0) {
      final r1 = (-b + sqrt(disc)) / (2 * a);
      final r2 = (-b - sqrt(disc)) / (2 * a);
      roots = 'x₁ = ${r1.toStringAsFixed(4)},  x₂ = ${r2.toStringAsFixed(4)}';
    } else {
      final re = (-b / (2 * a)).toStringAsFixed(3);
      final im = (sqrt(-disc) / (2 * a)).toStringAsFixed(3);
      roots = 'x = $re ± ${im}i';
    }
    final deriv = '${2 * a}x + $b';
    final nv = (int.tryParse(_n.text) ?? 0).clamp(0, 100000000);
    final facts = _factors(nv).join(' × ');

    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Quadratic: ax² + bx + c = 0',
          child: Row(
            children: [
              Expanded(child: TextField(controller: _a, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true), decoration: const InputDecoration(labelText: 'a'), onChanged: (_) => setState(() {}))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _b, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true), decoration: const InputDecoration(labelText: 'b'), onChanged: (_) => setState(() {}))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _c, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true), decoration: const InputDecoration(labelText: 'c'), onChanged: (_) => setState(() {}))),
            ],
          ),
        ),
        CanonStatGrid(columns: 1, stats: [('Roots', roots), ('Derivative d/dx', deriv), ('Discriminant (b²−4ac)', disc.toStringAsFixed(2))]),
        CanonPanel(
          title: 'Prime Factorisation',
          child: Column(
            children: [
              TextField(controller: _n, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Integer'), onChanged: (_) => setState(() {})),
              const SizedBox(height: 8),
              CanonCodeBox(text: '$nv = $facts'),
            ],
          ),
        ),
      ],
    );
  }
}

// 3. EXPRESSION BUILDER (LaTeX keypad)
class ExpressionBuilderTool extends StatefulWidget {
  const ExpressionBuilderTool({super.key});
  @override
  State<ExpressionBuilderTool> createState() => _ExpressionBuilderToolState();
}

class _ExpressionBuilderToolState extends State<ExpressionBuilderTool> {
  final _ctrl = TextEditingController(text: r'\frac{-b \pm \sqrt{b^2 - 4ac}}{2a}');
  static const _keys = [
    r'\frac{a}{b}', r'\sqrt{x}', r'x^{2}', r'x_{n}',
    r'\sum_{i=1}^{n}', r'\int_{a}^{b}', r'\lim_{x\to 0}', r'\pi',
    r'\alpha', r'\beta', r'\theta', r'\infty',
    r'\pm', r'\leq', r'\geq', r'\neq',
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CanonToolScroll(
      children: [
        CanonPanel(title: 'LaTeX Expression', child: TextField(controller: _ctrl, maxLines: 3, style: const TextStyle(fontFamily: 'monospace', fontSize: 16), onChanged: (_) => setState(() {}))),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _keys.map((k) => OutlinedButton(onPressed: () => setState(() => _ctrl.text = '${_ctrl.text} $k'), child: Text(k, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)))).toList(),
        ),
        CanonCopyBar(value: _ctrl.text, label: 'Copy LaTeX', secondaryLabel: 'Clear', onSecondary: () => setState(() => _ctrl.clear())),
      ],
    );
  }
}

// 4. CROP FACTOR CALCULATOR
class CropFactorTool extends StatefulWidget {
  const CropFactorTool({super.key});
  @override
  State<CropFactorTool> createState() => _CropFactorToolState();
}

const _kSensors = <(String, double)>[
  ('Full Frame (35mm)', 1.0),
  ('Medium Format (GFX)', 0.79),
  ('APS-C (Sony/Fuji/Nikon)', 1.5),
  ('APS-C (Canon)', 1.6),
  ('Micro Four Thirds', 2.0),
  ('1-inch Sensor', 2.7),
];

class _CropFactorToolState extends State<CropFactorTool> {
  final _focal = TextEditingController(text: '35');
  final _aperture = TextEditingController(text: '1.8');
  double _factor = 1.5;

  @override
  void dispose() {
    _focal.dispose();
    _aperture.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fl = double.tryParse(_focal.text) ?? 35;
    final ap = double.tryParse(_aperture.text) ?? 1.8;
    final eqFl = fl * _factor;
    final eqAp = ap * _factor;

    return CanonToolScroll(
      children: [
        DropdownButtonFormField<double>(
          initialValue: _factor,
          decoration: const InputDecoration(labelText: 'Camera Sensor'),
          items: _kSensors.map((s) => DropdownMenuItem(value: s.$2, child: Text('${s.$1} (${s.$2}×)'))).toList(),
          onChanged: (v) => setState(() => _factor = v!),
        ),
        Row(
          children: [
            Expanded(child: TextField(controller: _focal, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Lens Focal (mm)'), onChanged: (_) => setState(() {}))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _aperture, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Aperture (f/)'), onChanged: (_) => setState(() {}))),
          ],
        ),
        CanonStatGrid(stats: [('FF Equiv. Focal', '${eqFl.toStringAsFixed(1)} mm'), ('FF Equiv. DoF', 'f/${eqAp.toStringAsFixed(2)}')]),
      ],
    );
  }
}

// 5. RECIPE TABLE (Cooking for Engineers Markdown table)
class RecipeTableTool extends StatefulWidget {
  const RecipeTableTool({super.key});
  @override
  State<RecipeTableTool> createState() => _RecipeTableToolState();
}

class _RecipeTableToolState extends State<RecipeTableTool> {
  final _name = TextEditingController(text: 'Simple Pour-Over Coffee');
  final _rows = TextEditingController(text: '18g coffee beans | Grind medium-fine\n300ml water 93°C | Bloom with 50ml for 30s\nRemaining 250ml | Pour slowly in circles');

  @override
  void dispose() {
    _name.dispose();
    _rows.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final md = [
      '### ${_name.text}',
      '| Ingredients | Procedure |',
      '| :--- | :--- |',
      ..._rows.text.split('\n').where((l) => l.trim().isNotEmpty).map((l) {
        final sp = l.split('|');
        return '| ${sp[0].trim()} | ${sp.length > 1 ? sp.sublist(1).join(' ').trim() : ''} |';
      }),
    ].join('\n');

    return CanonToolScroll(
      children: [
        TextField(controller: _name, decoration: const InputDecoration(labelText: 'Recipe Name'), onChanged: (_) => setState(() {})),
        CanonPanel(title: 'Ingredient | Step (one per line)', child: TextField(controller: _rows, maxLines: 5, onChanged: (_) => setState(() {}))),
        CanonPanel(title: 'Markdown Table', child: CanonCodeBox(text: md)),
        CanonCopyBar(value: md, label: 'Copy Markdown'),
      ],
    );
  }
}

// 6. IPA TRANSCRIPTION (Common English phonetic dictionary)
const _kIpaDict = <String, String>{
  'hello': 'həˈloʊ', 'world': 'wɜːrld', 'the': 'ðə', 'quick': 'kwɪk', 'brown': 'braʊn', 'fox': 'fɑːks',
  'jumps': 'dʒʌmps', 'over': 'ˈoʊvər', 'lazy': 'ˈleɪzi', 'dog': 'dɔːɡ', 'tools': 'tuːlz', 'local': 'ˈloʊkəl',
  'offline': 'ˈɔːflaɪn', 'privacy': 'ˈpraɪvəsi', 'fast': 'fæst', 'free': 'friː', 'code': 'koʊd', 'web': 'wɛb',
  'android': 'ˈændrɔɪd', 'color': 'ˈkʌlər', 'colour': 'ˈkʌlər', 'text': 'tɛkst', 'sound': 'saʊnd',
  'video': 'ˈvɪdioʊ', 'audio': 'ˈɔːdioʊ', 'image': 'ˈɪmɪdʒ', 'design': 'dɪˈzaɪn', 'build': 'bɪld',
};

class IpaTranscriberTool extends StatefulWidget {
  const IpaTranscriberTool({super.key});
  @override
  State<IpaTranscriberTool> createState() => _IpaTranscriberToolState();
}

class _IpaTranscriberToolState extends State<IpaTranscriberTool> {
  final _ctrl = TextEditingController(text: 'hello world offline tools');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = _ctrl.text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final out = '/${words.map((w) {
      final clean = w.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
      return _kIpaDict[clean] ?? w;
    }).join(' ')}/';

    return CanonToolScroll(
      children: [
        TextField(controller: _ctrl, maxLines: 2, onChanged: (_) => setState(() {})),
        CanonPanel(title: 'IPA Output (core offline dictionary)', child: CanonCodeBox(text: out)),
        CanonCopyBar(value: out, label: 'Copy IPA'),
      ],
    );
  }
}
