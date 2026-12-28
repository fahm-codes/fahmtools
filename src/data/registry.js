import { HERO_ONE_IMG, HERO_TWO_IMG } from '../assets/images';

// Complete fahmtools registry: 3 Suites + 52 Local-Only Tools across 10 Categories

export const HERO_ARTS = [
  { id: 'cat', src: HERO_ONE_IMG, credit: 'fahmtools printshop · edition 01', badge: 'fahmtools' },
  { id: 'desk', src: HERO_TWO_IMG, credit: 'fahmtools studio · flat lay 02', badge: 'fahmtools' },
];

export const THEMES = [
  { id: 'forest', name: 'Forest Paper', light: ['#faf5e6', '#ede8d9', '#1e6626'], dark: ['#091509', '#182619', '#c2ad61'] },
  { id: 'ochre', name: 'Warm Ochre', light: ['#fbf4e4', '#efe4cc', '#a6570c'], dark: ['#161009', '#291e11', '#e09e48'] },
  { id: 'blueprint', name: 'Blueprint', light: ['#f1f5f9', '#e2e9f1', '#1e578a'], dark: ['#08131f', '#14263b', '#71b5ec'] },
  { id: 'risograph', name: 'Risograph', light: ['#faf2ee', '#f0e1da', '#b02a46'], dark: ['#190d10', '#2e191e', '#eb768c'] },
  { id: 'slate', name: 'Slate Mono', light: ['#f4f4f1', '#e7e7e2', '#272722'], dark: ['#121210', '#22221f', '#e0dfcf'] },
];

export const TAPES = [
  { id: 'stripes', name: 'Rainbow Bias Tape' },
  { id: 'forest', name: 'Archival Green' },
  { id: 'checks', name: 'Checkered Paper' },
  { id: 'dots', name: 'Polka Stamp' },
];

export const SUITES = [
  {
    id: 'strata',
    name: 'Strata',
    tag: 'IMAGE EDITOR',
    watermark: 'EDIT\nIMAGES',
    desc: 'Edit, layer, filter, annotate and export images right in your browser.',
    tags: ['LAYERS', 'FILTERS', 'DRAW', 'EXPORT'],
    marquee: 'THE FAHMTOOLS IMAGE EDITOR',
    color: 'var(--suite-strata)',
    tint: 'var(--suite-strata-bg)',
    icon: 'Layers',
  },
  {
    id: 'folio',
    name: 'Folio',
    tag: 'PDF STUDIO',
    watermark: 'EDIT\nPDFS',
    desc: 'Merge, reorder, rotate, number and inspect PDF documents locally.',
    tags: ['MERGE', 'ROTATE', 'NUMBER', 'INSPECT'],
    marquee: 'THE FAHMTOOLS PDF STUDIO',
    color: 'var(--suite-folio)',
    tint: 'var(--suite-folio-bg)',
    icon: 'FileText',
  },
  {
    id: 'forma',
    name: 'Forma',
    tag: 'FILE CONVERTER',
    watermark: 'CONVERT\nFILES',
    desc: 'Inspect any file, view hex dumps & checksums, and convert formats offline.',
    tags: ['IMAGES', 'DATA', 'HEX', 'CHECKSUMS'],
    marquee: 'THE FAHMTOOLS FILE CONVERTER',
    color: 'var(--suite-forma)',
    tint: 'var(--suite-forma-bg)',
    icon: 'ArrowLeftRight',
  },
];

export const CATEGORIES = [
  { id: 'social', name: 'Social Media', icon: 'Share2' },
  { id: 'colour', name: 'Colour', icon: 'Palette' },
  { id: 'images', name: 'Images & Assets', icon: 'Image' },
  { id: 'typography', name: 'Typography & Text', icon: 'Type' },
  { id: 'pdf', name: 'PDF & Print', icon: 'Printer' },
  { id: 'dev', name: 'Dev Tools', icon: 'Code2' },
  { id: 'codes', name: 'Codes', icon: 'QrCode' },
  { id: 'security', name: 'Security', icon: 'Lock' },
  { id: 'calculators', name: 'Calculators', icon: 'Calculator' },
  { id: 'nerd', name: 'Turbo-nerd Stuff', icon: 'Sparkles' },
];

