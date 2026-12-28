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
    this.upcoming = false,
  });
  final String id;
  final String name;
  final String desc;
  final String categoryId;
  final IconData icon;
  final List<String> keywords;
  final bool upcoming;
}

const kCategories = <ToolCategory>[
  ToolCategory(id: 'suites', name: 'Suites', icon: Icons.dashboard_outlined),
  ToolCategory(id: 'social', name: 'Social Media', icon: Icons.share_outlined),
  ToolCategory(id: 'colour', name: 'Colour', icon: Icons.palette_outlined),
  ToolCategory(id: 'images', name: 'Images & Assets', icon: Icons.image_outlined),
  ToolCategory(id: 'av', name: 'Audio & Video', icon: Icons.movie_outlined),
  ToolCategory(id: 'text', name: 'Typography & Text', icon: Icons.text_fields),
  ToolCategory(id: 'pdf', name: 'PDF & Print', icon: Icons.picture_as_pdf_outlined),
  ToolCategory(id: 'dev', name: 'Dev Tools', icon: Icons.code),
  ToolCategory(id: 'codes', name: 'Codes', icon: Icons.qr_code_2),
  ToolCategory(id: 'security', name: 'Security', icon: Icons.lock_outline),
  ToolCategory(id: 'calc', name: 'Calculators', icon: Icons.calculate_outlined),
  ToolCategory(id: 'nerd', name: 'Turbo-nerd Stuff', icon: Icons.auto_awesome_outlined),
];

const kGreatestHits = ['qr-generator', 'json-formatter', 'password-generator'];

