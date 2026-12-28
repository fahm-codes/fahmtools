import 'dart:convert';
import 'dart:math';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../theme/canon_theme.dart';
import '../widgets/canon_widgets.dart';

// 1. QR GENERATOR (qr_flutter)
class QrGeneratorTool extends StatefulWidget {
  const QrGeneratorTool({super.key});
  @override
  State<QrGeneratorTool> createState() => _QrGeneratorToolState();
}

class _QrGeneratorToolState extends State<QrGeneratorTool> {
  final _ctrl = TextEditingController(text: 'https://github.com/fahm-codes/fahmtools');
  final _labelCtrl = TextEditingController();
  int _ecl = QrErrorCorrectLevel.M;
  double _size = 240;

  @override
  void dispose() {
    _ctrl.dispose();
    _labelCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final data = _ctrl.text.trim().isEmpty ? 'fahmtools' : _ctrl.text.trim();
    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'QR Content',
          child: Column(
            children: [
              TextField(
                controller: _ctrl,
                maxLines: 2,
                decoration: const InputDecoration(hintText: 'URL, text, or Wi-Fi payload...'),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _labelCtrl,
                decoration: const InputDecoration(hintText: 'Optional caption below QR (e.g. SCAN ME)'),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
        ),
        CanonSegmented<int>(
          options: const [
            (QrErrorCorrectLevel.L, 'ECL L'),
            (QrErrorCorrectLevel.M, 'ECL M'),
            (QrErrorCorrectLevel.Q, 'ECL Q'),
            (QrErrorCorrectLevel.H, 'ECL H'),
          ],
          selected: _ecl,
          onChanged: (v) => setState(() => _ecl = v),
        ),
        Slider(
          min: 160,
          max: 320,
          value: _size,
          onChanged: (v) => setState(() => _size = v),
        ),
        Center(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF5E6),
              border: Border.all(color: p.primary, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                QrImageView(
                  data: data,
                  size: _size,
                  errorCorrectionLevel: _ecl,
                  eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Color(0xFF0F2035)),
                  dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Color(0xFF0F2035)),
                  backgroundColor: const Color(0xFFFAF5E6),
                ),
                if (_labelCtrl.text.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    _labelCtrl.text.trim().toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.8,
                      color: Color(0xFF0F2035),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        CanonCopyBar(value: data, label: 'Copy Payload'),
      ],
    );
  }
}

// 2. BARCODE GENERATOR
class BarcodeGeneratorTool extends StatefulWidget {
  const BarcodeGeneratorTool({super.key});
  @override
  State<BarcodeGeneratorTool> createState() => _BarcodeGeneratorToolState();
}

class _BarcodeGeneratorToolState extends State<BarcodeGeneratorTool> {
  final _ctrl = TextEditingController(text: 'FAHMTOOLS-2026');
  String _fmt = 'CODE128';

  Barcode _barcode() {
    switch (_fmt) {
      case 'CODE39':
        return Barcode.code39();
      case 'EAN13':
        return Barcode.ean13();
      case 'UPCA':
        return Barcode.upcA();
      case 'CODABAR':
        return Barcode.codabar();
      default:
        return Barcode.code128();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final val = _ctrl.text.trim().isEmpty ? '0000000000000' : _ctrl.text.trim();
    return CanonToolScroll(
      children: [
        TextField(
          controller: _ctrl,
          style: const TextStyle(fontFamily: 'monospace'),
          decoration: const InputDecoration(hintText: 'Barcode value...'),
          onChanged: (_) => setState(() {}),
        ),
        CanonSegmented<String>(
          options: const [
            ('CODE128', 'Code128'),
            ('CODE39', 'Code39'),
            ('EAN13', 'EAN13'),
            ('UPCA', 'UPC-A'),
          ],
          selected: _fmt,
          onChanged: (v) => setState(() => _fmt = v),
        ),
        Container(
          color: const Color(0xFFFAF5E6),
          padding: const EdgeInsets.all(20),
          child: BarcodeWidget(
            barcode: _barcode(),
            data: val,
            color: const Color(0xFF0F2035),
            height: 110,
            errorBuilder: (_, err) => Text(err, style: TextStyle(color: p.destructive)),
          ),
        ),
        CanonCopyBar(value: val, label: 'Copy Value'),
      ],
    );
  }
}

// 3. ENCODING & CRYPTO HASHES
class EncodingToolsWidget extends StatefulWidget {
  const EncodingToolsWidget({super.key});
  @override
  State<EncodingToolsWidget> createState() => _EncodingToolsWidgetState();
}

class _EncodingToolsWidgetState extends State<EncodingToolsWidget> {
  final _ctrl = TextEditingController(text: 'Hello, fahmtools!');
  String _mode = 'b64e';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final txt = _ctrl.text;
    final bytes = utf8.encode(txt);
    String out;
    try {
      switch (_mode) {
        case 'b64e':
          out = base64Encode(bytes);
        case 'b64d':
          out = utf8.decode(base64Decode(txt.trim()));
        case 'urle':
          out = Uri.encodeComponent(txt);
        case 'urld':
          out = Uri.decodeComponent(txt);
        case 'hex':
          out = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
        default:
          out = bytes.map((b) => b.toRadixString(2).padLeft(8, '0')).join(' ');
      }
    } catch (e) {
      out = 'Error: $e';
    }

