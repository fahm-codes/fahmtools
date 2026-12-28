import 'dart:convert';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../theme/canon_theme.dart';
import '../utils/helpers.dart';
import '../widgets/canon_widgets.dart';

// 1. JSON FORMATTER
class JsonFormatterTool extends StatefulWidget {
  const JsonFormatterTool({super.key});
  @override
  State<JsonFormatterTool> createState() => _JsonFormatterToolState();
}

class _JsonFormatterToolState extends State<JsonFormatterTool> {
  final _ctrl = TextEditingController(
    text: '{\n  "name": "fahmtools",\n  "platform": "android",\n  "localOnly": true,\n  "tools": 26,\n  "tracking": null\n}',
  );
  String _indent = '2';

  (int, int, int) _stats(dynamic node, int depth) {
    if (node is Map) {
      var keys = node.length, vals = 0, maxD = depth;
      for (final v in node.values) {
        final s = _stats(v, depth + 1);
        keys += s.$1;
        vals += s.$2;
        if (s.$3 > maxD) maxD = s.$3;
      }
      return (keys, vals, maxD);
    }
    if (node is List) {
      var keys = 0, vals = 0, maxD = depth;
      for (final v in node) {
        final s = _stats(v, depth + 1);
        keys += s.$1;
        vals += s.$2;
        if (s.$3 > maxD) maxD = s.$3;
      }
      return (keys, vals, maxD);
    }
    return (0, 1, depth);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    dynamic parsed;
    String? err;
    String out = '';
    (int, int, int) st = (0, 0, 0);

    if (_ctrl.text.trim().isNotEmpty) {
      try {
        parsed = jsonDecode(_ctrl.text);
        st = _stats(parsed, 1);
        final encoder = _indent == 'min'
            ? const JsonEncoder()
            : JsonEncoder.withIndent(_indent == 'tab' ? '\t' : ' ' * int.parse(_indent));
        out = encoder.convert(parsed);
      } catch (e) {
        err = e.toString();
      }
    }

    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Source JSON',
          trailing: CanonBadge(
            text: err != null ? 'Invalid' : (parsed != null ? 'Valid' : 'Empty'),
            tone: err != null ? p.destructive : (parsed != null ? p.success : p.mutedFg),
          ),
          child: TextField(
            controller: _ctrl,
            maxLines: 9,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            decoration: const InputDecoration(hintText: 'Paste JSON here...'),
            onChanged: (_) => setState(() {}),
          ),
        ),
        CanonStatGrid(
          stats: [
            ('Size', formatBytes(utf8.encode(_ctrl.text).length)),
            ('Depth', parsed != null ? '${st.$3}' : '—'),
            ('Keys', parsed != null ? '${st.$1}' : '—'),
            ('Values', parsed != null ? '${st.$2}' : '—'),
          ],
        ),
        CanonSegmented<String>(
          options: const [('2', '2 spaces'), ('4', '4 spaces'), ('tab', 'Tabs'), ('min', 'Minify')],
          selected: _indent,
          onChanged: (v) => setState(() => _indent = v),
        ),
        CanonPanel(
          title: 'Formatted Result',
          child: CanonCodeBox(
            text: err ?? out,
            color: err != null ? p.destructive : p.fg,
          ),
        ),
        CanonCopyBar(
          value: err == null ? out : '',
          secondaryLabel: 'Clear',
          onSecondary: () => setState(() => _ctrl.clear()),
        ),
      ],
    );
  }
}

// 2. REGEX TESTER
class RegexTesterTool extends StatefulWidget {
  const RegexTesterTool({super.key});
  @override
  State<RegexTesterTool> createState() => _RegexTesterToolState();
}

