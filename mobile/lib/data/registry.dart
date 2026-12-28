import 'package:material_ui/material_ui.dart';

class ToolCategory {
  const ToolCategory({required this.id, required this.name, required this.icon});
  final String id;
  final String name;
  final IconData icon;
}

class ToolDef {
  const ToolDef({
    required this.id,
    required this.name,
    required this.desc,
    required this.categoryId,
    required this.icon,
    this.keywords = const [],
  });
  final String id;
  final String name;
  final String desc;
  final String categoryId;
  final IconData icon;
  final List<String> keywords;
}

const kCategories = <ToolCategory>[
  ToolCategory(id: 'dev', name: 'Dev Tools', icon: Icons.code),
  ToolCategory(id: 'codes', name: 'Codes', icon: Icons.qr_code_2),
  ToolCategory(id: 'colour', name: 'Colour', icon: Icons.palette_outlined),
  ToolCategory(id: 'text', name: 'Typography & Text', icon: Icons.text_fields),
  ToolCategory(id: 'security', name: 'Security', icon: Icons.lock_outline),
  ToolCategory(id: 'calc', name: 'Calculators', icon: Icons.calculate_outlined),
  ToolCategory(id: 'nerd', name: 'Turbo-nerd Stuff', icon: Icons.auto_awesome_outlined),
];

const kGreatestHits = ['qr-generator', 'json-formatter', 'password-generator'];