    return CanonToolScroll(
      children: [
        CanonSegmented<String>(
          options: const [('b64e', 'B64+'), ('b64d', 'B64-'), ('urle', 'URL+'), ('urld', 'URL-'), ('hex', 'Hex'), ('bin', 'Bin')],
          selected: _mode,
          onChanged: (v) => setState(() => _mode = v),
        ),
        TextField(
          controller: _ctrl,
          maxLines: 4,
          style: const TextStyle(fontFamily: 'monospace'),
          onChanged: (_) => setState(() {}),
        ),
        CanonPanel(title: 'Encoded / Decoded Result', child: CanonCodeBox(text: out)),
        CanonCopyBar(value: out, label: 'Copy Result'),
        CanonPanel(
          title: 'Cryptographic Hashes',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final pair in [
                ('SHA-256', crypto.sha256.convert(bytes).toString()),
                ('SHA-1', crypto.sha1.convert(bytes).toString()),
                ('MD5', crypto.md5.convert(bytes).toString()),
                ('SHA-512', crypto.sha512.convert(bytes).toString()),
              ]) ...[
                Text(pair.$1, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                SelectableText(pair.$2, style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5)),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// 4. MORSE CODE
const _kMorse = <String, String>{
  'A': '.-', 'B': '-...', 'C': '-.-.', 'D': '-..', 'E': '.', 'F': '..-.', 'G': '--.', 'H': '....', 'I': '..', 'J': '.---',
  'K': '-.-', 'L': '.-..', 'M': '--', 'N': '-.', 'O': '---', 'P': '.--.', 'Q': '--.-', 'R': '.-.', 'S': '...', 'T': '-',
  'U': '..-', 'V': '...-', 'W': '.--', 'X': '-..-', 'Y': '-.--', 'Z': '--..',
  '0': '-----', '1': '.----', '2': '..---', '3': '...--', '4': '....-', '5': '.....', '6': '-....', '7': '--...', '8': '---..', '9': '----.',
  ' ': '/',
};
final _kMorseRev = {for (final e in _kMorse.entries) e.value: e.key};

class MorseCodeTool extends StatefulWidget {
  const MorseCodeTool({super.key});
  @override
  State<MorseCodeTool> createState() => _MorseCodeToolState();
}

class _MorseCodeToolState extends State<MorseCodeTool> {
  final _text = TextEditingController(text: 'HELLO FAHM');
  String _mode = 'enc';

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final out = _mode == 'enc'
        ? _text.text.toUpperCase().split('').map((c) => _kMorse[c] ?? '').where((s) => s.isNotEmpty).join(' ')
        : _text.text.trim().split(RegExp(r'\s+')).map((tok) => tok == '/' ? ' ' : (_kMorseRev[tok] ?? '')).join();

    return CanonToolScroll(
      children: [
        CanonSegmented<String>(
          options: const [('enc', 'Text → Morse'), ('dec', 'Morse → Text')],
          selected: _mode,
          onChanged: (v) => setState(() => _mode = v),
        ),
        TextField(
          controller: _text,
          maxLines: 3,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 16),
          onChanged: (_) => setState(() {}),
        ),
        CanonPanel(title: 'Output', child: CanonCodeBox(text: out)),
        CanonCopyBar(value: out),
      ],
    );
  }
}

// 5. NATO PHONETIC
const _kNato = <String, String>{
  'A': 'Alfa', 'B': 'Bravo', 'C': 'Charlie', 'D': 'Delta', 'E': 'Echo', 'F': 'Foxtrot', 'G': 'Golf', 'H': 'Hotel', 'I': 'India',
  'J': 'Juliett', 'K': 'Kilo', 'L': 'Lima', 'M': 'Mike', 'N': 'November', 'O': 'Oscar', 'P': 'Papa', 'Q': 'Quebec', 'R': 'Romeo',
  'S': 'Sierra', 'T': 'Tango', 'U': 'Uniform', 'V': 'Victor', 'W': 'Whiskey', 'X': 'X-ray', 'Y': 'Yankee', 'Z': 'Zulu',
  '0': 'Zero', '1': 'One', '2': 'Two', '3': 'Three', '4': 'Four', '5': 'Five', '6': 'Six', '7': 'Seven', '8': 'Eight', '9': 'Niner',
};

class NatoPhoneticTool extends StatefulWidget {
  const NatoPhoneticTool({super.key});
  @override
  State<NatoPhoneticTool> createState() => _NatoPhoneticToolState();
}

class _NatoPhoneticToolState extends State<NatoPhoneticTool> {
  final _ctrl = TextEditingController(text: 'FAHM 2026');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final words = _ctrl.text.toUpperCase().split('').map((c) => c == ' ' ? '—' : (_kNato[c] ?? c)).toList();
    return CanonToolScroll(
      children: [
        TextField(
          controller: _ctrl,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          onChanged: (_) => setState(() {}),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: words
              .map((w) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
                    child: Text(w, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ))
              .toList(),
        ),
        CanonCopyBar(value: words.join(' '), label: 'Copy Call Signs'),
      ],
    );
  }
}

// 6. PASSWORD GENERATOR
const _kWords = [
  'amber', 'atlas', 'birch', 'cedar', 'creek', 'delta', 'ember', 'flora', 'forge', 'grain', 'grove',
  'harbor', 'index', 'linen', 'maple', 'moss', 'ochre', 'olive', 'paper', 'petal', 'pine', 'press',
  'quill', 'ridge', 'river', 'sage', 'slate', 'spark', 'stamp', 'stone', 'table', 'timber', 'valley', 'willow',
];

class PasswordGeneratorTool extends StatefulWidget {
  const PasswordGeneratorTool({super.key});
  @override
  State<PasswordGeneratorTool> createState() => _PasswordGeneratorToolState();
}

class _PasswordGeneratorToolState extends State<PasswordGeneratorTool> {
  final _rng = Random.secure();
  String _mode = 'chars';
  int _len = 20;
  int _wordCount = 5;
  bool _up = true, _lo = true, _num = true, _sym = true;
  int _seed = 0;

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final _ = _seed;
    String pw;
    int entropy;
    if (_mode == 'words') {
      pw = List.generate(_wordCount, (_) => _kWords[_rng.nextInt(_kWords.length)]).join('-');
      entropy = (_wordCount * log(_kWords.length) / ln2).round();
    } else {
      var pool = '';
      if (_lo) pool += 'abcdefghijkmnpqrstuvwxyz';
      if (_up) pool += 'ABCDEFGHJKLMNPQRSTUVWXYZ';
      if (_num) pool += '23456789';
      if (_sym) pool += '!@#\$%&*?-_=+';
      if (pool.isEmpty) pool = 'abcdefghijklmnopqrstuvwxyz';
      pw = List.generate(_len, (_) => pool[_rng.nextInt(pool.length)]).join();
      entropy = (_len * log(pool.length) / ln2).round();
    }