export const GREATEST_HITS = ['qr-generator', 'json-formatter', 'palette-generator'];

export const TOOLS = [
  // Suites (also accessible via /tools/<id>)
  { id: 'strata', name: 'Strata', desc: 'Edit, layer, filter and mark up images in the browser', category: 'images', icon: 'Layers', suite: true, keywords: ['photo', 'editor', 'paint', 'draw', 'crop', 'filter'] },
  { id: 'folio', name: 'Folio', desc: 'Merge, split, rotate and number PDFs in your browser', category: 'pdf', icon: 'FileText', suite: true, keywords: ['pdf', 'editor', 'document', 'merge', 'pages'] },
  { id: 'forma', name: 'Forma', desc: 'Universal file converter, hex viewer & checksum tool', category: 'images', icon: 'ArrowLeftRight', suite: true, keywords: ['convert', 'hash', 'sha256', 'hex', 'csv', 'yaml', 'json', 'markdown'] },

  // Social Media (3)
  { id: 'matte-generator', name: 'Matte Generator', desc: 'Put non-square images on a square or portrait matte', category: 'social', icon: 'Frame', keywords: ['instagram', 'border', 'padding', 'square', 'blur'] },
  { id: 'social-cropper', name: 'Social Media Cropper', desc: 'Crop images for Instagram, Bluesky, X & Threads', category: 'social', icon: 'Crop', keywords: ['aspect', 'ratio', 'resize', 'youtube', 'linkedin'] },
  { id: 'watermarker', name: 'Watermarker', desc: 'Add single or tiled text watermarks to images', category: 'social', icon: 'Stamp', keywords: ['copyright', 'logo', 'overlay', 'protect'] },

  // Colour (9)
  { id: 'colour-converter', name: 'Colour Converter', desc: 'Convert between HEX, RGB, HSL, HSV, CMYK & OKLCH', category: 'colour', icon: 'Pipette', keywords: ['color', 'hex', 'rgb', 'oklch', 'cmyk'] },
  { id: 'contrast-checker', name: 'Contrast Checker', desc: 'Check WCAG 2.1 AA/AAA colour contrast compliance', category: 'colour', icon: 'Contrast', keywords: ['accessibility', 'a11y', 'ratio', 'wcag'] },
  { id: 'gradient-generator', name: 'Gradient Generator', desc: 'Create linear, radial & conic CSS gradients', category: 'colour', icon: 'Blend', keywords: ['css', 'linear', 'radial', 'stops'] },
  { id: 'harmony-generator', name: 'Harmony Generator', desc: 'Generate complementary, triadic & analogous harmonies', category: 'colour', icon: 'Aperture', keywords: ['wheel', 'color theory', 'scheme'] },
  { id: 'palette-generator', name: 'Palette Generator', desc: 'Generate balanced palettes with lockable swatches', category: 'colour', icon: 'SwatchBook', keywords: ['scheme', 'random', 'export', 'css'] },
  { id: 'tailwind-shades', name: 'Tailwind Shade Generator', desc: 'Generate 50–950 colour scales for CSS & Tailwind', category: 'colour', icon: 'SlidersHorizontal', keywords: ['scale', 'tints', 'shades', 'tokens'] },
  { id: 'colour-blindness', name: 'Colour Blindness Simulator', desc: 'Simulate how colours and images look to colour-blind users', category: 'colour', icon: 'Eye', keywords: ['deuteranopia', 'protanopia', 'tritanopia', 'a11y'] },
  { id: 'palette-extractor', name: 'Palette Extractor', desc: 'Extract dominant colour palettes from any image', category: 'colour', icon: 'ScanSearch', keywords: ['image', 'colors', 'quantize', 'dominant'] },
  { id: 'pixel-picker', name: 'Pixel Picker', desc: 'Sample exact colours from any image with a zoom loupe', category: 'colour', icon: 'Crosshair', keywords: ['eyedropper', 'loupe', 'magnify', 'sample'] },

  // Images & Assets (8)
  { id: 'image-compressor', name: 'Image Compressor', desc: 'Shrink JPEG, WebP and PNG files with live preview', category: 'images', icon: 'Minimize2', keywords: ['optimize', 'size', 'quality', 'shrink'] },
  { id: 'image-converter', name: 'Image Converter', desc: 'Convert between PNG, JPEG, WebP & BMP with resize', category: 'images', icon: 'RefreshCw', keywords: ['format', 'export', 'jpg', 'webp'] },
  { id: 'favicon-generator', name: 'Favicon Generator', desc: 'Generate multi-size PNG favicons & HTML snippet', category: 'images', icon: 'Star', keywords: ['icon', 'apple-touch-icon', 'manifest', '16', '32'] },
  { id: 'base64-image', name: 'Base64 Image Encoder', desc: 'Convert images to Base64 strings for CSS & HTML', category: 'images', icon: 'FileCode2', keywords: ['data uri', 'embed', 'inline'] },
  { id: 'metadata-stripper', name: 'Metadata Stripper', desc: 'Strip EXIF, camera & GPS metadata from images', category: 'images', icon: 'ShieldOff', keywords: ['privacy', 'exif', 'clean', 'gps'] },
  { id: 'placeholder-generator', name: 'Placeholder Generator', desc: 'Generate custom SVG or PNG placeholder images', category: 'images', icon: 'SquareDashed', keywords: ['wireframe', 'mockup', 'dummy', 'box'] },
  { id: 'svg-optimiser', name: 'SVG Optimiser', desc: 'Optimise and minify SVG markup with byte savings', category: 'images', icon: 'Sparkle', keywords: ['minify', 'clean', 'vector', 'xml'] },
  { id: 'artwork-enhancer', name: 'Artwork Enhancer', desc: 'Add subtle colour noise & film grain overlay', category: 'images', icon: 'Wand2', keywords: ['grain', 'texture', 'noise', 'filter'] },

  // Typography & Text (7)
  { id: 'word-counter', name: 'Word Counter', desc: 'Count words, chars, reading time & keyword density', category: 'typography', icon: 'AlignLeft', keywords: ['characters', 'reading', 'stats', 'essay'] },
  { id: 'text-diff', name: 'Text Diff', desc: 'Compare two texts and highlight exact differences', category: 'typography', icon: 'GitCompare', keywords: ['compare', 'merge', 'patch', 'changes'] },
  { id: 'markdown-editor', name: 'Markdown Editor', desc: 'Distraction-free Markdown writer with live preview', category: 'typography', icon: 'FileEdit', keywords: ['md', 'html', 'notes', 'write'] },
  { id: 'px-to-rem', name: 'PX to REM', desc: 'Convert pixels to rem, em & pt with a scale table', category: 'typography', icon: 'Ruler', keywords: ['css', 'units', 'font-size', 'em'] },
  { id: 'line-height', name: 'Line Height Calculator', desc: 'Calculate readable line heights & text measure', category: 'typography', icon: 'MoveVertical', keywords: ['leading', 'typography', 'ratio'] },
  { id: 'text-scratchpad', name: 'Text Scratchpad', desc: 'Text editor with case, sort, dedupe & transform tools', category: 'typography', icon: 'ClipboardType', keywords: ['slug', 'uppercase', 'trim', 'sort', 'clean'] },
  { id: 'large-type', name: 'Large Type', desc: 'Text, but big — fill your screen cleanly', category: 'typography', icon: 'Maximize2', keywords: ['display', 'sign', 'banner', 'present'] },

  // PDF & Print (4)
  { id: 'images-to-pdf', name: 'Images to PDF', desc: 'Turn multiple images into a single clean PDF', category: 'pdf', icon: 'Images', keywords: ['combine', 'scan', 'a4', 'letter'] },
  { id: 'pdf-organiser', name: 'PDF Organiser', desc: 'Merge, reorder, rotate and delete PDF pages', category: 'pdf', icon: 'Layers3', keywords: ['split', 'rearrange', 'combine', 'pages'] },
  { id: 'pdf-page-numbers', name: 'PDF Page Numbers', desc: 'Add page numbers or custom stamps to documents', category: 'pdf', icon: 'Hash', keywords: ['paginate', 'footer', 'header', 'stamp'] },
  { id: 'paper-sizes', name: 'Paper Sizes', desc: 'Visual reference for ISO A/B/C & US paper dimensions', category: 'pdf', icon: 'BookOpen', keywords: ['a4', 'letter', 'tabloid', 'mm', 'dpi'] },

  // Dev Tools (7)
  { id: 'json-formatter', name: 'JSON Formatter', desc: 'Format or minify JSON or inspect it as a tree', category: 'dev', icon: 'Braces', keywords: ['prettify', 'validate', 'parse', 'tree', 'minify'] },
  { id: 'regex-tester', name: 'Regex Tester', desc: 'Test regular expressions with live match highlights', category: 'dev', icon: 'Regex', keywords: ['pattern', 'groups', 'replace', 'match'] },
  { id: 'cron-builder', name: 'Cron Builder', desc: 'Build a cron expression visually & preview next runs', category: 'dev', icon: 'Clock', keywords: ['schedule', 'crontab', 'timer', 'interval'] },
  { id: 'http-status', name: 'HTTP Status Search', desc: 'Search HTTP status codes with phrases & references', category: 'dev', icon: 'Globe', keywords: ['404', '200', '500', 'rest', 'api'] },
  { id: 'uuid-generator', name: 'UUID Generator', desc: 'Generate bulk UUID v4, v7 and Nano IDs locally', category: 'dev', icon: 'Fingerprint', keywords: ['guid', 'id', 'nanoid', 'random'] },
  { id: 'meta-tag-generator', name: 'Meta Tag Generator', desc: 'Generate SEO, Open Graph & Twitter meta tags', category: 'dev', icon: 'Tag', keywords: ['html', 'og', 'seo', 'preview'] },
  { id: 'request-builder', name: 'Request Builder', desc: 'Compose HTTP requests & export cURL, fetch & Python', category: 'dev', icon: 'Terminal', keywords: ['curl', 'api', 'http', 'fetch', 'headers'] },

  // Codes (5)
  { id: 'qr-generator', name: 'QR Generator', desc: 'Generate styled QR codes with colours, labels & export', category: 'codes', icon: 'QrCode', keywords: ['qrcode', 'wifi', 'url', 'png', 'svg'] },
  { id: 'barcode-generator', name: 'Barcode Generator', desc: 'Generate Code 128, EAN-13, UPC, Code 39 & more', category: 'codes', icon: 'Barcode', keywords: ['ean', 'upc', 'isbn', 'label', 'svg'] },
  { id: 'encoding-tools', name: 'Encoding Tools', desc: 'Base64, URL encoding, HTML entities & SHA hashes', category: 'codes', icon: 'Binary', keywords: ['hash', 'sha256', 'base64', 'uri', 'hex'] },
  { id: 'morse-code', name: 'Morse Code', desc: 'Encode, decode and play Morse code with audio', category: 'codes', icon: 'Radio', keywords: ['sos', 'audio', 'beep', 'dots', 'dashes'] },
  { id: 'nato-phonetic', name: 'NATO Phonetic', desc: 'Translate text to NATO phonetic call signs', category: 'codes', icon: 'MessageSquareQuote', keywords: ['alpha', 'bravo', 'spelling', 'radio'] },

  // Security (2)
  { id: 'password-generator', name: 'Password Generator', desc: 'Generate strong passwords & passphrases offline', category: 'security', icon: 'KeyRound', keywords: ['diceware', 'entropy', 'random', 'crypto'] },
  { id: 'jwt-decoder', name: 'JWT Decoder', desc: 'Decode a JWT header, payload, claims & expiry locally', category: 'security', icon: 'ShieldCheck', keywords: ['token', 'auth', 'bearer', 'base64'] },

  // Calculators (5)
  { id: 'base-converter', name: 'Base Converter', desc: 'Convert between decimal, hex, binary, octal & base-36', category: 'calculators', icon: 'ArrowUpDown', keywords: ['radix', 'bigint', 'bin', 'hex', 'dec'] },
  { id: 'scientific-calculator', name: 'Scientific Calculator', desc: 'Full expression calculator with trig, log & history', category: 'calculators', icon: 'Calculator', keywords: ['math', 'sin', 'cos', 'log', 'sqrt'] },
  { id: 'time-calculator', name: 'Time Calculator', desc: 'Unix timestamps, timezone conversion & date math', category: 'calculators', icon: 'CalendarClock', keywords: ['epoch', 'utc', 'diff', 'date', 'duration'] },
  { id: 'unit-converter', name: 'Unit Converter', desc: 'Convert length, weight, data, temp, volume & speed', category: 'calculators', icon: 'Scale', keywords: ['metric', 'imperial', 'bytes', 'celsius'] },
  { id: 'graph-calculator', name: 'Graph Calculator', desc: 'Plot and explore math functions interactively', category: 'calculators', icon: 'TrendingUp', keywords: ['plot', 'curve', 'sin', 'parabola', 'canvas'] },

  // Turbo-nerd Stuff (2)
  { id: 'braille-converter', name: 'Braille Converter', desc: 'Turn English text into Unicode Braille cells', category: 'nerd', icon: 'Grip', keywords: ['dots', 'tactile', 'unicode', 'encode'] },
  { id: 'cipher-decoder', name: 'Cipher Decoder', desc: 'Caesar, ROT13, Atbash & Vigenère with frequency chart', category: 'nerd', icon: 'KeySquare', keywords: ['brute force', 'rot13', 'crypto', 'classic'] },
];

