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

// Shared image decode / export helper using built-in dart:ui
class _LoadedImage {
  _LoadedImage({
    required this.name,
    required this.image,
    required this.rgba,
    required this.width,
    required this.height,
  });

  final String name;
  final ui.Image image;
  final Uint8List rgba;
  final int width;
  final int height;

  Color pixelAt(int x, int y) {
    final cx = x.clamp(0, width - 1);
    final cy = y.clamp(0, height - 1);
    final i = (cy * width + cx) * 4;
    return Color.fromARGB(rgba[i + 3], rgba[i], rgba[i + 1], rgba[i + 2]);
  }

  void dispose() => image.dispose();
}

Future<_LoadedImage?> _pickAndDecodeImage() async {
  final picked = await MediaBridge.pickFile(mime: 'image/*');
  if (picked == null || picked.path.isEmpty) return null;
  final bytes = await File(picked.path).readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  final img = frame.image;
  final byteData = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  codec.dispose();
  if (byteData == null) {
    img.dispose();
    return null;
  }
  return _LoadedImage(
    name: picked.name,
    image: img,
    rgba: byteData.buffer.asUint8List(),
    width: img.width,
    height: img.height,
  );
}

String _hexOf(Color c) {
  final r = ((c.r * 255).round() & 0xff).toRadixString(16).padLeft(2, '0');
  final g = ((c.g * 255).round() & 0xff).toRadixString(16).padLeft(2, '0');
  final b = ((c.b * 255).round() & 0xff).toRadixString(16).padLeft(2, '0');
  return '#${(r + g + b).toUpperCase()}';
}

String _hslOf(Color c) {
  final hsl = HSLColor.fromColor(c);
  return 'hsl(${hsl.hue.round()}, ${(hsl.saturation * 100).round()}%, ${(hsl.lightness * 100).round()}%)';
}

Future<Uint8List?> _renderPng(
  int width,
  int height,
  void Function(Canvas canvas, Size size) draw,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()));
  draw(canvas, Size(width.toDouble(), height.toDouble()));
  final picture = recorder.endRecording();
  final out = await picture.toImage(width, height);
  final data = await out.toByteData(format: ui.ImageByteFormat.png);
  out.dispose();
  picture.dispose();
  return data?.buffer.asUint8List();
}

// ---------------------------------------------------------------------------
// 1. SHAVIAN TRANSLITERATOR (Turbo-nerd Stuff)
// ---------------------------------------------------------------------------
const _shavianWords = <String, String>{
  'the': '𐑞', 'of': '𐑝', 'and': '𐑯', 'to': '𐑑', 'for': '𐑓', 'a': '𐑩',
  'is': '𐑦𐑟', 'in': '𐑦𐑯', 'it': '𐑦𐑑', 'you': '𐑿', 'that': '𐑞𐑨𐑑',
  'this': '𐑞𐑦𐑕', 'with': '𐑢𐑦𐑞', 'are': '𐑸', 'be': '𐑚𐑰', 'have': '𐑣𐑨𐑝',
  'was': '𐑢𐑪𐑟', 'not': '𐑯𐑪𐑑', 'but': '𐑚𐑳𐑑', 'on': '𐑪𐑯', 'at': '𐑨𐑑',
  'by': '𐑚𐑲', 'from': '𐑓𐑮𐑪𐑥', 'hello': '𐑣𐑧𐑤𐑴', 'world': '𐑢𐑻𐑤𐑛',
  'english': '𐑦𐑙𐑜𐑤𐑦𐑖', 'shavian': '𐑖𐑱𐑝𐑾𐑯', 'tools': '𐑑𐑵𐑤𐑟',
  'quick': '𐑒𐑢𐑦𐑒', 'brown': '𐑚𐑮𐑬𐑯', 'fox': '𐑓𐑪𐑒𐑕', 'jumps': '𐑡𐑳𐑥𐑐𐑕',
  'over': '𐑴𐑝𐑼', 'lazy': '𐑤𐑱𐑟𐑦', 'dog': '𐑛𐑪𐑜',
};