class _RegexTesterToolState extends State<RegexTesterTool> {
  final _pat = TextEditingController(text: r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b');
  final _txt = TextEditingController(text: 'Email hello@fahmtools.local or dev@example.org.\nBad: nope@');
  final _rep = TextEditingController(text: '[REDACTED]');
  bool _ci = false, _ml = false;

  @override
  void dispose() {
    _pat.dispose();
    _txt.dispose();
    _rep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    List<RegExpMatch> matches = const [];
    String replaced = '';
    String? err;
    try {
      final rx = RegExp(_pat.text, caseSensitive: !_ci, multiLine: _ml);
      matches = rx.allMatches(_txt.text).toList();
      replaced = _txt.text.replaceAll(rx, _rep.text);
    } catch (e) {
      err = e.toString();
    }

    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Pattern',
          trailing: CanonBadge(
            text: err != null ? 'Syntax Error' : '${matches.length} matches',
            tone: err != null ? p.destructive : p.success,
          ),
          child: Column(
            children: [
              TextField(
                controller: _pat,
                style: const TextStyle(fontFamily: 'monospace'),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  FilterChip(
                    label: const Text('Case Insensitive (i)'),
                    selected: _ci,
                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                    onSelected: (v) => setState(() => _ci = v),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Multiline (m)'),
                    selected: _ml,
                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                    onSelected: (v) => setState(() => _ml = v),
                  ),
                ],
              ),
            ],
          ),
        ),
        CanonPanel(
          title: 'Test String',
          child: TextField(
            controller: _txt,
            maxLines: 5,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            onChanged: (_) => setState(() {}),
          ),
        ),
        CanonPanel(
          title: 'Matches',
          child: err != null
              ? CanonCodeBox(text: err, color: p.destructive)
              : matches.isEmpty
                  ? Text('No matches found.', style: TextStyle(color: p.mutedFg))
                  : Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: matches
                          .map((m) => CanonBadge(text: '${m.group(0)} @${m.start}', tone: p.primary))
                          .toList(),
                    ),
        ),
        CanonPanel(
          title: 'Replace With',
          child: Column(
            children: [
              TextField(
                controller: _rep,
                style: const TextStyle(fontFamily: 'monospace'),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              CanonCodeBox(text: replaced),
            ],
          ),
        ),
        CanonCopyBar(value: replaced, label: 'Copy Replaced'),
      ],
    );
  }
}

// 3. CRON BUILDER
class CronBuilderTool extends StatefulWidget {
  const CronBuilderTool({super.key});
  @override
  State<CronBuilderTool> createState() => _CronBuilderToolState();
}

class _CronBuilderToolState extends State<CronBuilderTool> {
  final _ctrl = TextEditingController(text: '0 9 * * 1-5');

  String _describe(String expr) {
    final parts = expr.trim().split(RegExp(r'\s+'));
    if (parts.length != 5) return 'Enter 5 fields: min hour day month weekday';
    final [m, h, dom, mon, dow] = parts;
    final buf = <String>[];
    if (m == '*' && h == '*') {
      buf.add('Every minute');
    } else if (m.startsWith('*/') && h == '*') {
      buf.add('Every ${m.substring(2)} minutes');
    } else {
      buf.add('At ${h.padLeft(2, '0')}:${m.padLeft(2, '0')}');
    }
    if (dom != '*') buf.add('on day $dom');
    if (mon != '*') buf.add('in month $mon');
    if (dow == '1-5') {
      buf.add('on weekdays (Mon–Fri)');
    } else if (dow == '0,6') {
      buf.add('on weekends');
    } else if (dow != '*') {
      buf.add('on weekday $dow');
    }
    return buf.join(' ');
  }

  bool _matchField(String field, int val, int max) {
    if (field == '*') return true;
    for (final tok in field.split(',')) {
      if (tok.contains('/')) {
        final sp = tok.split('/');
        final step = int.tryParse(sp[1]);
        if (step == null || step <= 0) continue;
        final start = sp[0] == '*' ? 0 : (int.tryParse(sp[0]) ?? 0);
        if (val >= start && (val - start) % step == 0) return true;
      } else if (tok.contains('-')) {
        final sp = tok.split('-');
        final a = int.tryParse(sp[0]);
        final b = int.tryParse(sp[1]);
        if (a != null && b != null && val >= a && val <= b) return true;
      } else {
        final exact = int.tryParse(tok);
        if (exact == val && val <= max) return true;
      }
    }
    return false;
  }