export const TOOL_MAP = Object.fromEntries(TOOLS.map((t) => [t.id, t]));
export const SUITE_MAP = Object.fromEntries(SUITES.map((s) => [s.id, s]));

export const STICKERS = [
  {
    id: 'no-login',
    title: 'no login, no fee, fahmtools stays free',
    subtitle: 'forever local',
    bg: '#1e6626',
    fg: '#faf5e6',
    accent: '#c2ad61',
    rotate: '-3deg',
    shape: 'rect',
    filename: 'fahmtools-no-login.png',
  },
  {
    id: 'privacy',
    title: 'privacy policy: no data collected',
    subtitle: 'zero tracking',
    bg: '#faf5e6',
    fg: '#14270f',
    accent: '#1e6626',
    rotate: '2.5deg',
    shape: 'rect',
    filename: 'fahmtools-privacy.png',
  },
  {
    id: 'saas-h8r',
    title: 'certified SaaS h8r',
    subtitle: 'handmade web',
    bg: '#b02a46',
    fg: '#fef8f5',
    accent: '#f4c977',
    rotate: '-2deg',
    shape: 'badge',
    filename: 'fahmtools-saas-h8r.png',
  },
  {
    id: 'local-first',
    title: '100% browser processed',
    subtitle: 'fahmtools.local',
    bg: '#2b6a99',
    fg: '#f8fafc',
    accent: '#f4c977',
    rotate: '3.5deg',
    shape: 'rect',
    filename: 'fahmtools-local.png',
  },
  {
    id: 'open-craft',
    title: 'small tools for curious hands',
    subtitle: 'est. 2026',
    bg: '#b96f08',
    fg: '#fef9ee',
    accent: '#14270f',
    rotate: '-4deg',
    shape: 'rect',
    filename: 'fahmtools-craft.png',
  },
];

