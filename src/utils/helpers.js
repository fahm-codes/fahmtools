// Shared browser-only utilities for fahmtools

export function formatBytes(bytes) {
  if (!Number.isFinite(bytes) || bytes < 0) return '—';
  if (bytes === 0) return '0 B';
  const k = 1024;
  const units = ['B', 'KB', 'MB', 'GB'];
  const i = Math.min(units.length - 1, Math.floor(Math.log(bytes) / Math.log(k)));
  const val = bytes / Math.pow(k, i);
  return `${val >= 100 || i === 0 ? Math.round(val) : val.toFixed(val < 10 ? 2 : 1)} ${units[i]}`;
}

export function downloadBlob(blob, filename) {
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}

export function downloadText(text, filename, mime = 'text/plain;charset=utf-8') {
  downloadBlob(new Blob([text], { type: mime }), filename);
}

export function downloadDataUrl(dataUrl, filename) {
  const a = document.createElement('a');
  a.href = dataUrl;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  a.remove();
}

export async function copyText(text) {
  try {
    await navigator.clipboard.writeText(text);
    return true;
  } catch {
    const ta = document.createElement('textarea');
    ta.value = text;
    ta.style.position = 'fixed';
    ta.style.opacity = '0';
    document.body.appendChild(ta);
    ta.select();
    try {
      document.execCommand('copy');
      ta.remove();
      return true;
    } catch {
      ta.remove();
      return false;
    }
  }
}

export function readFileAsDataURL(file) {
  return new Promise((resolve, reject) => {
    const r = new FileReader();
    r.onload = () => resolve(r.result);
    r.onerror = reject;
    r.readAsDataURL(file);
  });
}

export function loadImage(src) {
  return new Promise((resolve, reject) => {
    const img = new Image();
    img.crossOrigin = 'anonymous';
    img.onload = () => resolve(img);
    img.onerror = reject;
    img.src = src;
  });
}

// ---------- Color Conversions & WCAG ----------
export function clamp(n, min, max) {
  return Math.min(max, Math.max(min, n));
}