  List<DateTime> _nextRuns(String expr) {
    final parts = expr.trim().split(RegExp(r'\s+'));
    if (parts.length != 5) return const [];
    final out = <DateTime>[];
    var d = DateTime.now();
    d = DateTime(d.year, d.month, d.day, d.hour, d.minute + 1);
    var checked = 0;
    while (out.length < 6 && checked++ < 150000) {
      final dow = d.weekday % 7; // Sun=0..Sat=6
      if (_matchField(parts[0], d.minute, 59) &&
          _matchField(parts[1], d.hour, 23) &&
          _matchField(parts[2], d.day, 31) &&
          _matchField(parts[3], d.month, 12) &&
          _matchField(parts[4], dow, 6)) {
        out.add(d);
      }
      d = d.add(const Duration(minutes: 1));
    }
    return out;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final runs = _nextRuns(_ctrl.text);
    const presets = [
      ('Every min', '* * * * *'),
      ('Every 15m', '*/15 * * * *'),
      ('Hourly', '0 * * * *'),
      ('Daily 9AM', '0 9 * * *'),
      ('Weekdays 9AM', '0 9 * * 1-5'),
      ('Weekly Sun', '0 0 * * 0'),
    ];
    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'Cron Expression',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _ctrl,
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 2),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: p.primarySoft,
                  border: Border.all(color: p.primary),
                ),
                child: Text(_describe(_ctrl.text), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: presets
                    .map((pr) => OutlinedButton(
                          onPressed: () => setState(() => _ctrl.text = pr.$2),
                          child: Text(pr.$1),
                        ))
                    .toList(),
              ),
            ],
          ),
        ),
        CanonPanel(
          title: 'Next ${runs.length} Runs',
          child: runs.isEmpty
              ? Text('No runs found soon.', style: TextStyle(color: p.mutedFg))
              : Column(
                  children: [
                    for (var i = 0; i < runs.length; i++)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.border))),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            CanonBadge(text: '#${i + 1}'),
                            Text(
                              '${runs[i].year}-${runs[i].month.toString().padLeft(2, '0')}-${runs[i].day.toString().padLeft(2, '0')} ${runs[i].hour.toString().padLeft(2, '0')}:${runs[i].minute.toString().padLeft(2, '0')}',
                              style: const TextStyle(fontFamily: 'monospace'),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        CanonCopyBar(value: _ctrl.text, label: 'Copy Cron'),
      ],
    );
  }
}

// 4. HTTP STATUS SEARCH
class HttpStatusTool extends StatefulWidget {
  const HttpStatusTool({super.key});
  @override
  State<HttpStatusTool> createState() => _HttpStatusToolState();
}

const _kHttpCodes = <(int, String, String)>[
  (100, 'Continue', 'Request headers received; proceed to send body.'),
  (101, 'Switching Protocols', 'Upgrading protocol (e.g. WebSocket).'),
  (200, 'OK', 'The request succeeded.'),
  (201, 'Created', 'A new resource was created successfully.'),
  (202, 'Accepted', 'Accepted for asynchronous processing.'),
  (204, 'No Content', 'Succeeded with no response body.'),
  (301, 'Moved Permanently', 'Resource permanently moved to new URI.'),
  (302, 'Found', 'Temporary redirect to another URI.'),
  (304, 'Not Modified', 'Cached copy is still valid.'),
  (307, 'Temporary Redirect', 'Redirect preserving HTTP method.'),
  (400, 'Bad Request', 'Malformed syntax or invalid parameters.'),
  (401, 'Unauthorized', 'Authentication required or failed.'),
  (403, 'Forbidden', 'Server refuses to authorize request.'),
  (404, 'Not Found', 'Requested resource does not exist.'),
  (405, 'Method Not Allowed', 'Method not supported on this endpoint.'),
  (408, 'Request Timeout', 'Server timed out waiting for client.'),
  (409, 'Conflict', 'Conflicts with current resource state.'),
  (413, 'Payload Too Large', 'Request exceeds server size limit.'),
  (418, "I'm a teapot", 'RFC 2324 classic — cannot brew coffee.'),
  (422, 'Unprocessable Content', 'Semantic validation errors.'),
  (429, 'Too Many Requests', 'Rate limit exceeded; retry later.'),
  (500, 'Internal Server Error', 'Unhandled server error.'),
  (502, 'Bad Gateway', 'Invalid upstream response.'),
  (503, 'Service Unavailable', 'Overloaded or under maintenance.'),
  (504, 'Gateway Timeout', 'Upstream server timed out.'),
];

