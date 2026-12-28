import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/canon_theme.dart';
import '../utils/helpers.dart';
import '../utils/media_bridge.dart';
import '../widgets/canon_widgets.dart';

// ---------------------------------------------------------------------------
// 1. TEXT EDITOR (Distraction-free Markdown Writer with Auto-save)
// ---------------------------------------------------------------------------
class TextEditorTool extends StatefulWidget {
  const TextEditorTool({super.key});
  @override
  State<TextEditorTool> createState() => _TextEditorToolState();
}

class _TextEditorToolState extends State<TextEditorTool> {
  final _ctrl = TextEditingController();
  bool _preview = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('ft_md_draft');
      if (mounted) {
        _ctrl.text = saved ?? '# Untitled Note\n\nStart writing in **Markdown** — auto-saved locally on your device.\n\n- Zero cloud\n- Zero tracking\n- Instant export\n';
        setState(() => _loaded = true);
      }
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  Future<void> _saveDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('ft_md_draft', _ctrl.text);
    } catch (_) {}
  }

  void _insert(String before, [String after = '']) {
    final sel = _ctrl.selection;
    final text = _ctrl.text;
    if (!sel.isValid) {
      _ctrl.text = '$text$before$after';
    } else {
      final selected = sel.textInside(text);
      _ctrl.value = TextEditingValue(
        text: text.replaceRange(sel.start, sel.end, '$before$selected$after'),
        selection: TextSelection.collapsed(offset: sel.start + before.length + selected.length),
      );
    }
    _saveDraft();
    setState(() {});
  }

  List<Widget> _buildPreview(CanonPalette p) {
    final lines = _ctrl.text.split('\n');
    final widgets = <Widget>[];
    for (final line in lines) {
      if (line.startsWith('### ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: Text(line.substring(4), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ));
      } else if (line.startsWith('## ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Text(line.substring(3), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
        ));
      } else if (line.startsWith('# ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Text(line.substring(2), style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: p.primary)),
        ));
      } else if (line.startsWith('> ')) {
        widgets.add(Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(border: Border(left: BorderSide(color: p.primary, width: 3)), color: p.muted),
          child: Text(line.substring(2), style: TextStyle(fontStyle: FontStyle.italic, color: p.fg)),
        ));
      } else if (line.startsWith('- ') || line.startsWith('* ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(left: 12, top: 2, bottom: 2),
          child: Text('• ${line.substring(2)}', style: const TextStyle(fontSize: 14, height: 1.45)),
        ));
      } else if (line.trim() == '---') {
        widgets.add(Divider(color: p.borderStrong, height: 20));
      } else if (line.trim().isEmpty) {
        widgets.add(const SizedBox(height: 8));
      } else {
        widgets.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Text(line.replaceAll('**', '').replaceAll('`', ''), style: const TextStyle(fontSize: 14, height: 1.5)),
        ));
      }
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final words = _ctrl.text.trim().isEmpty ? 0 : _ctrl.text.trim().split(RegExp(r'\s+')).length;
    final mins = (words / 200).ceil();
    return CanonToolScroll(
      children: [
        CanonSectionHead(
          title: 'Markdown Editor',
          trailing: '$words words · ~$mins min read',
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            ChoiceChip(label: const Text('Write'), selected: !_preview, onSelected: (_) => setState(() => _preview = false)),
            ChoiceChip(label: const Text('Preview'), selected: _preview, onSelected: (_) => setState(() => _preview = true)),
            if (!_preview) ...[
              ActionChip(label: const Text('H1'), onPressed: () => _insert('# ')),
              ActionChip(label: const Text('H2'), onPressed: () => _insert('## ')),
              ActionChip(label: const Text('Bold'), onPressed: () => _insert('**', '**')),
              ActionChip(label: const Text('Code'), onPressed: () => _insert('`', '`')),
              ActionChip(label: const Text('List'), onPressed: () => _insert('- ')),
              ActionChip(label: const Text('Quote'), onPressed: () => _insert('> ')),
            ],
          ],
        ),
        const SizedBox(height: 10),
        if (!_loaded)
          const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
        else if (_preview)
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 260),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: _buildPreview(p)),
          )
        else
          TextField(
            controller: _ctrl,
            maxLines: 14,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.5),
            onChanged: (_) {
              _saveDraft();
              setState(() {});
            },
            decoration: const InputDecoration(hintText: 'Write Markdown here...'),
          ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ElevatedButton.icon(
              onPressed: () => copyWithToast(context, _ctrl.text, 'Markdown copied'),
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Copy'),
            ),
            OutlinedButton.icon(
              onPressed: () => MediaBridge.saveBytes(
                bytes: Uint8List.fromList(utf8.encode(_ctrl.text)),
                suggestedName: 'note.md',
                mime: 'text/markdown',
              ),
              icon: const Icon(Icons.download, size: 16),
              label: const Text('Save .md'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final f = await MediaBridge.pickFile(mime: 'text/*');
                if (f != null && f.path.isNotEmpty) {
                  final content = await File(f.path).readAsString();
                  if (mounted) {
                    setState(() => _ctrl.text = content);
                    _saveDraft();
                  }
                }
              },
              icon: const Icon(Icons.folder_open, size: 16),
              label: const Text('Open File'),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 2. DOCUMENT CONVERTER (Markdown / HTML / Plain Text / LaTeX)
// ---------------------------------------------------------------------------
String _mdToHtml(String md) {
  final lines = md.split('\n');
  final out = StringBuffer();
  var inList = false;
  String inline(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAllMapped(RegExp(r'\*\*(.+?)\*\*'), (m) => '<strong>${m[1]}</strong>')
      .replaceAllMapped(RegExp(r'\*(.+?)\*'), (m) => '<em>${m[1]}</em>')
      .replaceAllMapped(RegExp(r'`(.+?)`'), (m) => '<code>${m[1]}</code>')
      .replaceAllMapped(RegExp(r'\[(.+?)\]\((.+?)\)'), (m) => '<a href="${m[2]}">${m[1]}</a>');

  for (final raw in lines) {
    final l = raw.trimRight();
    if (l.startsWith('- ') || l.startsWith('* ')) {
      if (!inList) {
        out.writeln('<ul>');
        inList = true;
      }
      out.writeln('  <li>${inline(l.substring(2))}</li>');
      continue;
    } else if (inList) {
      out.writeln('</ul>');
      inList = false;
    }
    if (l.startsWith('### ')) {
      out.writeln('<h3>${inline(l.substring(4))}</h3>');
    } else if (l.startsWith('## ')) {
      out.writeln('<h2>${inline(l.substring(3))}</h2>');
    } else if (l.startsWith('# ')) {
      out.writeln('<h1>${inline(l.substring(2))}</h1>');
    } else if (l.startsWith('> ')) {
      out.writeln('<blockquote>${inline(l.substring(2))}</blockquote>');
    } else if (l.trim() == '---') {
      out.writeln('<hr>');
    } else if (l.trim().isNotEmpty) {
      out.writeln('<p>${inline(l)}</p>');
    }
  }
  if (inList) out.writeln('</ul>');
  return out.toString().trim();
}

String _mdToPlain(String md) {
  return md
      .replaceAll(RegExp(r'^#{1,6}\s+', multiLine: true), '')
      .replaceAll(RegExp(r'^>\s+', multiLine: true), '')
      .replaceAllMapped(RegExp(r'\[(.+?)\]\((.+?)\)'), (m) => '${m[1]} (${m[2]})')
      .replaceAll('**', '')
      .replaceAll('*', '')
      .replaceAll('`', '')
      .trim();
}

String _mdToLatex(String md) {
  final out = StringBuffer();
  out.writeln(r'\documentclass{article}');
  out.writeln(r'\begin{document}');
  for (final l in md.split('\n')) {
    var s = l.replaceAll(RegExp(r'([%&_$#])'), r'\$1');
    s = s
        .replaceAllMapped(RegExp(r'\*\*(.+?)\*\*'), (m) => '\\textbf{${m[1]}}')
        .replaceAllMapped(RegExp(r'\*(.+?)\*'), (m) => '\\textit{${m[1]}}')
        .replaceAllMapped(RegExp(r'`(.+?)`'), (m) => '\\texttt{${m[1]}}');
    if (s.startsWith('### ')) {
      out.writeln('\\subsubsection{${s.substring(4)}}');
    } else if (s.startsWith('## ')) {
      out.writeln('\\subsection{${s.substring(3)}}');
    } else if (s.startsWith('# ')) {
      out.writeln('\\section{${s.substring(2)}}');
    } else if (s.startsWith('- ') || s.startsWith('* ')) {
      out.writeln('\\item ${s.substring(2)}');
    } else if (s.trim().isNotEmpty) {
      out.writeln('$s\n');
    }
  }
  out.writeln(r'\end{document}');
  return out.toString().trim();
}

String _htmlToMd(String html) {
  return html
      .replaceAllMapped(RegExp(r'<h1[^>]*>(.*?)</h1>', caseSensitive: false), (m) => '# ${m[1]}\n')
      .replaceAllMapped(RegExp(r'<h2[^>]*>(.*?)</h2>', caseSensitive: false), (m) => '## ${m[1]}\n')
      .replaceAllMapped(RegExp(r'<h3[^>]*>(.*?)</h3>', caseSensitive: false), (m) => '### ${m[1]}\n')
      .replaceAllMapped(RegExp(r'<(strong|b)[^>]*>(.*?)</\1>', caseSensitive: false), (m) => '**${m[2]}**')
      .replaceAllMapped(RegExp(r'<(em|i)[^>]*>(.*?)</\1>', caseSensitive: false), (m) => '*${m[2]}*')
      .replaceAllMapped(RegExp(r'<code[^>]*>(.*?)</code>', caseSensitive: false), (m) => '`${m[1]}`')
      .replaceAllMapped(RegExp(r'<li[^>]*>(.*?)</li>', caseSensitive: false), (m) => '- ${m[1]}')
      .replaceAllMapped(RegExp(r'<a[^>]*href="([^"]*)"[^>]*>(.*?)</a>', caseSensitive: false), (m) => '[${m[2]}](${m[1]})')
      .replaceAll(RegExp(r'</p>|<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .trim();
}

class DocConverterTool extends StatefulWidget {
  const DocConverterTool({super.key});
  @override
  State<DocConverterTool> createState() => _DocConverterToolState();
}

class _DocConverterToolState extends State<DocConverterTool> {
  final _ctrl = TextEditingController(text: '# Hello FahmTools\n\nConvert **Markdown** to *HTML*, Plain Text, or `LaTeX` locally.\n\n- Fast\n- Private\n- Offline');
  String _from = 'md';
  String _to = 'html';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String _convert() {
    final md = _from == 'html' ? _htmlToMd(_ctrl.text) : _ctrl.text;
    return switch (_to) {
      'html' => _mdToHtml(md),
      'txt' => _mdToPlain(md),
      'tex' => _mdToLatex(md),
      _ => md,
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final out = _convert();
    return CanonToolScroll(
      children: [
        CanonSectionHead(title: 'Input Format'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final e in const {'md': 'Markdown', 'html': 'HTML', 'txt': 'Plain Text'}.entries)
              ChoiceChip(label: Text(e.value), selected: _from == e.key, onSelected: (_) => setState(() => _from = e.key)),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _ctrl,
          maxLines: 7,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 14),
        CanonSectionHead(title: 'Output Format'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final e in const {'html': 'HTML', 'md': 'Markdown', 'txt': 'Plain Text', 'tex': 'LaTeX'}.entries)
              ChoiceChip(label: Text(e.value), selected: _to == e.key, onSelected: (_) => setState(() => _to = e.key)),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
          child: SelectableText(out, style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5, height: 1.4)),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            ElevatedButton.icon(
              onPressed: () => copyWithToast(context, out, 'Converted output copied'),
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Copy'),
            ),
            OutlinedButton.icon(
              onPressed: () => MediaBridge.saveBytes(
                bytes: Uint8List.fromList(utf8.encode(out)),
                suggestedName: 'converted.$_to',
              ),
              icon: const Icon(Icons.download, size: 16),
              label: Text('Save .$_to'),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 3. FONT FILE EXPLORER (Pure-Dart SFNT / TTF / OTF Binary Inspector)
// ---------------------------------------------------------------------------
class _SfntTable {
  const _SfntTable({
    required this.tag,
    required this.checksum,
    required this.offset,
    required this.length,
  });
  final String tag;
  final int checksum;
  final int offset;
  final int length;
}

class _SfntInfo {
  const _SfntInfo({
    required this.flavor,
    required this.tables,
    required this.names,
    required this.unitsPerEm,
  });
  final String flavor;
  final List<_SfntTable> tables;
  final Map<String, String> names;
  final int? unitsPerEm;
}

_SfntInfo? _parseSfnt(Uint8List bytes) {
  if (bytes.length < 12) return null;
  final bd = ByteData.sublistView(bytes);
  final sfnt = bd.getUint32(0);
  final flavor = sfnt == 0x4F54544F
      ? 'OpenType (CFF)'
      : (sfnt == 0x00010000 || sfnt == 0x74727565 ? 'TrueType' : 'Unknown');
  final numTables = bd.getUint16(4);
  if (bytes.length < 12 + numTables * 16) return null;
  final tables = <_SfntTable>[];
  for (var i = 0; i < numTables; i++) {
    final pos = 12 + i * 16;
    final tag = String.fromCharCodes(bytes.sublist(pos, pos + 4));
    final checksum = bd.getUint32(pos + 4);
    final offset = bd.getUint32(pos + 8);
    final length = bd.getUint32(pos + 12);
    tables.add(_SfntTable(tag: tag, checksum: checksum, offset: offset, length: length));
  }

  // Parse `head` unitsPerEm
  int? upm;
  final headTbl = tables.where((t) => t.tag == 'head').firstOrNull;
  if (headTbl != null && headTbl.offset + 20 <= bytes.length) {
    upm = bd.getUint16(headTbl.offset + 18);
  }

  // Parse `name` table strings
  const nameLabels = <int, String>{
    0: 'Copyright',
    1: 'Family',
    2: 'Subfamily',
    4: 'Full Name',
    5: 'Version',
    6: 'PostScript Name',
    8: 'Manufacturer',
    9: 'Designer',
    13: 'License',
  };
  final names = <String, String>{};
  final nameTbl = tables.where((t) => t.tag == 'name').firstOrNull;
  if (nameTbl != null && nameTbl.offset + 6 <= bytes.length) {
    final base = nameTbl.offset;
    final count = bd.getUint16(base + 2);
    final storageOff = base + bd.getUint16(base + 4);
    for (var i = 0; i < count; i++) {
      final rec = base + 6 + i * 12;
      if (rec + 12 > bytes.length) break;
      final platform = bd.getUint16(rec);
      final nameId = bd.getUint16(rec + 6);
      final strLen = bd.getUint16(rec + 8);
      final strOff = storageOff + bd.getUint16(rec + 10);
      final label = nameLabels[nameId];
      if (label == null || names.containsKey(label)) continue;
      if (strOff + strLen > bytes.length) continue;
      final slice = bytes.sublist(strOff, strOff + strLen);
      if (platform == 3 && strLen.isEven) {
        final codes = List<int>.generate(strLen ~/ 2, (j) => (slice[j * 2] << 8) | slice[j * 2 + 1]);
        names[label] = String.fromCharCodes(codes).trim();
      } else if (platform == 1) {
        names[label] = ascii.decode(slice, allowInvalid: true).trim();
      }
    }
  }
  return _SfntInfo(flavor: flavor, tables: tables, names: names, unitsPerEm: upm);
}

class FontExplorerTool extends StatefulWidget {
  const FontExplorerTool({super.key});
  @override
  State<FontExplorerTool> createState() => _FontExplorerToolState();
}

class _FontExplorerToolState extends State<FontExplorerTool> {
  String? _fileName;
  int _fileSize = 0;
  _SfntInfo? _info;
  String? _err;

  Future<void> _pick() async {
    final f = await MediaBridge.pickFile(mime: '*/*');
    if (f == null || f.path.isEmpty) return;
    final bytes = await File(f.path).readAsBytes();
    final parsed = _parseSfnt(bytes);
    if (mounted) {
      setState(() {
        _fileName = f.name;
        _fileSize = bytes.length;
        _info = parsed;
        _err = parsed == null ? 'Not a valid TTF/OTF SFNT font file.' : null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final info = _info;
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: _pick,
          icon: const Icon(Icons.font_download_outlined, size: 16),
          label: Text(_fileName == null ? 'Pick .TTF / .OTF Font' : 'Change Font ($_fileName)'),
        ),
        if (_err != null) ...[
          const SizedBox(height: 12),
          Text(_err!, style: TextStyle(color: p.destructive)),
        ],
        if (info != null) ...[
          const SizedBox(height: 14),
          CanonSectionHead(title: 'Font Metadata', trailing: '${info.flavor} · ${formatBytes(_fileSize)}'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (info.unitsPerEm != null)
                  Text('Units per EM: ${info.unitsPerEm}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5)),
                for (final e in info.names.entries)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(color: p.fg, fontSize: 13),
                        children: [
                          TextSpan(text: '${e.key}: ', style: const TextStyle(fontWeight: FontWeight.w700)),
                          TextSpan(text: e.value),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          CanonSectionHead(title: 'SFNT Tables', trailing: '${info.tables.length} tables'),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(color: p.card, border: Border.all(color: p.borderStrong)),
            child: Column(
              children: [
                for (final t in info.tables)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.border))),
                    child: Row(
                      children: [
                        SizedBox(width: 56, child: Text(t.tag, style: TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700, color: p.primary))),
                        Text('off ${t.offset}', style: TextStyle(fontFamily: 'monospace', fontSize: 11.5, color: p.mutedFg)),
                        const Spacer(),
                        Text(formatBytes(t.length), style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                      ],
                    ),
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
// 4. FONT SUBSETTER (Table Stripper & Repacker for TTF/OTF)
// ---------------------------------------------------------------------------
class FontSubsetterTool extends StatefulWidget {
  const FontSubsetterTool({super.key});
  @override
  State<FontSubsetterTool> createState() => _FontSubsetterToolState();
}

class _FontSubsetterToolState extends State<FontSubsetterTool> {
  String? _fileName;
  Uint8List? _rawBytes;
  _SfntInfo? _info;
  final Set<String> _dropTags = {'DSIG'};
  String? _status;

  static const _optionalTags = {'DSIG', 'GPOS', 'GSUB', 'GDEF', 'JSTF', 'MATH', 'CBDT', 'CBLC', 'COLR', 'CPAL', 'hdmx', 'VDMX', 'LTSH'};

  Future<void> _pick() async {
    final f = await MediaBridge.pickFile(mime: '*/*');
    if (f == null || f.path.isEmpty) return;
    final bytes = await File(f.path).readAsBytes();
    final parsed = _parseSfnt(bytes);
    if (mounted) {
      setState(() {
        _fileName = f.name;
        _rawBytes = bytes;
        _info = parsed;
        _dropTags
          ..clear()
          ..addAll(parsed?.tables.map((t) => t.tag).where(_optionalTags.contains) ?? const []);
        _status = null;
      });
    }
  }

  Future<void> _repackAndSave() async {
    final raw = _rawBytes;
    final info = _info;
    if (raw == null || info == null) return;
    final keep = info.tables.where((t) => !_dropTags.contains(t.tag) && t.offset + t.length <= raw.length).toList();
    final headerLen = 12 + keep.length * 16;
    var cursor = headerLen;
    final out = BytesBuilder();
    final header = ByteData(headerLen);
    final srcBd = ByteData.sublistView(raw);
    header.setUint32(0, srcBd.getUint32(0));
    header.setUint16(4, keep.length);
    var searchRange = 16;
    var entrySelector = 0;
    while (searchRange * 2 <= keep.length * 16) {
      searchRange *= 2;
      entrySelector++;
    }
    header.setUint16(6, searchRange);
    header.setUint16(8, entrySelector);
    header.setUint16(10, keep.length * 16 - searchRange);

    final body = BytesBuilder();
    for (var i = 0; i < keep.length; i++) {
      final t = keep[i];
      final rec = 12 + i * 16;
      final tagBytes = ascii.encode(t.tag.padRight(4));
      for (var j = 0; j < 4; j++) {
        header.setUint8(rec + j, tagBytes[j]);
      }
      header.setUint32(rec + 4, t.checksum);
      header.setUint32(rec + 8, cursor);
      header.setUint32(rec + 12, t.length);
      body.add(raw.sublist(t.offset, t.offset + t.length));
      final pad = (4 - (t.length % 4)) % 4;
      if (pad > 0) body.add(Uint8List(pad));
      cursor += t.length + pad;
    }
    out.add(header.buffer.asUint8List());
    out.add(body.toBytes());
    final packed = out.toBytes();
    final ok = await MediaBridge.saveBytes(
      bytes: packed,
      suggestedName: 'trimmed-${_fileName ?? "font.ttf"}',
    );
    if (mounted) {
      final saved = raw.length - packed.length;
      setState(() => _status = ok
          ? 'Saved ${formatBytes(packed.length)} (removed ${formatBytes(saved.clamp(0, raw.length))})'
          : 'Save cancelled');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final info = _info;
    final rawLen = _rawBytes?.length ?? 0;
    final dropBytes = info == null
        ? 0
        : info.tables.where((t) => _dropTags.contains(t.tag)).fold<int>(0, (s, t) => s + t.length);
    return CanonToolScroll(
      children: [
        ElevatedButton.icon(
          onPressed: _pick,
          icon: const Icon(Icons.text_format, size: 16),
          label: Text(_fileName == null ? 'Pick .TTF / .OTF Font' : 'Change Font ($_fileName)'),
        ),
        if (info != null) ...[
          const SizedBox(height: 12),
          CanonSectionHead(
            title: 'Select Tables to Strip',
            trailing: 'Save ~${formatBytes(dropBytes)} / ${formatBytes(rawLen)}',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in info.tables)
                FilterChip(
                  label: Text('${t.tag} (${formatBytes(t.length)})'),
                  selected: _dropTags.contains(t.tag),
                  onSelected: (v) {
                    setState(() {
                      if (v) {
                        _dropTags.add(t.tag);
                      } else {
                        _dropTags.remove(t.tag);
                      }
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _repackAndSave,
            icon: const Icon(Icons.download, size: 16),
            label: Text('Repack & Save (${formatBytes((rawLen - dropBytes).clamp(0, rawLen))})'),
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