    return CanonToolScroll(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: p.card, border: Border.all(color: p.primary, width: 2)),
          child: SelectableText(
            pw,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 20, fontWeight: FontWeight.w700),
          ),
        ),
        CanonBadge(
          text: '${entropy >= 75 ? 'Strong' : (entropy >= 50 ? 'Good' : 'Weak')} · ~$entropy bits entropy',
          tone: entropy >= 75 ? p.success : (entropy >= 50 ? p.warning : p.destructive),
        ),
        CanonSegmented<String>(
          options: const [('chars', 'Password'), ('words', 'Passphrase')],
          selected: _mode,
          onChanged: (v) => setState(() => _mode = v),
        ),
        if (_mode == 'chars') ...[
          CanonPanel(
            title: 'Length · $_len',
            child: Column(
              children: [
                Slider(min: 8, max: 64, value: _len.toDouble(), onChanged: (v) => setState(() => _len = v.round())),
                Wrap(
                  spacing: 6,
                  children: [
                    FilterChip(label: const Text('A-Z'), selected: _up, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero), onSelected: (v) => setState(() => _up = v)),
                    FilterChip(label: const Text('a-z'), selected: _lo, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero), onSelected: (v) => setState(() => _lo = v)),
                    FilterChip(label: const Text('0-9'), selected: _num, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero), onSelected: (v) => setState(() => _num = v)),
                    FilterChip(label: const Text('Symbols'), selected: _sym, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero), onSelected: (v) => setState(() => _sym = v)),
                  ],
                ),
              ],
            ),
          ),
        ] else
          CanonPanel(
            title: 'Words · $_wordCount',
            child: Slider(min: 3, max: 10, divisions: 7, value: _wordCount.toDouble(), onChanged: (v) => setState(() => _wordCount = v.round())),
          ),
        CanonCopyBar(
          value: pw,
          label: 'Copy Password',
          secondaryLabel: 'Regenerate',
          onSecondary: () => setState(() => _seed++),
        ),
      ],
    );
  }
}