const kTools = <ToolDef>[
  // Dev Tools
  ToolDef(id: 'json-formatter', name: 'JSON Formatter', desc: 'Format, minify & inspect JSON stats', categoryId: 'dev', icon: Icons.data_object, keywords: ['prettify', 'validate', 'parse']),
  ToolDef(id: 'regex-tester', name: 'Regex Tester', desc: 'Test regex patterns & replacements live', categoryId: 'dev', icon: Icons.manage_search, keywords: ['pattern', 'match']),
  ToolDef(id: 'cron-builder', name: 'Cron Builder', desc: 'Build cron expressions & preview next runs', categoryId: 'dev', icon: Icons.schedule, keywords: ['crontab', 'timer']),
  ToolDef(id: 'http-status', name: 'HTTP Status Search', desc: 'Search 1xx–5xx status codes & phrases', categoryId: 'dev', icon: Icons.public, keywords: ['404', '200', 'api']),
  ToolDef(id: 'uuid-generator', name: 'UUID Generator', desc: 'Generate bulk UUID v4, v7 & Nano IDs', categoryId: 'dev', icon: Icons.fingerprint, keywords: ['guid', 'id', 'random']),

  // Codes
  ToolDef(id: 'qr-generator', name: 'QR Generator', desc: 'Scannable styled QR codes with colours', categoryId: 'codes', icon: Icons.qr_code_2, keywords: ['url', 'wifi', 'scan']),
  ToolDef(id: 'barcode-generator', name: 'Barcode Generator', desc: 'Code 128, Code 39, EAN-13 & UPC-A', categoryId: 'codes', icon: Icons.view_week_outlined, keywords: ['ean', 'upc', 'label']),
  ToolDef(id: 'encoding-tools', name: 'Encoding Tools', desc: 'Base64, URL, Hex, Binary & SHA hashes', categoryId: 'codes', icon: Icons.transform, keywords: ['sha256', 'md5', 'hash']),
  ToolDef(id: 'morse-code', name: 'Morse Code', desc: 'Bidirectional text ↔ Morse translator', categoryId: 'codes', icon: Icons.radio, keywords: ['dots', 'dashes', 'sos']),
  ToolDef(id: 'nato-phonetic', name: 'NATO Phonetic', desc: 'Spell text in NATO call signs', categoryId: 'codes', icon: Icons.record_voice_over_outlined, keywords: ['alfa', 'bravo', 'spelling']),

  // Colour
  ToolDef(id: 'colour-converter', name: 'Colour Converter', desc: 'HEX, RGB, HSL, HSV, CMYK & OKLCH', categoryId: 'colour', icon: Icons.colorize, keywords: ['color', 'hex', 'oklch']),
  ToolDef(id: 'contrast-checker', name: 'Contrast Checker', desc: 'WCAG 2.1 AA/AAA luminance ratio', categoryId: 'colour', icon: Icons.contrast, keywords: ['a11y', 'accessibility']),
  ToolDef(id: 'palette-generator', name: 'Palette Generator', desc: 'Lockable 5-colour palettes & CSS vars', categoryId: 'colour', icon: Icons.style_outlined, keywords: ['scheme', 'random']),
  ToolDef(id: 'tailwind-shades', name: 'Tailwind Shades', desc: 'Generate 50–950 tint & shade scales', categoryId: 'colour', icon: Icons.tune, keywords: ['scale', 'tokens']),

  // Typography & Text
  ToolDef(id: 'word-counter', name: 'Word Counter', desc: 'Words, chars, reading time & keywords', categoryId: 'text', icon: Icons.notes, keywords: ['essay', 'stats']),
  ToolDef(id: 'text-diff', name: 'Text Diff', desc: 'Line-by-line LCS text comparison', categoryId: 'text', icon: Icons.difference_outlined, keywords: ['compare', 'patch']),
  ToolDef(id: 'px-to-rem', name: 'PX to REM', desc: 'Pixels to rem/pt with scale table', categoryId: 'text', icon: Icons.straighten, keywords: ['css', 'units']),
  ToolDef(id: 'text-scratchpad', name: 'Text Scratchpad', desc: 'Case, sort, dedupe, trim & slugify', categoryId: 'text', icon: Icons.edit_note, keywords: ['clean', 'uppercase']),

  // Security
  ToolDef(id: 'password-generator', name: 'Password Generator', desc: 'Strong passwords & passphrases offline', categoryId: 'security', icon: Icons.key_outlined, keywords: ['entropy', 'random']),
  ToolDef(id: 'jwt-decoder', name: 'JWT Decoder', desc: 'Decode header, payload & expiry locally', categoryId: 'security', icon: Icons.verified_user_outlined, keywords: ['token', 'auth']),

  // Calculators
  ToolDef(id: 'base-converter', name: 'Base Converter', desc: 'BigInt DEC, HEX, BIN, OCT & Base-36', categoryId: 'calc', icon: Icons.swap_vert, keywords: ['radix', 'binary']),
  ToolDef(id: 'scientific-calculator', name: 'Scientific Calculator', desc: 'Expressions, trig, log & history tape', categoryId: 'calc', icon: Icons.calculate_outlined, keywords: ['math', 'sin']),
  ToolDef(id: 'time-calculator', name: 'Time Calculator', desc: 'Live Unix epoch, ISO & date diff', categoryId: 'calc', icon: Icons.access_time, keywords: ['utc', 'timestamp']),
  ToolDef(id: 'unit-converter', name: 'Unit Converter', desc: 'Length, weight, data, speed & temp', categoryId: 'calc', icon: Icons.scale_outlined, keywords: ['metric', 'imperial']),

  // Turbo-nerd
  ToolDef(id: 'braille-converter', name: 'Braille Converter', desc: 'Turn English text into Unicode Braille', categoryId: 'nerd', icon: Icons.grain, keywords: ['dots', 'unicode']),
  ToolDef(id: 'cipher-decoder', name: 'Cipher Decoder', desc: 'Caesar brute force, ROT13 & Atbash', categoryId: 'nerd', icon: Icons.enhanced_encryption_outlined, keywords: ['rot13', 'crypto']),
];

ToolDef? findTool(String id) {
  for (final t in kTools) {
    if (t.id == id) return t;
  }
  return null;
}

const kWorkflowPresets = <(String, String, List<String>)>[
  ('JSON to Hash', 'Dev Tools', ['json-formatter', 'encoding-tools']),
  ('Draft & Check Copy', 'Typography & Text', ['text-scratchpad', 'word-counter', 'text-diff']),
  ('Brand Colour Check', 'Colour', ['palette-generator', 'contrast-checker', 'tailwind-shades']),
  ('Codes & Labels', 'Codes', ['qr-generator', 'barcode-generator']),
  ('Security Audit', 'Security', ['password-generator', 'jwt-decoder']),
];