const _shavianDigraphs = <String, String>{
  'sh': '𐑖', 'ch': '𐑗', 'th': '𐑔', 'ng': '𐑙', 'ee': '𐑰', 'oo': '𐑵',
  'ai': '𐑱', 'ay': '𐑱', 'oa': '𐑴', 'ou': '𐑬', 'ow': '𐑬', 'oi': '𐑶',
  'oy': '𐑶', 'ar': '𐑸', 'or': '𐑹', 'er': '𐑼', 'ir': '𐑻', 'ur': '𐑻',
  'ph': '𐑓', 'wh': '𐑢', 'qu': '𐑒𐑢', 'ck': '𐑒',
};

const _shavianLetters = <String, String>{
  'a': '𐑨', 'b': '𐑚', 'c': '𐑒', 'd': '𐑛', 'e': '𐑧', 'f': '𐑓', 'g': '𐑜',
  'h': '𐑣', 'i': '𐑦', 'j': '𐑡', 'k': '𐑒', 'l': '𐑤', 'm': '𐑥', 'n': '𐑯',
  'o': '𐑪', 'p': '𐑐', 'q': '𐑒', 'r': '𐑮', 's': '𐑕', 't': '𐑑', 'u': '𐑳',
  'v': '𐑝', 'w': '𐑢', 'x': '𐑒𐑕', 'y': '𐑘', 'z': '𐑟',
};

String _toShavian(String input) {
  return input.replaceAllMapped(RegExp(r"[A-Za-z']+"), (m) {
    final raw = m.group(0)!;
    final lower = raw.toLowerCase();
    final dict = _shavianWords[lower];
    if (dict != null) return dict;
    final buf = StringBuffer();
    var i = 0;
    while (i < lower.length) {
      if (i + 1 < lower.length) {
        final pair = lower.substring(i, i + 2);
        final d = _shavianDigraphs[pair];
        if (d != null) {
          buf.write(d);
          i += 2;
          continue;
        }
      }
      final ch = lower[i];
      buf.write(_shavianLetters[ch] ?? ch);
      i++;
    }
    return buf.toString();
  });
}

class ShavianTransliteratorTool extends StatefulWidget {
  const ShavianTransliteratorTool({super.key});
  @override
  State<ShavianTransliteratorTool> createState() => _ShavianTransliteratorToolState();
}