export const WORKFLOW_PRESETS = [
  { id: 'w1', title: 'Prep photo for Instagram', group: 'Social Media', steps: ['strata', 'matte-generator', 'image-compressor'] },
  { id: 'w2', title: 'Clean & compress screenshot', group: 'Images & Assets', steps: ['metadata-stripper', 'social-cropper', 'image-compressor'] },
  { id: 'w3', title: 'Image to colour gradient', group: 'Colour', steps: ['palette-extractor', 'contrast-checker', 'gradient-generator'] },
  { id: 'w4', title: 'Sample, scale & export palette', group: 'Colour', steps: ['pixel-picker', 'tailwind-shades', 'harmony-generator'] },
  { id: 'w5', title: 'Images into numbered PDF', group: 'PDF & Print', steps: ['images-to-pdf', 'pdf-organiser', 'pdf-page-numbers'] },
  { id: 'w6', title: 'Clean SVG & embed it', group: 'Images & Assets', steps: ['svg-optimiser', 'base64-image'] },
  { id: 'w7', title: 'Format, inspect & encode JSON', group: 'Dev Tools', steps: ['json-formatter', 'encoding-tools'] },
  { id: 'w8', title: 'Draft, count & compare copy', group: 'Typography & Text', steps: ['markdown-editor', 'word-counter', 'text-diff'] },
];