export function normalizeHex(hex) {
  if (!hex) return null;
  let s = hex.trim().replace(/^#/, '');
  if (/^[0-9a-fA-F]{3}$/.test(s)) {
    s = s.split('').map((c) => c + c).join('');
  }
  if (/^[0-9a-fA-F]{6}$/.test(s)) return `#${s.toLowerCase()}`;
  return null;
}

export function hexToRgb(hex) {
  const norm = normalizeHex(hex) || '#1e6626';
  const n = parseInt(norm.slice(1), 16);
  return { r: (n >> 16) & 255, g: (n >> 8) & 255, b: n & 255 };
}

export function rgbToHex(r, g, b) {
  const to = (v) => clamp(Math.round(v), 0, 255).toString(16).padStart(2, '0');
  return `#${to(r)}${to(g)}${to(b)}`;
}

export function rgbToHsl(r, g, b) {
  r /= 255; g /= 255; b /= 255;
  const max = Math.max(r, g, b), min = Math.min(r, g, b);
  let h = 0, s = 0;
  const l = (max + min) / 2;
  if (max !== min) {
    const d = max - min;
    s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
    switch (max) {
      case r: h = ((g - b) / d + (g < b ? 6 : 0)) / 6; break;
      case g: h = ((b - r) / d + 2) / 6; break;
      case b: h = ((r - g) / d + 4) / 6; break;
    }
  }
  return { h: Math.round(h * 360), s: Math.round(s * 100), l: Math.round(l * 100) };
}

export function hslToRgb(h, s, l) {
  h = ((h % 360) + 360) % 360;
  s = clamp(s, 0, 100) / 100;
  l = clamp(l, 0, 100) / 100;
  const c = (1 - Math.abs(2 * l - 1)) * s;
  const x = c * (1 - Math.abs(((h / 60) % 2) - 1));
  const m = l - c / 2;
  let r = 0, g = 0, b = 0;
  if (h < 60) { r = c; g = x; }
  else if (h < 120) { r = x; g = c; }
  else if (h < 180) { g = c; b = x; }
  else if (h < 240) { g = x; b = c; }
  else if (h < 300) { r = x; b = c; }
  else { r = c; b = x; }
  return {
    r: Math.round((r + m) * 255),
    g: Math.round((g + m) * 255),
    b: Math.round((b + m) * 255),
  };
}

export function hslToHex(h, s, l) {
  const { r, g, b } = hslToRgb(h, s, l);
  return rgbToHex(r, g, b);
}

export function rgbToHsv(r, g, b) {
  r /= 255; g /= 255; b /= 255;
  const max = Math.max(r, g, b), min = Math.min(r, g, b);
  const d = max - min;
  let h = 0;
  if (d !== 0) {
    if (max === r) h = ((g - b) / d) % 6;
    else if (max === g) h = (b - r) / d + 2;
    else h = (r - g) / d + 4;
    h = Math.round(h * 60);
    if (h < 0) h += 360;
  }
  const s = max === 0 ? 0 : d / max;
  return { h, s: Math.round(s * 100), v: Math.round(max * 100) };
}

export function rgbToCmyk(r, g, b) {
  if (r === 0 && g === 0 && b === 0) return { c: 0, m: 0, y: 0, k: 100 };
  const rr = r / 255, gg = g / 255, bb = b / 255;
  const k = 1 - Math.max(rr, gg, bb);
  return {
    c: Math.round(((1 - rr - k) / (1 - k)) * 100),
    m: Math.round(((1 - gg - k) / (1 - k)) * 100),
    y: Math.round(((1 - bb - k) / (1 - k)) * 100),
    k: Math.round(k * 100),
  };
}

export function srgbToLinear(c) {
  const v = c / 255;
  return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
}

export function rgbToOklch(r, g, b) {
  const lr = srgbToLinear(r), lg = srgbToLinear(g), lb = srgbToLinear(b);
  const l = Math.cbrt(0.4122214708 * lr + 0.5363325363 * lg + 0.0514459929 * lb);
  const m = Math.cbrt(0.2119034982 * lr + 0.6806995451 * lg + 0.1073969566 * lb);
  const s = Math.cbrt(0.0883024619 * lr + 0.2817188376 * lg + 0.6299787005 * lb);
  const L = 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s;
  const A = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s;
  const B = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s;
  const C = Math.sqrt(A * A + B * B);
  let H = Math.atan2(B, A) * (180 / Math.PI);
  if (H < 0) H += 360;
  return {
    l: Number((L * 100).toFixed(1)),
    c: Number(C.toFixed(3)),
    h: Math.round(C < 0.0005 ? 0 : H),
  };
}

export function relativeLuminance({ r, g, b }) {
  return 0.2126 * srgbToLinear(r) + 0.7152 * srgbToLinear(g) + 0.0722 * srgbToLinear(b);
}

export function contrastRatio(hex1, hex2) {
  const l1 = relativeLuminance(hexToRgb(hex1));
  const l2 = relativeLuminance(hexToRgb(hex2));
  const lighter = Math.max(l1, l2);
  const darker = Math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

export function idealTextColor(hex) {
  return relativeLuminance(hexToRgb(hex)) > 0.32 ? '#14270f' : '#faf5e6';
}

export const COLOR_BLIND_MATRICES = {
  normal: [1, 0, 0, 0, 1, 0, 0, 0, 1],
  protanopia: [0.567, 0.433, 0, 0.558, 0.442, 0, 0, 0.242, 0.758],
  deuteranopia: [0.625, 0.375, 0, 0.7, 0.3, 0, 0, 0.3, 0.7],
  tritanopia: [0.95, 0.05, 0, 0, 0.433, 0.567, 0, 0.475, 0.525],
  achromatopsia: [0.299, 0.587, 0.114, 0.299, 0.587, 0.114, 0.299, 0.587, 0.114],
};

export function simulateColorBlind(hex, mode) {
  const m = COLOR_BLIND_MATRICES[mode] || COLOR_BLIND_MATRICES.normal;
  const { r, g, b } = hexToRgb(hex);
  return rgbToHex(
    r * m[0] + g * m[1] + b * m[2],
    r * m[3] + g * m[4] + b * m[5],
    r * m[6] + g * m[7] + b * m[8]
  );
}

// ---------- File Type Detection ----------
export function detectFileKind(file) {
  const name = (file.name || '').toLowerCase();
  const type = (file.type || '').toLowerCase();
  if (type.startsWith('image/svg') || name.endsWith('.svg')) return 'svg';
  if (type.startsWith('image/')) return 'image';
  if (type === 'application/pdf' || name.endsWith('.pdf')) return 'pdf';
  if (type.startsWith('audio/')) return 'audio';
  if (name.endsWith('.json') || type === 'application/json') return 'json';
  if (name.endsWith('.md') || name.endsWith('.markdown')) return 'markdown';
  if (name.endsWith('.csv') || name.endsWith('.tsv') || type.startsWith('text/')) return 'text';
  return 'binary';
}

export function suggestedToolsForKind(kind) {
  const map = {
    image: ['strata', 'image-compressor', 'image-converter', 'palette-extractor', 'pixel-picker', 'metadata-stripper', 'matte-generator'],
    svg: ['svg-optimiser', 'image-converter', 'favicon-generator', 'base64-image'],
    pdf: ['folio', 'pdf-organiser', 'pdf-page-numbers', 'forma'],
    audio: ['forma'],
    json: ['json-formatter', 'forma', 'text-scratchpad'],
    markdown: ['markdown-editor', 'word-counter', 'forma', 'text-diff'],
    text: ['word-counter', 'text-scratchpad', 'text-diff', 'encoding-tools'],
    binary: ['forma'],
  };
  return map[kind] || ['forma'];
}

// ---------- High-Res Die-Cut Sticker PNG Generator ----------
export function downloadStickerPng({ title, subtitle, bg, fg, accent, shape = 'rect', filename = 'fahmtools-sticker.png' }) {
  const scale = 3;
  const w = shape === 'badge' ? 420 : 480;
  const h = shape === 'badge' ? 420 : 210;
  const canvas = document.createElement('canvas');
  canvas.width = w * scale;
  canvas.height = h * scale;
  const ctx = canvas.getContext('2d');
  ctx.scale(scale, scale);

  // Soft shadow backdrop
  ctx.save();
  ctx.shadowColor = 'rgba(20, 39, 15, 0.25)';
  ctx.shadowBlur = 16;
  ctx.shadowOffsetY = 6;

  // White die-cut outer border
  ctx.fillStyle = '#fffdf7';
  const pad = 22;
  if (shape === 'badge') {
    ctx.beginPath();
    ctx.arc(w / 2, h / 2, w / 2 - pad, 0, Math.PI * 2);
    ctx.fill();
  } else {
    ctx.fillRect(pad, pad, w - pad * 2, h - pad * 2);
  }
  ctx.restore();

  // Inner colored sticker body
  const border = 14;
  ctx.fillStyle = bg;
  if (shape === 'badge') {
    ctx.beginPath();
    ctx.arc(w / 2, h / 2, w / 2 - pad - border, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = accent || fg;
    ctx.lineWidth = 4;
    ctx.stroke();
  } else {
    ctx.fillRect(pad + border, pad + border, w - (pad + border) * 2, h - (pad + border) * 2);
    ctx.strokeStyle = accent || fg;
    ctx.lineWidth = 3;
    ctx.strokeRect(pad + border + 7, pad + border + 7, w - (pad + border + 7) * 2, h - (pad + border + 7) * 2);
  }

  // Title text (wrapped)
  ctx.fillStyle = fg;
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  const maxWidth = shape === 'badge' ? 250 : w - 120;
  ctx.font = `italic 700 ${shape === 'badge' ? 32 : 30}px "Open Sans", sans-serif`;

  const words = title.split(' ');
  const lines = [];
  let line = '';
  for (const word of words) {
    const test = line ? `${line} ${word}` : word;
    if (ctx.measureText(test).width > maxWidth && line) {
      lines.push(line);
      line = word;
    } else {
      line = test;
    }
  }
  if (line) lines.push(line);

  const lineH = 34;
  const totalH = lines.length * lineH;
  const startY = h / 2 - totalH / 2 + lineH / 2 - (subtitle ? 12 : 0);
  lines.forEach((ln, i) => ctx.fillText(ln, w / 2, startY + i * lineH));

  if (subtitle) {
    ctx.font = '600 13px "IBM Plex Mono", monospace';
    ctx.fillStyle = accent || fg;
    ctx.fillText(subtitle.toUpperCase(), w / 2, startY + lines.length * lineH + 8);
  }

  canvas.toBlob((blob) => {
    if (blob) downloadBlob(blob, filename);
  }, 'image/png');
}
