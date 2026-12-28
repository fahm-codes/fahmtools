import 'dart:async';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../theme/canon_theme.dart';
import '../widgets/canon_widgets.dart';

// 1. BASE CONVERTER (BigInt)
class BaseConverterTool extends StatefulWidget {
  const BaseConverterTool({super.key});
  @override
  State<BaseConverterTool> createState() => _BaseConverterToolState();
}

class _BaseConverterToolState extends State<BaseConverterTool> {
  final _ctrl = TextEditingController(text: '255');
  int _from = 10;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final clean = _ctrl.text.trim().replaceFirst(RegExp(r'^0[xob]', caseSensitive: false), '').replaceAll(RegExp(r'[\s_]'), '');
    final num = clean.isEmpty ? null : BigInt.tryParse(clean, radix: _from);

    final rows = [
      ('Decimal (10)', num?.toRadixString(10) ?? '—'),
      ('Hexadecimal (16)', num != null ? '0x${num.toRadixString(16).toUpperCase()}' : '—'),
      ('Binary (2)', num?.toRadixString(2) ?? '—'),
      ('Octal (8)', num?.toRadixString(8) ?? '—'),
      ('Base-36', num?.toRadixString(36).toUpperCase() ?? '—'),
    ];

    return CanonToolScroll(
      children: [
        CanonSegmented<int>(
          options: const [(10, 'DEC'), (16, 'HEX'), (2, 'BIN'), (8, 'OCT')],
          selected: _from,
          onChanged: (v) => setState(() => _from = v),
        ),
        TextField(
          controller: _ctrl,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 22, fontWeight: FontWeight.w700),
          decoration: const InputDecoration(hintText: 'Enter number...'),
          onChanged: (_) => setState(() {}),
        ),
        if (clean.isNotEmpty && num == null)
          CanonBadge(text: 'Invalid digits for base $_from', tone: p.destructive),
        for (final r in rows)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.border)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.$1.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: p.mutedFg)),
                const SizedBox(height: 2),
                SelectableText(r.$2, style: const TextStyle(fontFamily: 'monospace', fontSize: 18, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
      ],
    );
  }
}

// 2. SCIENTIFIC CALCULATOR (Safe recursive-descent expression parser)
class _ExprParser {
  _ExprParser(this.input, this.deg);
  final String input;
  final bool deg;
  int _pos = 0;

  double parse() {
    final v = _parseAdd();
    _skipWs();
    if (_pos < input.length) throw const FormatException('Unexpected token');
    if (!v.isFinite) throw const FormatException('Undefined');
    return v;
  }

  void _skipWs() {
    while (_pos < input.length && input[_pos] == ' ') {
      _pos++;
    }
  }

  double _parseAdd() {
    var left = _parseMul();
    while (true) {
      _skipWs();
      if (_pos < input.length && input[_pos] == '+') {
        _pos++;
        left += _parseMul();
      } else if (_pos < input.length && input[_pos] == '-') {
        _pos++;
        left -= _parseMul();
      } else {
        return left;
      }
    }
  }

  double _parseMul() {
    var left = _parsePow();
    while (true) {
      _skipWs();
      if (_pos < input.length && input[_pos] == '*') {
        _pos++;
        left *= _parsePow();
      } else if (_pos < input.length && input[_pos] == '/') {
        _pos++;
        left /= _parsePow();
      } else {
        return left;
      }
    }
  }

  double _parsePow() {
    var left = _parseUnary();
    _skipWs();
    if (_pos < input.length && input[_pos] == '^') {
      _pos++;
      left = pow(left, _parsePow()).toDouble();
    }
    return left;
  }

  double _parseUnary() {
    _skipWs();
    if (_pos < input.length && input[_pos] == '-') {
      _pos++;
      return -_parseUnary();
    }
    if (_pos < input.length && input[_pos] == '+') {
      _pos++;
      return _parseUnary();
    }
    return _parsePrimary();
  }

  double _parsePrimary() {
    _skipWs();
    if (_pos >= input.length) throw const FormatException('Incomplete');
    if (input[_pos] == '(') {
      _pos++;
      final v = _parseAdd();
      _skipWs();
      if (_pos < input.length && input[_pos] == ')') _pos++;
      return v;
    }
    // Identifier / function
    final start = _pos;
    while (_pos < input.length && RegExp(r'[a-zA-Z]').hasMatch(input[_pos])) {
      _pos++;
    }
    if (_pos > start) {
      final name = input.substring(start, _pos).toLowerCase();
      if (name == 'pi') return pi;
      if (name == 'e') return e;
      _skipWs();
      if (_pos >= input.length || input[_pos] != '(') {
        throw FormatException('Unknown $name');
      }
      _pos++;
      final arg = _parseAdd();
      _skipWs();
      if (_pos < input.length && input[_pos] == ')') _pos++;
      final factor = deg ? pi / 180 : 1.0;
      return switch (name) {
        'sin' => sin(arg * factor),
        'cos' => cos(arg * factor),
        'tan' => tan(arg * factor),
        'sqrt' => sqrt(arg),
        'abs' => arg.abs(),
        'ln' => log(arg),
        'log' => log(arg) / ln10,
        _ => throw FormatException('Unknown fn $name'),
      };
    }
    // Number
    final numStart = _pos;
    while (_pos < input.length && RegExp(r'[0-9.]').hasMatch(input[_pos])) {
      _pos++;
    }
    if (_pos > numStart) {
      return double.parse(input.substring(numStart, _pos));
    }
    throw FormatException('Bad char ${input[_pos]}');
  }
}