class _HttpStatusToolState extends State<HttpStatusTool> {
  String _q = '';
  String _cat = 'all';

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final list = _kHttpCodes.where((e) {
      if (_cat != 'all' && (e.$1 ~/ 100).toString() != _cat) return false;
      if (_q.trim().isEmpty) return true;
      final s = _q.toLowerCase();
      return e.$1.toString().contains(s) || e.$2.toLowerCase().contains(s) || e.$3.toLowerCase().contains(s);
    }).toList();

    return CanonToolScroll(
      children: [
        TextField(
          decoration: const InputDecoration(hintText: 'Search code or phrase (e.g. 429, teapot)...'),
          onChanged: (v) => setState(() => _q = v),
        ),
        CanonSegmented<String>(
          options: const [('all', 'All'), ('1', '1xx'), ('2', '2xx'), ('3', '3xx'), ('4', '4xx'), ('5', '5xx')],
          selected: _cat,
          onChanged: (v) => setState(() => _cat = v),
        ),
        for (final item in list)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.border)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${item.$1}', style: const TextStyle(fontFamily: 'monospace', fontSize: 20, fontWeight: FontWeight.w700)),
                    CanonBadge(
                      text: '${item.$1 ~/ 100}xx',
                      tone: item.$1 >= 500
                          ? p.destructive
                          : item.$1 >= 400
                              ? p.warning
                              : item.$1 >= 200 && item.$1 < 300
                                  ? p.success
                                  : p.mutedFg,
                    ),
                  ],
                ),
                Text(item.$2, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                Text(item.$3, style: TextStyle(color: p.mutedFg, fontSize: 13)),
              ],
            ),
          ),
      ],
    );
  }
}

// 5. UUID GENERATOR
class UuidGeneratorTool extends StatefulWidget {
  const UuidGeneratorTool({super.key});
  @override
  State<UuidGeneratorTool> createState() => _UuidGeneratorToolState();
}

class _UuidGeneratorToolState extends State<UuidGeneratorTool> {
  final _rng = Random.secure();
  String _kind = 'v4';
  int _count = 8;
  bool _upper = false;
  bool _stripDash = false;
  int _seed = 0;

  String _v4() {
    final b = List<int>.generate(16, (_) => _rng.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  String _v7() {
    final b = List<int>.generate(16, (_) => _rng.nextInt(256));
    final ts = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < 6; i++) {
      b[i] = (ts >> ((5 - i) * 8)) & 0xff;
    }
    b[6] = (b[6] & 0x0f) | 0x70;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  String _nano() {
    const chars = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ_abcdefghijklmnopqrstuvwxyz-';
    return List.generate(21, (_) => chars[_rng.nextInt(64)]).join();
  }

  @override
  Widget build(BuildContext context) {
    final _ = _seed;
    final ids = List.generate(_count, (_) {
      var id = _kind == 'v4' ? _v4() : (_kind == 'v7' ? _v7() : _nano());
      if (_stripDash && _kind != 'nano') id = id.replaceAll('-', '');
      if (_upper) id = id.toUpperCase();
      return id;
    });
    final text = ids.join('\n');

    return CanonToolScroll(
      children: [
        CanonSegmented<String>(
          options: const [('v4', 'UUID v4'), ('v7', 'UUID v7'), ('nano', 'Nano ID')],
          selected: _kind,
          onChanged: (v) => setState(() => _kind = v),
        ),
        CanonPanel(
          title: 'Options · $_count IDs',
          child: Column(
            children: [
              Slider(
                min: 1,
                max: 50,
                divisions: 49,
                value: _count.toDouble(),
                onChanged: (v) => setState(() => _count = v.round()),
              ),
              Row(
                children: [
                  Checkbox(value: _upper, onChanged: (v) => setState(() => _upper = v ?? false)),
                  const Text('Uppercase'),
                  const SizedBox(width: 14),
                  Checkbox(value: _stripDash, onChanged: (v) => setState(() => _stripDash = v ?? false)),
                  const Text('No hyphens'),
                ],
              ),
            ],
          ),
        ),
        CanonPanel(title: 'Generated IDs', child: CanonCodeBox(text: text, maxHeight: 300)),
        CanonCopyBar(
          value: text,
          label: 'Copy All',
          secondaryLabel: 'Regenerate',
          onSecondary: () => setState(() => _seed++),
        ),
      ],
    );
  }
}