const kTools = <ToolDef>[
  // Suites (3) — Full on Web, Upcoming natively on Android
  ToolDef(id: 'substrata', name: 'Substrata', desc: 'Edit, arrange and mark up images with layers & masks', categoryId: 'suites', icon: Icons.layers_outlined, upcoming: true),
  ToolDef(id: 'errata', name: 'Errata', desc: 'Edit, redact, sign & impose PDFs directly', categoryId: 'suites', icon: Icons.description_outlined, upcoming: true),
  ToolDef(id: 'schemata', name: 'Schemata', desc: 'Universal file converter, hex & checksums', categoryId: 'suites', icon: Icons.swap_horiz, upcoming: true),

  // Social Media (4)
  ToolDef(id: 'matte-genny', name: 'Matte Generator', desc: 'Put non-square images on a square matte', categoryId: 'social', icon: Icons.crop_square, upcoming: true),
  ToolDef(id: 'scroll-genny', name: 'Seamless Scroll Generator', desc: 'Split images for Instagram carousel scrolls', categoryId: 'social', icon: Icons.view_carousel_outlined, upcoming: true),
  ToolDef(id: 'social-cropper', name: 'Social Media Cropper', desc: 'Crop images for Instagram, Bluesky & Threads', categoryId: 'social', icon: Icons.crop, upcoming: true),
  ToolDef(id: 'watermarker', name: 'Watermarker', desc: 'Add watermarks to images', categoryId: 'social', icon: Icons.branding_watermark_outlined, upcoming: true),

  // Colour (11) — 4 Live + 7 Upcoming
  ToolDef(id: 'colour-converter', name: 'Colour Converter', desc: 'HEX, RGB, HSL, HSV, CMYK & OKLCH', categoryId: 'colour', icon: Icons.colorize, keywords: ['color', 'hex', 'oklch']),
  ToolDef(id: 'contrast-checker', name: 'Contrast Checker', desc: 'WCAG 2.1 AA/AAA luminance ratio', categoryId: 'colour', icon: Icons.contrast, keywords: ['a11y', 'accessibility']),
  ToolDef(id: 'palette-generator', name: 'Palette Generator', desc: 'Lockable 5-colour palettes & CSS vars', categoryId: 'colour', icon: Icons.style_outlined, keywords: ['scheme', 'random']),
  ToolDef(id: 'tailwind-shades', name: 'Tailwind Shades', desc: 'Generate 50–950 tint & shade scales', categoryId: 'colour', icon: Icons.tune, keywords: ['scale', 'tokens']),
  ToolDef(id: 'colour-atlas', name: 'Colour Atlas', desc: 'Everything about one colour, on one page', categoryId: 'colour', icon: Icons.palette_outlined, upcoming: true),
  ToolDef(id: 'colorblind-sim', name: 'Colour Blindness Simulator', desc: 'Simulate how colours appear to colour blind users', categoryId: 'colour', icon: Icons.visibility_outlined, upcoming: true),
  ToolDef(id: 'gradient-genny', name: 'Gradient Generator', desc: 'Create linear, corner & freeform gradients', categoryId: 'colour', icon: Icons.gradient, upcoming: true),
  ToolDef(id: 'harmony-genny', name: 'Harmony Generator', desc: 'Generate colour harmonies', categoryId: 'colour', icon: Icons.color_lens_outlined, upcoming: true),
  ToolDef(id: 'palette-collection', name: 'Palette Collection', desc: 'Browse curated colour palettes', categoryId: 'colour', icon: Icons.collections_outlined, upcoming: true),
  ToolDef(id: 'palette-extractor', name: 'Palette Extractor', desc: 'Extract colour palettes from images', categoryId: 'colour', icon: Icons.image_search_outlined, upcoming: true),
  ToolDef(id: 'pixel-picker', name: 'Pixel Picker', desc: 'Sample colours from any image with zoom loupe', categoryId: 'colour', icon: Icons.gps_fixed, upcoming: true),

  // Images & Assets (18)
  ToolDef(id: 'image-atlas', name: 'Image Atlas', desc: 'Everything about one image, on one page', categoryId: 'images', icon: Icons.info_outline, upcoming: true),
  ToolDef(id: 'artwork-enhancer', name: 'Artwork Enhancer', desc: 'Add colour noise overlay to artwork', categoryId: 'images', icon: Icons.auto_fix_high, upcoming: true),
  ToolDef(id: 'background-remover', name: 'Background Remover', desc: 'Remove backgrounds from images automatically', categoryId: 'images', icon: Icons.layers_clear_outlined, upcoming: true),
  ToolDef(id: 'favicon-genny', name: 'Favicon Generator', desc: 'Generate favicons from any image', categoryId: 'images', icon: Icons.star_outline, upcoming: true),
  ToolDef(id: 'image-clipper', name: 'Image Clipper', desc: 'Trim transparent edges from PNGs', categoryId: 'images', icon: Icons.content_cut, upcoming: true),
  ToolDef(id: 'image-compressor', name: 'Image Compressor', desc: 'Shrink JPEG, WebP, PNG and AVIF files', categoryId: 'images', icon: Icons.compress, upcoming: true),
  ToolDef(id: 'image-converter', name: 'Image Converter', desc: 'Convert between PNG, JPEG, WebP, JXL, GIF, BMP, TIFF, ICO', categoryId: 'images', icon: Icons.cached, upcoming: true),
  ToolDef(id: 'image-deskewer', name: 'Image De-skewer', desc: 'Straighten an image by the corners', categoryId: 'images', icon: Icons.crop_rotate, upcoming: true),
  ToolDef(id: 'image-ditherer', name: 'Image Ditherer', desc: 'Dither images to few colours to save space', categoryId: 'images', icon: Icons.grid_on, upcoming: true),
  ToolDef(id: 'image-masker', name: 'Image Masker', desc: 'Cut images into shapes', categoryId: 'images', icon: Icons.filter_b_and_w, upcoming: true),
  ToolDef(id: 'image-splitter', name: 'Image Splitter', desc: 'Split images into tiles', categoryId: 'images', icon: Icons.grid_view, upcoming: true),
  ToolDef(id: 'image-stitcher', name: 'Image Stitcher', desc: 'Combine multiple images into one', categoryId: 'images', icon: Icons.view_column_outlined, upcoming: true),
  ToolDef(id: 'image-diff', name: 'Image Diff', desc: 'Compare two images', categoryId: 'images', icon: Icons.compare, upcoming: true),
  ToolDef(id: 'image-tracer', name: 'Image Tracer', desc: 'Trace raster images to SVG vectors', categoryId: 'images', icon: Icons.polyline_outlined, upcoming: true),
  ToolDef(id: 'metadata-stripper', name: 'Metadata Stripper', desc: 'Strip EXIF and GPS metadata from images', categoryId: 'images', icon: Icons.security_outlined, upcoming: true),
  ToolDef(id: 'paste-image', name: 'Paste Image', desc: 'Paste and save an image from clipboard', categoryId: 'images', icon: Icons.content_paste, upcoming: true),
  ToolDef(id: 'placeholder-genny', name: 'Placeholder Generator', desc: 'Generate placeholder images', categoryId: 'images', icon: Icons.crop_original, upcoming: true),
  ToolDef(id: 'svg-optimiser', name: 'SVG Optimiser', desc: 'Optimise and minify SVG files', categoryId: 'images', icon: Icons.cleaning_services_outlined, upcoming: true),
  ToolDef(id: 'base64-image-encoder', name: 'Base64 Image Encoder', desc: 'Convert images to Base64 strings', categoryId: 'images', icon: Icons.data_array, upcoming: true),

  // Audio & Video (17)
  ToolDef(id: 'audio-atlas', name: 'Audio Atlas', desc: 'Everything about one audio file, on one page', categoryId: 'av', icon: Icons.audiotrack, upcoming: true),
  ToolDef(id: 'video-atlas', name: 'Video Atlas', desc: 'Everything about one video file, on one page', categoryId: 'av', icon: Icons.video_file_outlined, upcoming: true),
  ToolDef(id: 'audio-extractor', name: 'Audio Extractor', desc: 'Extract audio out of a video file', categoryId: 'av', icon: Icons.library_music_outlined, upcoming: true),
  ToolDef(id: 'audio-normaliser', name: 'Audio Normaliser', desc: 'Normalise audio loudness', categoryId: 'av', icon: Icons.equalizer, upcoming: true),
  ToolDef(id: 'audio-trimmer', name: 'Audio Trimmer', desc: 'Cut and fade audio, export as WAV', categoryId: 'av', icon: Icons.graphic_eq, upcoming: true),
  ToolDef(id: 'auto-subtitle', name: 'Auto Subtitle', desc: 'Transcribe audio and video to subtitles', categoryId: 'av', icon: Icons.subtitles_outlined, upcoming: true),
  ToolDef(id: 'frame-extractor', name: 'Frame Extractor', desc: 'Grab stills and contact sheets from video', categoryId: 'av', icon: Icons.burst_mode_outlined, upcoming: true),
  ToolDef(id: 'screen-recorder', name: 'Screen Recorder', desc: 'Record screen with optional audio', categoryId: 'av', icon: Icons.screen_share_outlined, upcoming: true),
  ToolDef(id: 'subtitle-converter', name: 'Subtitle Converter', desc: 'Convert, shift and rescale SRT and VTT', categoryId: 'av', icon: Icons.closed_caption_outlined, upcoming: true),
  ToolDef(id: 'subtitle-studio', name: 'Subtitle Studio', desc: 'Burn subtitles into video', categoryId: 'av', icon: Icons.subtitles, upcoming: true),
  ToolDef(id: 'timecode-calc', name: 'Timecode Calculator', desc: 'Add & subtract timecodes, drop-frame aware', categoryId: 'av', icon: Icons.timer_outlined, upcoming: true),
  ToolDef(id: 'video-compressor', name: 'Video Compressor', desc: 'Shrink video to fit within a size limit', categoryId: 'av', icon: Icons.video_settings_outlined, upcoming: true),
  ToolDef(id: 'video-muter', name: 'Video Muter', desc: 'Strip the audio from a video', categoryId: 'av', icon: Icons.volume_off_outlined, upcoming: true),
  ToolDef(id: 'video-to-gif', name: 'Video to GIF', desc: 'Turn video clips into looping GIFs', categoryId: 'av', icon: Icons.gif_box_outlined, upcoming: true),
  ToolDef(id: 'video-trimmer', name: 'Video Trimmer', desc: 'Cut a video in/out style', categoryId: 'av', icon: Icons.movie_edit, upcoming: true),
  ToolDef(id: 'voice-recorder', name: 'Voice Recorder', desc: 'Record voice memos locally', categoryId: 'av', icon: Icons.mic_none, upcoming: true),
  ToolDef(id: 'waveform-genny', name: 'Waveform Generator', desc: 'Render audio waveforms as PNG or SVG', categoryId: 'av', icon: Icons.waves, upcoming: true),

  // Typography & Text (13) — 4 Live + 9 Upcoming
  ToolDef(id: 'word-counter', name: 'Word Counter', desc: 'Words, chars, reading time & keywords', categoryId: 'text', icon: Icons.notes, keywords: ['essay', 'stats']),
  ToolDef(id: 'text-diff', name: 'Text Diff', desc: 'Line-by-line LCS text comparison', categoryId: 'text', icon: Icons.difference_outlined, keywords: ['compare', 'patch']),
  ToolDef(id: 'px-to-rem', name: 'PX to REM', desc: 'Pixels to rem/pt with scale table', categoryId: 'text', icon: Icons.straighten, keywords: ['css', 'units']),
  ToolDef(id: 'text-scratchpad', name: 'Text Scratchpad', desc: 'Case, sort, dedupe, trim & slugify', categoryId: 'text', icon: Icons.edit_note, keywords: ['clean', 'uppercase']),
  ToolDef(id: 'doc-converter', name: 'Document Converter', desc: 'Convert between Markdown, HTML, Word, LaTeX & EPUB', categoryId: 'text', icon: Icons.article_outlined, upcoming: true),
  ToolDef(id: 'text-editor', name: 'Text Editor', desc: 'Distraction-free Markdown writer', categoryId: 'text', icon: Icons.subject, upcoming: true),
  ToolDef(id: 'font-explorer', name: 'Font File Explorer', desc: 'Explore font file contents & tables', categoryId: 'text', icon: Icons.font_download_outlined, upcoming: true),
  ToolDef(id: 'glyph-browser', name: 'Glyph Browser', desc: 'Browse unicode glyphs', categoryId: 'text', icon: Icons.abc, upcoming: true),
  ToolDef(id: 'font-subsetter', name: 'Font Subsetter', desc: 'Subset fonts to only characters you need', categoryId: 'text', icon: Icons.text_format, upcoming: true),
  ToolDef(id: 'unicode-inspector', name: 'Unicode Inspector', desc: 'Reveal hidden and lookalike Unicode chars', categoryId: 'text', icon: Icons.spellcheck, upcoming: true),
  ToolDef(id: 'large-type', name: 'Large Type', desc: 'Text, but big', categoryId: 'text', icon: Icons.fullscreen, upcoming: true),
  ToolDef(id: 'line-height-calc', name: 'Line Height Calculator', desc: 'Calculate optimal line heights', categoryId: 'text', icon: Icons.format_line_spacing, upcoming: true),
  ToolDef(id: 'typo-calc', name: 'Typography Calculator', desc: 'Convert between typographic units', categoryId: 'text', icon: Icons.format_size, upcoming: true),

  // PDF & Print (11)
  ToolDef(id: 'pdf-preflight', name: 'PDF Preflight', desc: 'Analyse PDFs for print-readiness issues', categoryId: 'pdf', icon: Icons.fact_check_outlined, upcoming: true),
  ToolDef(id: 'pdf-organiser', name: 'PDF Organiser', desc: 'Merge, split and rearrange PDF pages', categoryId: 'pdf', icon: Icons.file_copy_outlined, upcoming: true),
  ToolDef(id: 'image-to-pdf', name: 'Images to PDF', desc: 'Turn images into a PDF', categoryId: 'pdf', icon: Icons.collections_bookmark_outlined, upcoming: true),
  ToolDef(id: 'pdf-to-images', name: 'PDF to Images', desc: 'Turn PDF pages into images', categoryId: 'pdf', icon: Icons.photo_library_outlined, upcoming: true),
  ToolDef(id: 'pdf-rotate-crop', name: 'PDF Rotate & Crop', desc: 'Rotate or crop pages or documents', categoryId: 'pdf', icon: Icons.rotate_right, upcoming: true),
  ToolDef(id: 'pdf-page-numberer', name: 'PDF Page Numbers', desc: 'Add page numbers or stamps to documents', categoryId: 'pdf', icon: Icons.format_list_numbered, upcoming: true),
  ToolDef(id: 'pdf-compressor', name: 'PDF Compressor', desc: 'Shrink PDF filesizes', categoryId: 'pdf', icon: Icons.compress, upcoming: true),
  ToolDef(id: 'imposer', name: 'Print Imposer', desc: 'Impose PDF pages for booklet & N-up print', categoryId: 'pdf', icon: Icons.menu_book_outlined, upcoming: true),
  ToolDef(id: 'zine-imposer', name: 'Zine Imposer', desc: 'Impose 8-page mini-zines and accordion folds', categoryId: 'pdf', icon: Icons.auto_stories_outlined, upcoming: true),
  ToolDef(id: 'riso-separator', name: 'Riso Separator', desc: 'Split image into spot colour layers for riso', categoryId: 'pdf', icon: Icons.layers, upcoming: true),
  ToolDef(id: 'paper-sizes', name: 'Paper Sizes', desc: 'Reference for ISO A/B/C & US paper sizes', categoryId: 'pdf', icon: Icons.aspect_ratio, upcoming: true),

  // Dev Tools (8) — 5 Live + 3 Upcoming
  ToolDef(id: 'json-formatter', name: 'JSON Formatter', desc: 'Format, minify & inspect JSON stats', categoryId: 'dev', icon: Icons.data_object, keywords: ['prettify', 'validate', 'parse']),
  ToolDef(id: 'regex-tester', name: 'Regex Tester', desc: 'Test regex patterns & replacements live', categoryId: 'dev', icon: Icons.manage_search, keywords: ['pattern', 'match']),
  ToolDef(id: 'cron-builder', name: 'Cron Builder', desc: 'Build cron expressions & preview next runs', categoryId: 'dev', icon: Icons.schedule, keywords: ['crontab', 'timer']),
  ToolDef(id: 'http-status', name: 'HTTP Status Search', desc: 'Search 1xx–5xx status codes & phrases', categoryId: 'dev', icon: Icons.public, keywords: ['404', '200', 'api']),
  ToolDef(id: 'uuid-generator', name: 'UUID Generator', desc: 'Generate bulk UUID v4, v7 & Nano IDs', categoryId: 'dev', icon: Icons.fingerprint, keywords: ['guid', 'id', 'random']),
  ToolDef(id: 'meta-tag-genny', name: 'Meta Tag Generator', desc: 'Generate HTML & Open Graph meta tags', categoryId: 'dev', icon: Icons.label_outline, upcoming: true),
  ToolDef(id: 'request-builder', name: 'Request Builder', desc: 'Compose a cURL or HTTP request', categoryId: 'dev', icon: Icons.terminal, upcoming: true),
  ToolDef(id: 'tailwind-cheatsheet', name: 'Tailwind Cheat Sheet', desc: 'Quick reference for Tailwind classes', categoryId: 'dev', icon: Icons.menu_open, upcoming: true),

  // Codes (7) — 6 Live + 1 Upcoming (Braille is live too!)
  ToolDef(id: 'qr-generator', name: 'QR Generator', desc: 'Scannable styled QR codes with colours', categoryId: 'codes', icon: Icons.qr_code_2, keywords: ['url', 'wifi', 'scan']),
  ToolDef(id: 'barcode-generator', name: 'Barcode Generator', desc: 'Code 128, Code 39, EAN-13 & UPC-A', categoryId: 'codes', icon: Icons.view_week_outlined, keywords: ['ean', 'upc', 'label']),
  ToolDef(id: 'cipher-decoder', name: 'Cipher Decoder', desc: 'Caesar brute force, ROT13 & Atbash', categoryId: 'codes', icon: Icons.enhanced_encryption_outlined, keywords: ['rot13', 'crypto']),
  ToolDef(id: 'encoding-tools', name: 'Encoding Tools', desc: 'Base64, URL, Hex, Binary & SHA hashes', categoryId: 'codes', icon: Icons.transform, keywords: ['sha256', 'md5', 'hash']),
  ToolDef(id: 'morse-code', name: 'Morse Code', desc: 'Bidirectional text ↔ Morse translator', categoryId: 'codes', icon: Icons.radio, keywords: ['dots', 'dashes', 'sos']),
  ToolDef(id: 'nato-phonetic', name: 'NATO Phonetic', desc: 'Spell text in NATO call signs', categoryId: 'codes', icon: Icons.record_voice_over_outlined, keywords: ['alfa', 'bravo', 'spelling']),
  ToolDef(id: 'braille-converter', name: 'Braille Converter', desc: 'Turn English text into Unicode Braille', categoryId: 'codes', icon: Icons.grain, keywords: ['dots', 'unicode']),

  // Security (4) — 2 Live + 2 Upcoming
  ToolDef(id: 'password-generator', name: 'Password Generator', desc: 'Strong passwords & passphrases offline', categoryId: 'security', icon: Icons.key_outlined, keywords: ['entropy', 'random']),
  ToolDef(id: 'jwt-decoder', name: 'JWT Decoder', desc: 'Decode header, payload & expiry locally', categoryId: 'security', icon: Icons.verified_user_outlined, keywords: ['token', 'auth']),
  ToolDef(id: 'file-encrypter', name: 'File Encrypter', desc: 'Encrypt or decrypt files locally', categoryId: 'security', icon: Icons.shield_outlined, upcoming: true),
  ToolDef(id: 'cert-decoder', name: 'Certificate Decoder', desc: 'Decode X509 certs, chains & CSRs', categoryId: 'security', icon: Icons.workspace_premium_outlined, upcoming: true),

  // Calculators (8) — 4 Live + 4 Upcoming
  ToolDef(id: 'base-converter', name: 'Base Converter', desc: 'BigInt DEC, HEX, BIN, OCT & Base-36', categoryId: 'calc', icon: Icons.swap_vert, keywords: ['radix', 'binary']),
  ToolDef(id: 'scientific-calculator', name: 'Scientific Calculator', desc: 'Expressions, trig, log & history tape', categoryId: 'calc', icon: Icons.calculate_outlined, keywords: ['math', 'sin']),
  ToolDef(id: 'time-calculator', name: 'Time Calculator', desc: 'Live Unix epoch, ISO & date diff', categoryId: 'calc', icon: Icons.access_time, keywords: ['utc', 'timestamp']),
  ToolDef(id: 'unit-converter', name: 'Unit Converter', desc: 'Length, weight, data, speed & temp', categoryId: 'calc', icon: Icons.scale_outlined, keywords: ['metric', 'imperial']),
  ToolDef(id: 'algebra-calc', name: 'Algebra Calculator', desc: 'Symbolic algebra: simplify, factor, solve', categoryId: 'calc', icon: Icons.functions, upcoming: true),
  ToolDef(id: 'expression-builder', name: 'Expression Builder', desc: 'Build expressions & copy as LaTeX', categoryId: 'calc', icon: Icons.calculate, upcoming: true),
  ToolDef(id: 'crop-factor', name: 'Crop Factor Calculator', desc: 'Convert focal length & aperture by sensor', categoryId: 'calc', icon: Icons.camera_alt_outlined, upcoming: true),
  ToolDef(id: 'graph-calc', name: 'Graph Calculator', desc: 'Plot and visualise math functions', categoryId: 'calc', icon: Icons.show_chart, upcoming: true),

  // Turbo-nerd Stuff (3) — All Upcoming
  ToolDef(id: 'shavian-transliterator', name: 'Shavian Transliterator', desc: 'Transliterate English to Shavian alphabet', categoryId: 'nerd', icon: Icons.translate, upcoming: true),
  ToolDef(id: 'ipa-transcriber', name: 'IPA Transcription', desc: 'Transcribe English text into IPA', categoryId: 'nerd', icon: Icons.record_voice_over, upcoming: true),
  ToolDef(id: 'recipe-table', name: 'Recipe Table', desc: 'Write recipes as a Cooking for Engineers table', categoryId: 'nerd', icon: Icons.table_chart_outlined, upcoming: true),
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