class ScientificCalcTool extends StatefulWidget {
  const ScientificCalcTool({super.key});
  @override
  State<ScientificCalcTool> createState() => _ScientificCalcToolState();
}

class _ScientificCalcToolState extends State<ScientificCalcTool> {
  final _ctrl = TextEditingController(text: 'sin(30) + sqrt(144)');
  bool _deg = true;
  final _history = <(String, String)>[];

  String _fmt(double v) => v == v.roundToDouble() && v.abs() < 1e12 ? v.round().toString() : double.parse(v.toStringAsPrecision(10)).toString();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _commit() {
    try {
      final res = _fmt(_ExprParser(_ctrl.text, _deg).parse());
      setState(() {
        _history.insert(0, (_ctrl.text, res));
        _ctrl.text = res;
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    String preview = '—';
    try {
      if (_ctrl.text.trim().isNotEmpty) preview = _fmt(_ExprParser(_ctrl.text, _deg).parse());
    } catch (_) {}

    const keys = [
      '7', '8', '9', '/', 'sin(',
      '4', '5', '6', '*', 'cos(',
      '1', '2', '3', '-', 'tan(',
      '0', '.', '(', ')', 'sqrt(',
      '+', '^', 'pi', 'log(', 'C',
    ];

    return CanonToolScroll(
      children: [
        CanonSegmented<bool>(
          options: const [(true, 'Degrees (DEG)'), (false, 'Radians (RAD)')],
          selected: _deg,
          onChanged: (v) => setState(() => _deg = v),
        ),
        TextField(
          controller: _ctrl,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 20),
          onChanged: (_) => setState(() {}),
        ),
        Container(
          padding: const EdgeInsets.all(14),
          alignment: Alignment.centerRight,
          decoration: BoxDecoration(color: p.card, border: Border.all(color: p.primary, width: 2)),
          child: Text(preview, style: TextStyle(fontFamily: 'monospace', fontSize: 28, fontWeight: FontWeight.w700, color: p.primary)),
        ),
        GridView.count(
          crossAxisCount: 5,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          childAspectRatio: 1.4,
          children: [
            for (final k in keys)
              OutlinedButton(
                style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => setState(() => _ctrl.text = k == 'C' ? '' : '${_ctrl.text}$k'),
                child: Text(k, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ),
          ],
        ),
        ElevatedButton(
          onPressed: _commit,
          child: const Text('=', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        ),
        if (_history.isNotEmpty)
          CanonPanel(
            title: 'History Tape',
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final h in _history.take(10))
                  InkWell(
                    onTap: () => setState(() => _ctrl.text = h.$2),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.border))),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(h.$1, style: TextStyle(fontFamily: 'monospace', color: p.mutedFg)),
                          Text('= ${h.$2}', style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700)),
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

// 3. TIME CALCULATOR
class TimeCalculatorTool extends StatefulWidget {
  const TimeCalculatorTool({super.key});
  @override
  State<TimeCalculatorTool> createState() => _TimeCalculatorToolState();
}

class _TimeCalculatorToolState extends State<TimeCalculatorTool> {
  late Timer _timer;
  int _nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  late final _tsCtrl = TextEditingController(text: '$_nowSec');
  DateTime _d1 = DateTime(2026, 1, 1);
  DateTime _d2 = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _tsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final raw = int.tryParse(_tsCtrl.text.trim());
    final dt = raw == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(_tsCtrl.text.trim().length > 11 ? raw : raw * 1000, isUtc: true);
    final diffDays = _d2.difference(_d1).inDays;

    return CanonToolScroll(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: p.primarySoft, border: Border.all(color: p.primary)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('CURRENT UNIX EPOCH (SECONDS)', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: p.mutedFg)),
              Text('$_nowSec', style: const TextStyle(fontFamily: 'monospace', fontSize: 28, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        TextField(
          controller: _tsCtrl,
          keyboardType: TextInputType.number,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 18),
          decoration: const InputDecoration(labelText: 'Unix Timestamp (s or ms)'),
          onChanged: (_) => setState(() {}),
        ),
        if (dt != null)
          CanonPanel(
            title: 'Converted Date',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('UTC (ISO 8601)', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: p.mutedFg)),
                SelectableText(dt.toIso8601String(), style: const TextStyle(fontFamily: 'monospace', fontSize: 14)),
                const SizedBox(height: 8),
                Text('Local', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: p.mutedFg)),
                SelectableText(dt.toLocal().toString(), style: const TextStyle(fontFamily: 'monospace', fontSize: 14)),
              ],
            ),
          ),
        CanonCopyBar(value: dt?.toIso8601String() ?? '', label: 'Copy ISO 8601'),
        CanonPanel(
          title: 'Date Difference',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showDatePicker(context: context, initialDate: _d1, firstDate: DateTime(1970), lastDate: DateTime(2100));
                        if (picked != null) setState(() => _d1 = picked);
                      },
                      child: Text('${_d1.year}-${_d1.month.toString().padLeft(2, '0')}-${_d1.day.toString().padLeft(2, '0')}'),
                    ),
                  ),
                  const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('→')),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showDatePicker(context: context, initialDate: _d2, firstDate: DateTime(1970), lastDate: DateTime(2100));
                        if (picked != null) setState(() => _d2 = picked);
                      },
                      child: Text('${_d2.year}-${_d2.month.toString().padLeft(2, '0')}-${_d2.day.toString().padLeft(2, '0')}'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              CanonStatGrid(
                stats: [
                  ('Days', '$diffDays'),
                  ('Weeks', (diffDays / 7).toStringAsFixed(1)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// 4. UNIT CONVERTER
class UnitConverterTool extends StatefulWidget {
  const UnitConverterTool({super.key});
  @override
  State<UnitConverterTool> createState() => _UnitConverterToolState();
}

const _kUnits = <String, Map<String, double>>{
  'Length': {'m': 1, 'km': 1000, 'cm': 0.01, 'mm': 0.001, 'in': 0.0254, 'ft': 0.3048, 'mi': 1609.344},
  'Weight': {'kg': 1, 'g': 0.001, 'mg': 0.000001, 'lb': 0.45359237, 'oz': 0.0283495},
  'Data': {'B': 1, 'KB': 1024, 'MB': 1048576, 'GB': 1073741824, 'TB': 1099511627776},
  'Speed': {'m/s': 1, 'km/h': 0.277778, 'mph': 0.44704, 'knot': 0.514444},
};

class _UnitConverterToolState extends State<UnitConverterTool> {
  String _group = 'Length';
  String _from = 'km';
  String _to = 'mi';
  final _valCtrl = TextEditingController(text: '1');

  @override
  void dispose() {
    _valCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final val = double.tryParse(_valCtrl.text) ?? 0;

    return CanonToolScroll(
      children: [
        CanonSegmented<String>(
          options: const [('Length', 'Len'), ('Weight', 'Mass'), ('Data', 'Data'), ('Speed', 'Spd'), ('Temp', 'Temp')],
          selected: _group,
          onChanged: (v) => setState(() {
            _group = v;
            if (v != 'Temp') {
              final keys = _kUnits[v]!.keys.toList();
              _from = keys[0];
              _to = keys[1];
            }
          }),
        ),
        TextField(
          controller: _valCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
          style: const TextStyle(fontFamily: 'monospace', fontSize: 22),
          onChanged: (_) => setState(() {}),
        ),
        if (_group == 'Temp')
          CanonStatGrid(
            columns: 3,
            stats: [
              ('°C', val.toStringAsFixed(1)),
              ('°F', ((val * 9 / 5) + 32).toStringAsFixed(1)),
              ('K', (val + 273.15).toStringAsFixed(1)),
            ],
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _kUnits[_group]!.containsKey(_from) ? _from : _kUnits[_group]!.keys.first,
                  items: _kUnits[_group]!.keys.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
                  onChanged: (v) => setState(() => _from = v!),
                ),
              ),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('→')),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _kUnits[_group]!.containsKey(_to) ? _to : _kUnits[_group]!.keys.elementAt(1),
                  items: _kUnits[_group]!.keys.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
                  onChanged: (v) => setState(() => _to = v!),
                ),
              ),
            ],
          ),
          Builder(builder: (_) {
            final map = _kUnits[_group]!;
            final f = map.containsKey(_from) ? _from : map.keys.first;
            final t = map.containsKey(_to) ? _to : map.keys.elementAt(1);
            final res = (val * map[f]!) / map[t]!;
            final text = '${double.parse(res.toStringAsPrecision(8))} $t';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CanonStatGrid(columns: 1, stats: [('Result', text)]),
                const SizedBox(height: 12),
                CanonCopyBar(value: text, label: 'Copy Result'),
              ],
            );
          }),
        ],
      ],
    );
  }
}