// 7. JWT DECODER
class JwtDecoderTool extends StatefulWidget {
  const JwtDecoderTool({super.key});
  @override
  State<JwtDecoderTool> createState() => _JwtDecoderToolState();
}

class _JwtDecoderToolState extends State<JwtDecoderTool> {
  final _ctrl = TextEditingController(
    text: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJmYWhtLTAxIiwibmFtZSI6ImZhaG10b29scyIsImxvY2FsT25seSI6dHJ1ZSwiZXhwIjoxOTIwMDAwMDAwfQ.sig',
  );

  Map<String, dynamic> _decodePart(String seg) {
    final norm = base64Url.normalize(seg);
    return jsonDecode(utf8.decode(base64Url.decode(norm))) as Map<String, dynamic>;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    Map<String, dynamic>? header, payload;
    String? err;
    try {
      final parts = _ctrl.text.trim().split('.');
      if (parts.length < 2) throw 'JWT requires 3 dot-separated parts';
      header = _decodePart(parts[0]);
      payload = _decodePart(parts[1]);
    } catch (e) {
      err = e.toString();
    }

    final exp = payload?['exp'];
    final active = exp is num && exp * 1000 > DateTime.now().millisecondsSinceEpoch;
    final prettyPayload = payload == null ? '' : const JsonEncoder.withIndent('  ').convert(payload);

    return CanonToolScroll(
      children: [
        CanonPanel(
          title: 'JWT Token (decoded locally)',
          child: TextField(
            controller: _ctrl,
            maxLines: 4,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            onChanged: (_) => setState(() {}),
          ),
        ),
        if (err != null)
          CanonPanel(title: 'Error', child: CanonCodeBox(text: err, color: p.destructive))
        else ...[
          CanonPanel(title: 'Header', child: CanonCodeBox(text: const JsonEncoder.withIndent('  ').convert(header))),
          CanonPanel(
            title: 'Payload Claims',
            trailing: exp is num ? CanonBadge(text: active ? 'Active' : 'Expired', tone: active ? p.success : p.destructive) : null,
            child: CanonCodeBox(text: prettyPayload),
          ),
          CanonCopyBar(value: prettyPayload, label: 'Copy Payload'),
        ],
      ],
    );
  }
}