class _ShavianTransliteratorToolState extends State<ShavianTransliteratorTool> {
  final _ctrl = TextEditingController(text: 'The quick brown fox jumps over the lazy dog.');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final output = _toShavian(_ctrl.text);
    return CanonToolScroll(
      children: [
        CanonSectionHead(title: 'English Input', icon: Icons.translate),
        const SizedBox(height: 8),
        TextField(
          controller: _ctrl,
          maxLines: 4,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(hintText: 'Type English text...'),
        ),
        const SizedBox(height: 16),
        CanonSectionHead(title: 'Shavian Output', trailing: '${output.runes.length} glyphs'),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
          child: SelectableText(
            output.isEmpty ? '—' : output,
            style: const TextStyle(fontSize: 22, height: 1.45),
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: output.isEmpty ? null : () => copyWithToast(context, output, 'Shavian copied'),
          icon: const Icon(Icons.copy, size: 16),
          label: const Text('Copy Shavian'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 2. FILE ENCRYPTER (Security — SHA-256 CTR + HMAC-SHA256 authenticated format)
// ---------------------------------------------------------------------------
const _encMagic = [0x46, 0x54, 0x45, 0x31]; // "FTE1"

Uint8List _deriveKey(String password, Uint8List salt, {int rounds = 4000}) {
  var h = sha256.convert([...salt, ...utf8.encode(password)]).bytes;
  for (var i = 1; i < rounds; i++) {
    h = sha256.convert([...h, ...salt, i & 0xff, (i >> 8) & 0xff]).bytes;
  }
  return Uint8List.fromList(h);
}

Uint8List _xorCtr(Uint8List data, Uint8List key, Uint8List nonce) {
  final out = Uint8List(data.length);
  var offset = 0;
  var counter = 0;
  while (offset < data.length) {
    final ctrBytes = [
      (counter >> 24) & 0xff,
      (counter >> 16) & 0xff,
      (counter >> 8) & 0xff,
      counter & 0xff,
    ];
    final block = Hmac(sha256, key).convert([...nonce, ...ctrBytes]).bytes;
    final n = min(block.length, data.length - offset);
    for (var i = 0; i < n; i++) {
      out[offset + i] = data[offset + i] ^ block[i];
    }
    offset += n;
    counter++;
  }
  return out;
}

Uint8List _encryptBytes(Uint8List plain, String password) {
  final rng = Random.secure();
  final salt = Uint8List.fromList(List.generate(16, (_) => rng.nextInt(256)));
  final nonce = Uint8List.fromList(List.generate(16, (_) => rng.nextInt(256)));
  final master = _deriveKey(password, salt);
  final encKey = Uint8List.fromList(sha256.convert([...master, 1]).bytes);
  final macKey = Uint8List.fromList(sha256.convert([...master, 2]).bytes);
  final cipher = _xorCtr(plain, encKey, nonce);
  final payload = BytesBuilder()
    ..add(_encMagic)
    ..add(salt)
    ..add(nonce)
    ..add(cipher);
  final headerAndCipher = payload.toBytes();
  final tag = Hmac(sha256, macKey).convert(headerAndCipher).bytes;
  return (BytesBuilder()
        ..add(headerAndCipher)
        ..add(tag))
      .toBytes();
}

Uint8List _decryptBytes(Uint8List blob, String password) {
  if (blob.length < 4 + 16 + 16 + 32) {
    throw const FormatException('File is too small or not a valid FTE1 file.');
  }
  for (var i = 0; i < 4; i++) {
    if (blob[i] != _encMagic[i]) {
      throw const FormatException('Unknown header (expected FTE1 encrypted file).');
    }
  }
  final salt = blob.sublist(4, 20);
  final nonce = blob.sublist(20, 36);
  final bodyEnd = blob.length - 32;
  final cipher = blob.sublist(36, bodyEnd);
  final storedTag = blob.sublist(bodyEnd);
  final master = _deriveKey(password, salt);
  final encKey = Uint8List.fromList(sha256.convert([...master, 1]).bytes);
  final macKey = Uint8List.fromList(sha256.convert([...master, 2]).bytes);
  final expected = Hmac(sha256, macKey).convert(blob.sublist(0, bodyEnd)).bytes;
  var diff = 0;
  for (var i = 0; i < 32; i++) {
    diff |= storedTag[i] ^ expected[i];
  }
  if (diff != 0) {
    throw const FormatException('Wrong passphrase or file was modified.');
  }
  return _xorCtr(cipher, encKey, nonce);
}

class FileEncrypterTool extends StatefulWidget {
  const FileEncrypterTool({super.key});
  @override
  State<FileEncrypterTool> createState() => _FileEncrypterToolState();
}

class _FileEncrypterToolState extends State<FileEncrypterTool> {
  final _passCtrl = TextEditingController();
  PickedMediaFile? _file;
  bool _encryptMode = true;
  bool _busy = false;
  String? _status;

  @override
  void dispose() {
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final f = await MediaBridge.pickFile(mime: '*/*');
    if (f != null && mounted) {
      setState(() {
        _file = f;
        _status = null;
        _encryptMode = !f.name.toLowerCase().endsWith('.ftenc');
      });
    }
  }

  Future<void> _run() async {
    if (_file == null || _passCtrl.text.isEmpty) return;
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      final raw = await File(_file!.path).readAsBytes();
      final out = _encryptMode
          ? _encryptBytes(raw, _passCtrl.text)
          : _decryptBytes(raw, _passCtrl.text);
      final outName = _encryptMode
          ? '${_file!.name}.ftenc'
          : _file!.name.replaceAll(RegExp(r'\.ftenc$', caseSensitive: false), '');
      final ok = await MediaBridge.saveBytes(
        bytes: out,
        suggestedName: outName.isEmpty ? 'decrypted-file' : outName,
      );
      if (mounted) {
        setState(() {
          _status = ok
              ? '${_encryptMode ? "Encrypted" : "Decrypted"} & saved (${formatBytes(out.length)})'
              : 'Save cancelled';
        });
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
        CanonSectionHead(title: 'Local File Encryption', trailing: 'FTE1 · HMAC-SHA256'),
        const SizedBox(height: 10),
        Row(
          children: [
            ChoiceChip(
              label: const Text('Encrypt'),
              selected: _encryptMode,
              onSelected: (_) => setState(() => _encryptMode = true),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Decrypt'),
              selected: !_encryptMode,
              onSelected: (_) => setState(() => _encryptMode = false),
            ),
          ],
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _busy ? null : _pick,
          icon: const Icon(Icons.folder_open, size: 16),
          label: Text(_file == null ? 'Pick File' : '${_file!.name} (${formatBytes(_file!.size)})'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _passCtrl,
          obscureText: true,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Passphrase',
            hintText: 'Enter a strong passphrase',
          ),
        ),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          onPressed: (_busy || _file == null || _passCtrl.text.isEmpty) ? null : _run,
          icon: Icon(_encryptMode ? Icons.lock_outline : Icons.lock_open, size: 16),
          label: Text(_busy
              ? 'Processing...'
              : (_encryptMode ? 'Encrypt & Save .ftenc' : 'Decrypt & Save')),
        ),
        if (_status != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
            child: Text(_status!, style: TextStyle(color: p.fg)),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 3. PALETTE EXTRACTOR (Colour)
// ---------------------------------------------------------------------------
List<Color> _extractDominantColors(_LoadedImage img, int count) {
  final buckets = <int, List<int>>{}; // key -> [rSum, gSum, bSum, n]
  final step = max(1, sqrt((img.width * img.height) / 10000).floor());
  for (var y = 0; y < img.height; y += step) {
    for (var x = 0; x < img.width; x += step) {
      final i = (y * img.width + x) * 4;
      if (img.rgba[i + 3] < 128) continue;
      final r = img.rgba[i], g = img.rgba[i + 1], b = img.rgba[i + 2];
      final key = ((r >> 4) << 8) | ((g >> 4) << 4) | (b >> 4);
      final acc = buckets.putIfAbsent(key, () => [0, 0, 0, 0]);
      acc[0] += r;
      acc[1] += g;
      acc[2] += b;
      acc[3] += 1;
    }
  }
  final sorted = buckets.values.toList()..sort((a, b) => b[3].compareTo(a[3]));
  final out = <Color>[];
  for (final acc in sorted) {
    final c = Color.fromARGB(255, acc[0] ~/ acc[3], acc[1] ~/ acc[3], acc[2] ~/ acc[3]);
    final tooClose = out.any((e) {
      final dr = (e.r - c.r) * 255;
      final dg = (e.g - c.g) * 255;
      final db = (e.b - c.b) * 255;
      return dr * dr + dg * dg + db * db < 36 * 36;
    });
    if (!tooClose) out.add(c);
    if (out.length >= count) break;
  }
  return out;
}

class PaletteExtractorTool extends StatefulWidget {
  const PaletteExtractorTool({super.key});
  @override
  State<PaletteExtractorTool> createState() => _PaletteExtractorToolState();
}

class _PaletteExtractorToolState extends State<PaletteExtractorTool> {
  _LoadedImage? _img;
  List<Color> _palette = [];
  int _count = 6;
  bool _busy = false;

  @override
  void dispose() {
    _img?.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() => _busy = true);
    try {
      final loaded = await _pickAndDecodeImage();
      if (loaded != null && mounted) {
        _img?.dispose();
        setState(() {
          _img = loaded;
          _palette = _extractDominantColors(loaded, _count);
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        CanonSectionHead(title: 'Image Source', icon: Icons.image_search_outlined),
        const SizedBox(height: 10),
        Row(
          children: [
            ElevatedButton.icon(
              onPressed: _busy ? null : _pick,
              icon: const Icon(Icons.photo_library_outlined, size: 16),
              label: Text(_img == null ? 'Pick Image' : 'Change Image'),
            ),
            const SizedBox(width: 12),
            Text('$_count colours', style: TextStyle(color: p.mutedFg)),
          ],
        ),
        Slider(
          value: _count.toDouble(),
          min: 3,
          max: 12,
          divisions: 9,
          onChanged: (v) {
            final n = v.round();
            setState(() {
              _count = n;
              if (_img != null) _palette = _extractDominantColors(_img!, n);
            });
          },
        ),
        if (_img != null) ...[
          Container(
            height: 180,
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
            child: Center(child: RawImage(image: _img!.image, fit: BoxFit.contain)),
          ),
          const SizedBox(height: 14),
          CanonSectionHead(title: 'Extracted Palette', trailing: 'Tap swatch to copy'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in _palette)
                InkWell(
                  onTap: () => copyWithToast(context, _hexOf(c), 'Copied ${_hexOf(c)}'),
                  child: Container(
                    width: 104,
                    decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
                    child: Column(
                      children: [
                        Container(height: 52, color: c),
                        Padding(
                          padding: const EdgeInsets.all(6),
                          child: Text(_hexOf(c), style: const TextStyle(fontFamily: 'monospace', fontSize: 12, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              final css = _palette.asMap().entries.map((e) => '--color-${e.key + 1}: ${_hexOf(e.value)};').join('\n');
              copyWithToast(context, css, 'CSS variables copied');
            },
            icon: const Icon(Icons.code, size: 16),
            label: const Text('Copy as CSS Variables'),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 4. PIXEL PICKER (Colour)
// ---------------------------------------------------------------------------
class PixelPickerTool extends StatefulWidget {
  const PixelPickerTool({super.key});
  @override
  State<PixelPickerTool> createState() => _PixelPickerToolState();
}

class _PixelPickerToolState extends State<PixelPickerTool> {
  _LoadedImage? _img;
  Color _picked = const Color(0xFFDF5A2B);
  Offset _rel = const Offset(0.5, 0.5);

  @override
  void dispose() {
    _img?.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final loaded = await _pickAndDecodeImage();
    if (loaded != null && mounted) {
      _img?.dispose();
      setState(() {
        _img = loaded;
        _rel = const Offset(0.5, 0.5);
        _picked = loaded.pixelAt(loaded.width ~/ 2, loaded.height ~/ 2);
      });
    }
  }

  void _sampleAt(Offset local, Size box) {
    final img = _img;
    if (img == null || box.width <= 0 || box.height <= 0) return;
    final rx = (local.dx / box.width).clamp(0.0, 1.0);
    final ry = (local.dy / box.height).clamp(0.0, 1.0);
    setState(() {
      _rel = Offset(rx, ry);
      _picked = img.pixelAt((rx * (img.width - 1)).round(), (ry * (img.height - 1)).round());
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final hex = _hexOf(_picked);
    final rgb = 'rgb(${(_picked.r * 255).round()}, ${(_picked.g * 255).round()}, ${(_picked.b * 255).round()})';
    final hsl = _hslOf(_picked);
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: _pickImage,
          icon: const Icon(Icons.colorize, size: 16),
          label: Text(_img == null ? 'Pick Image to Sample' : 'Change Image (${_img!.width}×${_img!.height})'),
        ),
        const SizedBox(height: 12),
        if (_img != null) ...[
          AspectRatio(
            aspectRatio: _img!.width / max(1, _img!.height),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final sz = Size(constraints.maxWidth, constraints.maxHeight);
                return GestureDetector(
                  onTapDown: (d) => _sampleAt(d.localPosition, sz),
                  onPanUpdate: (d) => _sampleAt(d.localPosition, sz),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      RawImage(image: _img!.image, fit: BoxFit.fill),
                      Positioned(
                        left: _rel.dx * sz.width - 12,
                        top: _rel.dy * sz.height - 12,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _picked,
                            border: Border.all(color: Colors.white, width: 2.5),
                            boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 4)],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
            child: Row(
              children: [
                Container(width: 56, height: 56, decoration: BoxDecoration(color: _picked, border: Border.all(color: p.borderStrong))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(hex, style: const TextStyle(fontFamily: 'monospace', fontSize: 16, fontWeight: FontWeight.w700)),
                      Text(rgb, style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: p.mutedFg)),
                      Text(hsl, style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: p.mutedFg)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy),
                  onPressed: () => copyWithToast(context, hex, 'Copied $hex'),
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
// 5. MATTE GENERATOR (Social Media)
// ---------------------------------------------------------------------------
const _mattePresets = <String, Color>{
  'Paper': Color(0xFFFFFDF7),
  'White': Color(0xFFFFFFFF),
  'Black': Color(0xFF0E0E0E),
  'Slate': Color(0xFF1E293B),
  'Sand': Color(0xFFF3ECE0),
  'Coral': Color(0xFFDF5A2B),
};

class MatteGennyTool extends StatefulWidget {
  const MatteGennyTool({super.key});
  @override
  State<MatteGennyTool> createState() => _MatteGennyToolState();
}

class _MatteGennyToolState extends State<MatteGennyTool> {
  _LoadedImage? _img;
  double _ratio = 1.0;
  double _padding = 0.08;
  Color _bg = const Color(0xFFFFFDF7);
  bool _busy = false;

  @override
  void dispose() {
    _img?.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    final img = _img;
    if (img == null) return;
    setState(() => _busy = true);
    try {
      const outW = 1080;
      final outH = (outW / _ratio).round();
      final png = await _renderPng(outW, outH, (canvas, size) {
        canvas.drawRect(Offset.zero & size, Paint()..color = _bg);
        final pad = min(size.width, size.height) * _padding;
        final availW = size.width - pad * 2;
        final availH = size.height - pad * 2;
        final scale = min(availW / img.width, availH / img.height);
        final dw = img.width * scale;
        final dh = img.height * scale;
        final dst = Rect.fromLTWH((size.width - dw) / 2, (size.height - dh) / 2, dw, dh);
        canvas.drawImageRect(
          img.image,
          Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
          dst,
          Paint()..filterQuality = FilterQuality.high,
        );
      });
      if (png != null) {
        await MediaBridge.saveBytes(bytes: png, suggestedName: 'matte-${img.name}.png', mime: 'image/png');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            final loaded = await _pickAndDecodeImage();
            if (loaded != null && mounted) {
              _img?.dispose();
              setState(() => _img = loaded);
            }
          },
          icon: const Icon(Icons.crop_square, size: 16),
          label: Text(_img == null ? 'Pick Image' : 'Change Image'),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final e in const {'1:1': 1.0, '4:5': 0.8, '9:16': 0.5625, '16:9': 1.777}.entries)
              ChoiceChip(label: Text(e.key), selected: (_ratio - e.value).abs() < 0.01, onSelected: (_) => setState(() => _ratio = e.value)),
          ],
        ),
        const SizedBox(height: 10),
        Text('Padding: ${(_padding * 100).round()}%', style: TextStyle(color: p.mutedFg)),
        Slider(value: _padding, min: 0, max: 0.25, onChanged: (v) => setState(() => _padding = v)),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in _mattePresets.entries)
              ChoiceChip(
                avatar: CircleAvatar(backgroundColor: e.value, radius: 8),
                label: Text(e.key),
                selected: _bg == e.value,
                onSelected: (_) => setState(() => _bg = e.value),
              ),
          ],
        ),
        if (_img != null) ...[
          const SizedBox(height: 14),
          Center(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 280),
              decoration: BoxDecoration(border: Border.all(color: p.borderStrong)),
              child: AspectRatio(
                aspectRatio: _ratio,
                child: Container(
                  color: _bg,
                  padding: EdgeInsets.all(24 * _padding * 4),
                  child: RawImage(image: _img!.image, fit: BoxFit.contain),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _busy ? null : _export,
            icon: const Icon(Icons.download, size: 16),
            label: Text(_busy ? 'Exporting...' : 'Export 1080px PNG'),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 6. SEAMLESS SCROLL GENERATOR (Social Media — Instagram Carousel Splitter)
// ---------------------------------------------------------------------------
class ScrollGennyTool extends StatefulWidget {
  const ScrollGennyTool({super.key});
  @override
  State<ScrollGennyTool> createState() => _ScrollGennyToolState();
}

class _ScrollGennyToolState extends State<ScrollGennyTool> {
  _LoadedImage? _img;
  int _slides = 3;
  double _slideRatio = 1.0; // 1:1 or 4:5
  bool _busy = false;
  String? _status;

  @override
  void dispose() {
    _img?.dispose();
    super.dispose();
  }

  Future<void> _exportAll() async {
    final img = _img;
    if (img == null) return;
    setState(() {
      _busy = true;
      _status = null;
    });
    var saved = 0;
    try {
      const slideW = 1080;
      final slideH = (slideW / _slideRatio).round();
      final totalW = slideW * _slides;
      final scale = max(totalW / img.width, slideH / img.height);
      final drawW = img.width * scale;
      final drawH = img.height * scale;
      final offsetX = (totalW - drawW) / 2;
      final offsetY = (slideH - drawH) / 2;

      for (var i = 0; i < _slides; i++) {
        final png = await _renderPng(slideW, slideH, (canvas, _) {
          canvas.translate(-i * slideW.toDouble(), 0);
          canvas.drawImageRect(
            img.image,
            Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
            Rect.fromLTWH(offsetX, offsetY, drawW, drawH),
            Paint()..filterQuality = FilterQuality.high,
          );
        });
        if (png != null) {
          final ok = await MediaBridge.saveBytes(
            bytes: png,
            suggestedName: 'slide-${i + 1}-of-$_slides.png',
            mime: 'image/png',
          );
          if (ok) saved++;
        }
      }
      if (mounted) setState(() => _status = 'Saved $saved / $_slides carousel slides.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            final loaded = await _pickAndDecodeImage();
            if (loaded != null && mounted) {
              _img?.dispose();
              setState(() {
                _img = loaded;
                _status = null;
              });
            }
          },
          icon: const Icon(Icons.view_carousel_outlined, size: 16),
          label: Text(_img == null ? 'Pick Wide Image' : 'Change Image (${_img!.width}×${_img!.height})'),
        ),
        const SizedBox(height: 12),
        Text('Slides: $_slides', style: TextStyle(color: p.mutedFg)),
        Slider(value: _slides.toDouble(), min: 2, max: 10, divisions: 8, onChanged: (v) => setState(() => _slides = v.round())),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(label: const Text('1:1 Square'), selected: _slideRatio == 1.0, onSelected: (_) => setState(() => _slideRatio = 1.0)),
            ChoiceChip(label: const Text('4:5 Portrait'), selected: _slideRatio == 0.8, onSelected: (_) => setState(() => _slideRatio = 0.8)),
          ],
        ),
        if (_img != null) ...[
          const SizedBox(height: 14),
          Container(
            height: 150,
            decoration: BoxDecoration(border: Border.all(color: p.borderStrong)),
            child: Stack(
              fit: StackFit.expand,
              children: [
                RawImage(image: _img!.image, fit: BoxFit.cover),
                Row(
                  children: List.generate(
                    _slides,
                    (i) => Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border(right: i < _slides - 1 ? const BorderSide(color: Colors.white, width: 2) : BorderSide.none),
                        ),
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: Container(
                            margin: const EdgeInsets.all(4),
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                            color: Colors.black54,
                            child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 10)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _busy ? null : _exportAll,
            icon: const Icon(Icons.download, size: 16),
            label: Text(_busy ? 'Exporting...' : 'Export $_slides PNG Slides'),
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
// 7. SOCIAL MEDIA CROPPER (Social Media)
// ---------------------------------------------------------------------------
const _socialPresets = <(String, int, int)>[
  ('IG Square', 1080, 1080),
  ('IG Portrait', 1080, 1350),
  ('Story / Reel', 1080, 1920),
  ('Bluesky / X', 1600, 900),
  ('X Header', 1500, 500),
  ('YT Thumb', 1280, 720),
];

class SocialCropperTool extends StatefulWidget {
  const SocialCropperTool({super.key});
  @override
  State<SocialCropperTool> createState() => _SocialCropperToolState();
}

class _SocialCropperToolState extends State<SocialCropperTool> {
  _LoadedImage? _img;
  int _presetIdx = 0;
  double _panX = 0.0; // -1..1
  double _panY = 0.0; // -1..1
  bool _busy = false;

  @override
  void dispose() {
    _img?.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    final img = _img;
    if (img == null) return;
    setState(() => _busy = true);
    try {
      final preset = _socialPresets[_presetIdx];
      final outW = preset.$2, outH = preset.$3;
      final png = await _renderPng(outW, outH, (canvas, _) {
        final targetRatio = outW / outH;
        final imgRatio = img.width / img.height;
        double srcW, srcH;
        if (imgRatio > targetRatio) {
          srcH = img.height.toDouble();
          srcW = srcH * targetRatio;
        } else {
          srcW = img.width.toDouble();
          srcH = srcW / targetRatio;
        }
        final maxDx = max(0.0, img.width - srcW);
        final maxDy = max(0.0, img.height - srcH);
        final sx = maxDx * ((_panX + 1) / 2);
        final sy = maxDy * ((_panY + 1) / 2);
        canvas.drawImageRect(
          img.image,
          Rect.fromLTWH(sx, sy, srcW, srcH),
          Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
          Paint()..filterQuality = FilterQuality.high,
        );
      });
      if (png != null) {
        final slug = preset.$1.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
        await MediaBridge.saveBytes(bytes: png, suggestedName: 'crop-$slug.png', mime: 'image/png');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final preset = _socialPresets[_presetIdx];
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            final loaded = await _pickAndDecodeImage();
            if (loaded != null && mounted) {
              _img?.dispose();
              setState(() => _img = loaded);
            }
          },
          icon: const Icon(Icons.crop, size: 16),
          label: Text(_img == null ? 'Pick Image' : 'Change Image'),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _socialPresets.length; i++)
              ChoiceChip(
                label: Text('${_socialPresets[i].$1} (${_socialPresets[i].$2}×${_socialPresets[i].$3})'),
                selected: _presetIdx == i,
                onSelected: (_) => setState(() => _presetIdx = i),
              ),
          ],
        ),
        if (_img != null) ...[
          const SizedBox(height: 12),
          Text('Horizontal position', style: TextStyle(color: p.mutedFg)),
          Slider(value: _panX, min: -1, max: 1, onChanged: (v) => setState(() => _panX = v)),
          Text('Vertical position', style: TextStyle(color: p.mutedFg)),
          Slider(value: _panY, min: -1, max: 1, onChanged: (v) => setState(() => _panY = v)),
          Center(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 240),
              decoration: BoxDecoration(border: Border.all(color: p.primary, width: 2)),
              child: AspectRatio(
                aspectRatio: preset.$2 / preset.$3,
                child: RawImage(
                  image: _img!.image,
                  fit: BoxFit.cover,
                  alignment: Alignment(_panX, _panY),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _busy ? null : _export,
            icon: const Icon(Icons.download, size: 16),
            label: Text(_busy ? 'Cropping...' : 'Export ${preset.$2}×${preset.$3} PNG'),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 8. WATERMARKER (Social Media)
// ---------------------------------------------------------------------------
class WatermarkerTool extends StatefulWidget {
  const WatermarkerTool({super.key});
  @override
  State<WatermarkerTool> createState() => _WatermarkerToolState();
}

class _WatermarkerToolState extends State<WatermarkerTool> {
  final _textCtrl = TextEditingController(text: '© fahmtools');
  _LoadedImage? _img;
  double _opacity = 0.45;
  double _fontSize = 42;
  bool _tiled = false;
  bool _busy = false;

  @override
  void dispose() {
    _textCtrl.dispose();
    _img?.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    final img = _img;
    if (img == null) return;
    setState(() => _busy = true);
    try {
      final png = await _renderPng(img.width, img.height, (canvas, size) {
        canvas.drawImage(img.image, Offset.zero, Paint());
        final text = _textCtrl.text.trim();
        if (text.isEmpty) return;
        final tp = TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(
              color: Colors.white.withValues(alpha: _opacity),
              fontSize: _fontSize,
              fontWeight: FontWeight.w700,
              shadows: [Shadow(color: Colors.black.withValues(alpha: _opacity * 0.7), blurRadius: 4)],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        if (_tiled) {
          canvas.save();
          canvas.rotate(-0.35);
          final stepX = tp.width + 120;
          final stepY = tp.height + 120;
          for (var y = -size.height; y < size.height * 2; y += stepY) {
            for (var x = -size.width; x < size.width * 2; x += stepX) {
              tp.paint(canvas, Offset(x, y));
            }
          }
          canvas.restore();
        } else {
          tp.paint(canvas, Offset(size.width - tp.width - 28, size.height - tp.height - 24));
        }
      });
      if (png != null) {
        await MediaBridge.saveBytes(bytes: png, suggestedName: 'watermarked-${img.name}.png', mime: 'image/png');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            final loaded = await _pickAndDecodeImage();
            if (loaded != null && mounted) {
              _img?.dispose();
              setState(() => _img = loaded);
            }
          },
          icon: const Icon(Icons.branding_watermark_outlined, size: 16),
          label: Text(_img == null ? 'Pick Image' : 'Change Image'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _textCtrl,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(labelText: 'Watermark text'),
        ),
        const SizedBox(height: 10),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Tiled diagonal pattern'),
          value: _tiled,
          onChanged: (v) => setState(() => _tiled = v),
        ),
        Text('Opacity: ${(_opacity * 100).round()}%', style: TextStyle(color: p.mutedFg)),
        Slider(value: _opacity, min: 0.1, max: 1.0, onChanged: (v) => setState(() => _opacity = v)),
        Text('Size: ${_fontSize.round()} px', style: TextStyle(color: p.mutedFg)),
        Slider(value: _fontSize, min: 16, max: 96, onChanged: (v) => setState(() => _fontSize = v)),
        if (_img != null) ...[
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _busy ? null : _export,
            icon: const Icon(Icons.download, size: 16),
            label: Text(_busy ? 'Applying...' : 'Export Watermarked PNG'),
          ),
        ],
      ],
    );
  }
}