// 8. BRAILLE CONVERTER
const _kBraille = <String, String>{
  'a': '⠁', 'b': '⠃', 'c': '⠉', 'd': '⠙', 'e': '⠑', 'f': '⠋', 'g': '⠛', 'h': '⠓', 'i': '⠊', 'j': '⠚',
  'k': '⠅', 'l': '⠇', 'm': '⠍', 'n': '⠝', 'o': '⠕', 'p': '⠏', 'q': '⠟', 'r': '⠗', 's': '⠎', 't': '⠞',
  'u': '⠥', 'v': '⠧', 'w': '⠺', 'x': '⠭', 'y': '⠽', 'z': '⠵', ' ': ' ',
  '0': '⠴', '1': '⠂', '2': '⠆', '3': '⠒', '4': '⠲', '5': '⠢', '6': '⠖', '7': '⠶', '8': '⠦', '9': '⠔',
};

class BrailleConverterTool extends StatefulWidget {
  const BrailleConverterTool({super.key});
  @override
  State<BrailleConverterTool> createState() => _BrailleConverterToolState();
}

class _BrailleConverterToolState extends State<BrailleConverterTool> {
  final _ctrl = TextEditingController(text: 'fahmtools');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final out = _ctrl.text.toLowerCase().split('').map((c) => _kBraille[c] ?? c).join();
    return CanonToolScroll(
      children: [
        TextField(
          controller: _ctrl,
          style: const TextStyle(fontSize: 18),
          onChanged: (_) => setState(() {}),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
          child: SelectableText(out, style: const TextStyle(fontSize: 40, letterSpacing: 4)),
        ),
        CanonCopyBar(value: out, label: 'Copy Braille'),
      ],
    );
  }
}

// 9. CIPHER DECODER
class CipherDecoderTool extends StatefulWidget {
  const CipherDecoderTool({super.key});
  @override
  State<CipherDecoderTool> createState() => _CipherDecoderToolState();
}

class _CipherDecoderToolState extends State<CipherDecoderTool> {
  final _ctrl = TextEditingController(text: 'Snuagbbyf vf ybpny!');
  String _mode = 'caesar';
  int _shift = 13;

  String _caesar(String s, int sh) {
    return String.fromCharCodes(s.codeUnits.map((u) {
      if (u >= 65 && u <= 90) return ((u - 65 + sh + 26) % 26) + 65;
      if (u >= 97 && u <= 122) return ((u - 97 + sh + 26) % 26) + 97;
      return u;
    }));
  }

  String _atbash(String s) {
    return String.fromCharCodes(s.codeUnits.map((u) {
      if (u >= 65 && u <= 90) return 65 + (25 - (u - 65));
      if (u >= 97 && u <= 122) return 97 + (25 - (u - 97));
      return u;
    }));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final out = _mode == 'caesar' ? _caesar(_ctrl.text, _shift) : _atbash(_ctrl.text);
    return CanonToolScroll(
      children: [
        CanonSegmented<String>(
          options: const [('caesar', 'Caesar / ROT'), ('atbash', 'Atbash Mirror')],
          selected: _mode,
          onChanged: (v) => setState(() => _mode = v),
        ),
        TextField(
          controller: _ctrl,
          maxLines: 3,
          style: const TextStyle(fontFamily: 'monospace'),
          onChanged: (_) => setState(() {}),
        ),
        if (_mode == 'caesar')
          CanonPanel(
            title: 'Shift · +$_shift',
            child: Slider(min: 0, max: 25, divisions: 25, value: _shift.toDouble(), onChanged: (v) => setState(() => _shift = v.round())),
          ),
        CanonPanel(title: 'Decoded Result', child: CanonCodeBox(text: out)),
        CanonCopyBar(value: out),
        CanonPanel(
          title: 'Brute Force (All 26 Shifts)',
          child: Column(
            children: [
              for (var s = 0; s < 26; s++)
                InkWell(
                  onTap: () => setState(() {
                    _mode = 'caesar';
                    _shift = s;
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
                    color: _mode == 'caesar' && _shift == s ? p.primarySoft : Colors.transparent,
                    child: Row(
                      children: [
                        CanonBadge(text: '+$s'),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _caesar(_ctrl.text, s),
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
                          ),
                        ),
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
