import { useEffect, useRef, useState } from 'react';
import { Download } from 'lucide-react';
import { ActionBar, FileDrop } from '../components/ToolWidgets';
import { HERO_ONE_IMG, HERO_TWO_IMG, MASCOT_IMG } from '../assets/images';
import { downloadBlob, downloadDataUrl, formatBytes, loadImage, readFileAsDataURL } from '../utils/helpers';

// 1. IMAGE COMPRESSOR
export function ImageCompressor({ handoffFile, notify }) {
  const [src, setSrc] = useState(null);
  const [origSize, setOrigSize] = useState(0);
  const [name, setName] = useState('image');
  const [format, setFormat] = useState('image/webp');
  const [quality, setQuality] = useState(0.76);
  const [maxW, setMaxW] = useState(1600);
  const [outUrl, setOutUrl] = useState('');
  const [outSize, setOutSize] = useState(0);
  const [dims, setDims] = useState({ w: 0, h: 0 });

  const load = async (file) => {
    setOrigSize(file.size);
    setName(file.name.replace(/\.[^.]+$/, ''));
    setSrc(await readFileAsDataURL(file));
  };

  useEffect(() => {
    if (handoffFile?.type?.startsWith('image/')) load(handoffFile);
  }, [handoffFile]);

  useEffect(() => {
    if (!src) return;
    loadImage(src).then((img) => {
      const scale = Math.min(1, maxW / img.width);
      const w = Math.round(img.width * scale);
      const h = Math.round(img.height * scale);
      setDims({ w, h });
      const c = document.createElement('canvas');
      c.width = w; c.height = h;
      const ctx = c.getContext('2d');
      if (format === 'image/jpeg') { ctx.fillStyle = '#fff'; ctx.fillRect(0, 0, w, h); }
      ctx.drawImage(img, 0, 0, w, h);
      c.toBlob((blob) => {
        if (blob) {
          setOutSize(blob.size);
          setOutUrl((old) => { if (old) URL.revokeObjectURL(old); return URL.createObjectURL(blob); });
        }
      }, format, quality);
    });
  }, [src, format, quality, maxW]);

  const savedPct = origSize && outSize ? Math.round(((origSize - outSize) / origSize) * 100) : 0;

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Compression Settings</div>
        <div className="canon-pane-body">
          <FileDrop accept="image/*" onFiles={load} label="Drop image to compress" />
          <div className="canon-seg">
            {[['image/webp', 'WebP'], ['image/jpeg', 'JPEG'], ['image/png', 'PNG']].map(([id, label]) => (
              <button key={id} className={`canon-seg-btn ${format === id ? 'is-active' : ''}`} onClick={() => setFormat(id)}>{label}</button>
            ))}
          </div>
          {format !== 'image/png' && (
            <div>
              <div className="canon-label">Quality <span>{Math.round(quality * 100)}%</span></div>
              <input type="range" min={0.1} max={1} step={0.02} value={quality} onChange={(e) => setQuality(Number(e.target.value))} className="canon-range" />
            </div>
          )}
          <div>
            <div className="canon-label">Max Width <span>{maxW}px</span></div>
            <input type="range" min={320} max={3840} step={40} value={maxW} onChange={(e) => setMaxW(Number(e.target.value))} className="canon-range" />
          </div>
          <div className="canon-stats" style={{ border: '1px solid var(--border)' }}>
            <div className="canon-stat"><span className="canon-stat-label">Original</span><span className="canon-stat-val">{formatBytes(origSize)}</span></div>
            <div className="canon-stat"><span className="canon-stat-label">Output</span><span className="canon-stat-val">{formatBytes(outSize)}</span></div>
            <div className="canon-stat"><span className="canon-stat-label">Dimensions</span><span className="canon-stat-val">{dims.w ? `${dims.w}×${dims.h}` : '—'}</span></div>
            <div className="canon-stat"><span className="canon-stat-label">Savings</span><span className="canon-stat-val" style={{ color: savedPct > 0 ? 'var(--success)' : 'var(--fg)' }}>{origSize ? `${savedPct}%` : '—'}</span></div>
          </div>
        </div>
        <ActionBar
          disabled={!outUrl}
          downloadLabel={`Download ${format.split('/')[1].toUpperCase()}`}
          onDownload={() => downloadDataUrl(outUrl, `${name}-compressed.${format.split('/')[1]}`)}
          notify={notify}
        />
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">Output Preview</div>
        <div className="canon-checker" style={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 16 }}>
          {outUrl ? <img src={outUrl} alt="Compressed preview" style={{ maxWidth: '100%', maxHeight: '65vh', border: '1px solid var(--border-strong)' }} /> : <span style={{ color: 'var(--muted-fg)' }}>No image loaded.</span>}
        </div>
      </div>
    </div>
  );
}

// 2. IMAGE CONVERTER
export function ImageConverter({ handoffFile, notify }) {
  const [src, setSrc] = useState(null);
  const [name, setName] = useState('image');
  const [format, setFormat] = useState('image/png');
  const [width, setWidth] = useState('');
  const [bg, setBg] = useState('#ffffff');

  useEffect(() => {
    if (handoffFile?.type?.startsWith('image/')) {
      setName(handoffFile.name.replace(/\.[^.]+$/, ''));
      readFileAsDataURL(handoffFile).then(setSrc);
    }
  }, [handoffFile]);

  const convert = async () => {
    if (!src) return;
    const img = await loadImage(src);
    const w = Number(width) || img.width;
    const h = Math.round((img.height / img.width) * w);
    const c = document.createElement('canvas');
    c.width = w; c.height = h;
    const ctx = c.getContext('2d');
    if (format === 'image/jpeg' || format === 'image/bmp') {
      ctx.fillStyle = bg; ctx.fillRect(0, 0, w, h);
    }
    ctx.drawImage(img, 0, 0, w, h);
    const ext = format.split('/')[1];
    c.toBlob((b) => {
      if (b) { downloadBlob(b, `${name}.${ext}`); notify?.(`Converted to ${name}.${ext}`); }
    }, format, 0.92);
  };

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Convert Image</div>
        <div className="canon-pane-body">
          <FileDrop accept="image/*" onFiles={async (f) => { setName(f.name.replace(/\.[^.]+$/, '')); setSrc(await readFileAsDataURL(f)); }} />
          <div className="canon-seg">
            {[['image/png', 'PNG'], ['image/jpeg', 'JPEG'], ['image/webp', 'WebP'], ['image/bmp', 'BMP']].map(([id, label]) => (
              <button key={id} className={`canon-seg-btn ${format === id ? 'is-active' : ''}`} onClick={() => setFormat(id)}>{label}</button>
            ))}
          </div>
          <div className="canon-grid-2">
            <div><label className="canon-label">Resize Width (optional px)</label><input className="canon-input mono" type="number" placeholder="Original" value={width} onChange={(e) => setWidth(e.target.value)} /></div>
            <div><label className="canon-label">Fill BG (for JPEG/BMP)</label><input type="color" value={bg} onChange={(e) => setBg(e.target.value)} style={{ width: '100%', height: 38, border: '1px solid var(--border-strong)', padding: 0 }} /></div>
          </div>
          <button className="canon-btn canon-btn-primary" disabled={!src} onClick={convert}>
            <Download size={15} /> Convert & Download
          </button>
        </div>
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">Preview</div>
        <div className="canon-checker" style={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 16 }}>
          {src ? <img src={src} alt="Preview" style={{ maxWidth: '100%', maxHeight: '60vh', border: '1px solid var(--border-strong)' }} /> : <span style={{ color: 'var(--muted-fg)' }}>Drop any image (PNG, JPG, WebP, SVG, GIF).</span>}
        </div>
      </div>
    </div>
  );
}

// 3. FAVICON GENERATOR
export function FaviconGenerator({ handoffFile, notify }) {
  const [src, setSrc] = useState(MASCOT_IMG);
  const sizes = [16, 32, 48, 180, 192, 512];

  useEffect(() => {
    if (handoffFile?.type?.startsWith('image/')) readFileAsDataURL(handoffFile).then(setSrc);
  }, [handoffFile]);

  const exportSize = async (s) => {
    const img = await loadImage(src);
    const c = document.createElement('canvas');
    c.width = s; c.height = s;
    const ctx = c.getContext('2d');
    const side = Math.min(img.width, img.height);
    ctx.drawImage(img, (img.width - side) / 2, (img.height - side) / 2, side, side, 0, 0, s, s);
    c.toBlob((b) => { if (b) { downloadBlob(b, `favicon-${s}x${s}.png`); notify?.(`Downloaded favicon-${s}x${s}.png`); } }, 'image/png');
  };

  const html = `<link rel="icon" type="image/png" sizes="32x32" href="/favicon-32x32.png" />\n<link rel="icon" type="image/png" sizes="16x16" href="/favicon-16x16.png" />\n<link rel="apple-touch-icon" sizes="180x180" href="/favicon-180x180.png" />`;

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Source Artwork</div>
        <div className="canon-pane-body">
          <FileDrop accept="image/*" onFiles={async (f) => setSrc(await readFileAsDataURL(f))} label="Upload square icon / logo" />
          <div className="canon-row" style={{ gap: 16 }}>
            {sizes.map((s) => (
              <button key={s} className="canon-btn" style={{ flexDirection: 'column', padding: 10 }} onClick={() => exportSize(s)}>
                <img src={src} alt={`${s}px`} style={{ width: Math.min(64, s), height: Math.min(64, s), objectFit: 'cover', border: '1px solid var(--border)' }} />
                <span className="mono" style={{ fontSize: 11 }}>{s}×{s} PNG</span>
              </button>
            ))}
          </div>
        </div>
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">HTML Snippet</div>
        <div className="canon-pane-body" style={{ flex: 1 }}>
          <pre className="canon-codebox" style={{ whiteSpace: 'pre-wrap' }}>{html}</pre>
        </div>
        <ActionBar copyValue={html} copyLabel="Copy HTML Links" notify={notify} />
      </div>
    </div>
  );
}

// 4. BASE64 IMAGE ENCODER
export function Base64Image({ handoffFile, notify }) {
  const [dataUrl, setDataUrl] = useState('');
  const [mode, setMode] = useState('raw');

  const load = async (f) => setDataUrl(await readFileAsDataURL(f));
  useEffect(() => {
    if (handoffFile?.type?.startsWith('image/')) load(handoffFile);
  }, [handoffFile]);

  const out = !dataUrl
    ? ''
    : mode === 'raw'
    ? dataUrl
    : mode === 'css'
    ? `background-image: url("${dataUrl}");`
    : `<img src="${dataUrl}" alt="" />`;

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Source Image</div>
        <div className="canon-pane-body">
          <FileDrop accept="image/*" onFiles={load} label="Drop image to encode as Base64" />
          <div className="canon-seg">
            <button className={`canon-seg-btn ${mode === 'raw' ? 'is-active' : ''}`} onClick={() => setMode('raw')}>Data URI</button>
            <button className={`canon-seg-btn ${mode === 'css' ? 'is-active' : ''}`} onClick={() => setMode('css')}>CSS url()</button>
            <button className={`canon-seg-btn ${mode === 'html' ? 'is-active' : ''}`} onClick={() => setMode('html')}>HTML &lt;img&gt;</button>
          </div>
          {dataUrl && <img src={dataUrl} alt="preview" style={{ maxWidth: '100%', maxHeight: 240, objectFit: 'contain', border: '1px solid var(--border)' }} />}
        </div>
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">Encoded Output · {formatBytes(out.length)}</div>
        <div className="canon-pane-body" style={{ flex: 1 }}>
          <textarea className="canon-textarea is-dashed" style={{ flex: 1 }} readOnly value={out} placeholder="Encoded string appears here..." />
        </div>
        <ActionBar disabled={!out} copyValue={out} copyLabel="Copy Base64" notify={notify} />
      </div>
    </div>
  );
}

// 5. METADATA STRIPPER
export function MetadataStripper({ handoffFile, notify }) {
  const [info, setInfo] = useState(null);
  const [cleanUrl, setCleanUrl] = useState('');

  const strip = async (file) => {
    const src = await readFileAsDataURL(file);
    const img = await loadImage(src);
    const c = document.createElement('canvas');
    c.width = img.width; c.height = img.height;
    c.getContext('2d').drawImage(img, 0, 0);
    const mime = file.type === 'image/png' ? 'image/png' : 'image/jpeg';
    c.toBlob((blob) => {
      if (!blob) return;
      setCleanUrl((old) => { if (old) URL.revokeObjectURL(old); return URL.createObjectURL(blob); });
      setInfo({ name: file.name, orig: file.size, clean: blob.size, w: img.width, h: img.height, mime });
      notify?.('Stripped EXIF/GPS metadata cleanly!');
    }, mime, 0.94);
  };

  useEffect(() => {
    if (handoffFile?.type?.startsWith('image/')) strip(handoffFile);
  }, [handoffFile]);

  return (
    <div className="canon-workspace is-single">
      <div className="canon-pane">
        <div className="canon-pane-body">
          <FileDrop accept="image/*" onFiles={strip} label="Drop image to strip EXIF, camera & GPS metadata" hint="Re-encodes pure pixels via Canvas — zero metadata survives" />
          {info && (
            <>
              <div className="canon-stats canon-stats-4" style={{ border: '1px solid var(--border)' }}>
                <div className="canon-stat"><span className="canon-stat-label">Original Size</span><span className="canon-stat-val">{formatBytes(info.orig)}</span></div>
                <div className="canon-stat"><span className="canon-stat-label">Cleaned Size</span><span className="canon-stat-val">{formatBytes(info.clean)}</span></div>
                <div className="canon-stat"><span className="canon-stat-label">Dimensions</span><span className="canon-stat-val">{info.w}×{info.h}</span></div>
                <div className="canon-stat"><span className="canon-stat-label">Metadata</span><span className="canon-badge is-ok" style={{ alignSelf: 'flex-start', marginTop: 4 }}>STRIPPED</span></div>
              </div>
              <img src={cleanUrl} alt="Cleaned" style={{ maxHeight: 340, objectFit: 'contain', alignSelf: 'center', border: '1px solid var(--border-strong)' }} />
              <button className="canon-btn canon-btn-primary" style={{ alignSelf: 'center' }} onClick={() => downloadDataUrl(cleanUrl, `clean-${info.name}`)}>
                <Download size={15} /> Download Clean Image
              </button>
            </>
          )}
        </div>
      </div>
    </div>
  );
}

// 6. PLACEHOLDER GENERATOR
export function PlaceholderGenerator({ notify }) {
  const [w, setW] = useState(800);
  const [h, setH] = useState(500);
  const [bg, setBg] = useState('#ede8d9');
  const [fg, setFg] = useState('#1e6626');
  const [label, setLabel] = useState('');

  const text = label.trim() || `${w} × ${h}`;
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}"><rect width="100%" height="100%" fill="${bg}"/><rect x="8" y="8" width="${Math.max(0, w - 16)}" height="${Math.max(0, h - 16)}" fill="none" stroke="${fg}" stroke-opacity="0.35" stroke-width="2" stroke-dasharray="8 6"/><text x="50%" y="50%" dominant-baseline="middle" text-anchor="middle" fill="${fg}" font-family="system-ui, sans-serif" font-weight="700" font-size="${Math.round(Math.min(w, h) / 8)}">${text}</text></svg>`;

  const dlPng = () => {
    const img = new Image();
    img.onload = () => {
      const c = document.createElement('canvas');
      c.width = w; c.height = h;
      c.getContext('2d').drawImage(img, 0, 0);
      c.toBlob((b) => b && downloadBlob(b, `placeholder-${w}x${h}.png`), 'image/png');
    };
    img.src = `data:image/svg+xml;charset=utf-8,${encodeURIComponent(svg)}`;
  };

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Placeholder Specs</div>
        <div className="canon-pane-body">
          <div className="canon-grid-2">
            <div><label className="canon-label">Width (px)</label><input type="number" className="canon-input mono" value={w} onChange={(e) => setW(Math.max(16, Number(e.target.value) || 100))} /></div>
            <div><label className="canon-label">Height (px)</label><input type="number" className="canon-input mono" value={h} onChange={(e) => setH(Math.max(16, Number(e.target.value) || 100))} /></div>
            <div><label className="canon-label">Background</label><input type="color" value={bg} onChange={(e) => setBg(e.target.value)} style={{ width: '100%', height: 38, padding: 0, border: '1px solid var(--border-strong)' }} /></div>
            <div><label className="canon-label">Text Colour</label><input type="color" value={fg} onChange={(e) => setFg(e.target.value)} style={{ width: '100%', height: 38, padding: 0, border: '1px solid var(--border-strong)' }} /></div>
          </div>
          <div><label className="canon-label">Custom Label (optional)</label><input className="canon-input" value={label} onChange={(e) => setLabel(e.target.value)} placeholder={`${w} × ${h}`} /></div>
          <div className="canon-row">
            <button className="canon-btn canon-btn-primary" onClick={dlPng}><Download size={14} /> Download PNG</button>
            <button className="canon-btn" onClick={() => downloadBlob(new Blob([svg], { type: 'image/svg+xml' }), `placeholder-${w}x${h}.svg`)}>Download SVG</button>
          </div>
        </div>
        <ActionBar copyValue={svg} copyLabel="Copy SVG Markup" notify={notify} />
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">Preview</div>
        <div className="canon-checker" style={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 20 }}>
          <img src={`data:image/svg+xml;charset=utf-8,${encodeURIComponent(svg)}`} alt="placeholder" style={{ maxWidth: '100%', maxHeight: '60vh', border: '1px solid var(--border-strong)' }} />
        </div>
      </div>
    </div>
  );
}

// 7. SVG OPTIMISER
export function SvgOptimiser({ notify }) {
  const [input, setInput] = useState(`<svg xmlns="http://www.w3.org/2000/svg" width="120" height="120" viewBox="0 0 120 120">\n  <!-- Hand-drawn emblem -->\n  <metadata>fahmtools sample</metadata>\n  <g>\n    <rect   x="10.0000"   y="10.0000"   width="100.0000"   height="100.0000"   fill="#1e6626" />\n    <circle cx="60.00" cy="60.00" r="28.000" fill="#faf5e6" />\n  </g>\n</svg>`);

  const output = input
    .replace(/<!--[\s\S]*?-->/g, '')
    .replace(/<metadata[\s\S]*?<\/metadata>/gi, '')
    .replace(/<title[\s\S]*?<\/title>/gi, '')
    .replace(/\s+/g, ' ')
    .replace(/>\s+</g, '><')
    .replace(/(\d+\.\d{2})\d+/g, '$1')
    .replace(/\.00(?=[^\d])/g, '')
    .trim();

  const orig = new Blob([input]).size;
  const opt = new Blob([output]).size;
  const saved = orig ? Math.round(((orig - opt) / orig) * 100) : 0;

  return (
    <div className="canon-workspace">
      <div className="canon-pane">
        <div className="canon-pane-head">Input SVG</div>
        <div className="canon-pane-body">
          <FileDrop accept=".svg,image/svg+xml" onFiles={async (f) => setInput(await f.text())} label="Drop SVG file" />
          <textarea className="canon-textarea is-dashed" style={{ flex: 1, minHeight: 240 }} value={input} onChange={(e) => setInput(e.target.value)} />
        </div>
      </div>
      <div className="canon-pane canon-pane-card">
        <div className="canon-stats" style={{ gridTemplateColumns: 'repeat(3, 1fr)' }}>
          <div className="canon-stat"><span className="canon-stat-label">Original</span><span className="canon-stat-val">{formatBytes(orig)}</span></div>
          <div className="canon-stat"><span className="canon-stat-label">Optimised</span><span className="canon-stat-val">{formatBytes(opt)}</span></div>
          <div className="canon-stat"><span className="canon-stat-label">Saved</span><span className="canon-stat-val" style={{ color: 'var(--success)' }}>{saved}%</span></div>
        </div>
        <div className="canon-pane-body" style={{ flex: 1 }}>
          <div className="canon-checker" style={{ padding: 16, display: 'flex', justifyContent: 'center', border: '1px solid var(--border)' }}>
            <img src={`data:image/svg+xml;charset=utf-8,${encodeURIComponent(output)}`} alt="svg preview" style={{ maxHeight: 140 }} />
          </div>
          <pre className="canon-codebox" style={{ flex: 1, whiteSpace: 'pre-wrap', wordBreak: 'break-all' }}>{output}</pre>
        </div>
        <ActionBar copyValue={output} onDownload={() => downloadBlob(new Blob([output], { type: 'image/svg+xml' }), 'optimised.svg')} notify={notify} />
      </div>
    </div>
  );
}

// 8. ARTWORK ENHANCER (Color noise / film grain overlay)
export function ArtworkEnhancer({ handoffFile, notify }) {
  const [src, setSrc] = useState(HERO_ONE_IMG);
  const [amount, setAmount] = useState(22);
  const [mono, setMono] = useState(false);
  const canvasRef = useRef(null);

  useEffect(() => {
    if (handoffFile?.type?.startsWith('image/')) readFileAsDataURL(handoffFile).then(setSrc);
  }, [handoffFile]);

  useEffect(() => {
    loadImage(src).then((img) => {
      const c = canvasRef.current;
      if (!c) return;
      const scale = Math.min(1, 1000 / img.width);
      c.width = Math.round(img.width * scale);
      c.height = Math.round(img.height * scale);
      const ctx = c.getContext('2d');
      ctx.drawImage(img, 0, 0, c.width, c.height);
      const data = ctx.getImageData(0, 0, c.width, c.height);
      const d = data.data;
      for (let i = 0; i < d.length; i += 4) {
        if (mono) {
          const n = (Math.random() - 0.5) * amount * 2;
          d[i] += n; d[i + 1] += n; d[i + 2] += n;
        } else {
          d[i] += (Math.random() - 0.5) * amount * 2;
          d[i + 1] += (Math.random() - 0.5) * amount * 2;
          d[i + 2] += (Math.random() - 0.5) * amount * 2;
        }
      }
      ctx.putImageData(data, 0, 0);
    });
  }, [src, amount, mono]);

  return (
    <div className="canon-workspace is-sidebar-split">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Grain Controls</div>
        <div className="canon-pane-body">
          <FileDrop accept="image/*" onFiles={async (f) => setSrc(await readFileAsDataURL(f))} label="Load Artwork" />
          <div>
            <div className="canon-label">Noise Intensity <span>{amount}</span></div>
            <input type="range" min={0} max={80} value={amount} onChange={(e) => setAmount(Number(e.target.value))} className="canon-range" />
          </div>
          <div className="canon-seg">
            <button className={`canon-seg-btn ${!mono ? 'is-active' : ''}`} onClick={() => setMono(false)}>Colour Noise</button>
            <button className={`canon-seg-btn ${mono ? 'is-active' : ''}`} onClick={() => setMono(true)}>Mono Grain</button>
          </div>
          <button className="canon-btn canon-btn-primary" onClick={() => canvasRef.current?.toBlob((b) => { if (b) { downloadBlob(b, 'enhanced-artwork.png'); notify?.('Exported enhanced artwork'); } })}>
            <Download size={15} /> Download PNG
          </button>
        </div>
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">Preview</div>
        <div style={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 16 }}>
          <canvas ref={canvasRef} style={{ maxWidth: '100%', maxHeight: '68vh', border: '1px solid var(--border-strong)' }} />
        </div>
      </div>
    </div>
  );
}

// 9. MATTE GENERATOR (Social Media)
export function MatteGenerator({ handoffFile, notify }) {
  const [src, setSrc] = useState(HERO_ONE_IMG);
  const [ratio, setRatio] = useState('1:1');
  const [pad, setPad] = useState(8);
  const [bg, setBg] = useState('#faf5e6');
  const canvasRef = useRef(null);

  useEffect(() => {
    if (handoffFile?.type?.startsWith('image/')) readFileAsDataURL(handoffFile).then(setSrc);
  }, [handoffFile]);

  useEffect(() => {
    loadImage(src).then((img) => {
      const c = canvasRef.current;
      if (!c) return;
      const [rw, rh] = ratio.split(':').map(Number);
      const outW = 1080;
      const outH = Math.round((outW * rh) / rw);
      c.width = outW; c.height = outH;
      const ctx = c.getContext('2d');
      ctx.fillStyle = bg; ctx.fillRect(0, 0, outW, outH);
      const margin = (Math.min(outW, outH) * pad) / 100;
      const maxW = outW - margin * 2, maxH = outH - margin * 2;
      const scale = Math.min(maxW / img.width, maxH / img.height);
      const dw = img.width * scale, dh = img.height * scale;
      ctx.drawImage(img, (outW - dw) / 2, (outH - dh) / 2, dw, dh);
    });
  }, [src, ratio, pad, bg]);

  return (
    <div className="canon-workspace is-sidebar-split">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Matte Settings</div>
        <div className="canon-pane-body">
          <FileDrop accept="image/*" onFiles={async (f) => setSrc(await readFileAsDataURL(f))} label="Open Image" />
          <div className="canon-seg">
            {['1:1', '4:5', '16:9', '9:16'].map((r) => (
              <button key={r} className={`canon-seg-btn ${ratio === r ? 'is-active' : ''}`} onClick={() => setRatio(r)}>{r}</button>
            ))}
          </div>
          <div>
            <div className="canon-label">Border Padding <span>{pad}%</span></div>
            <input type="range" min={0} max={25} value={pad} onChange={(e) => setPad(Number(e.target.value))} className="canon-range" />
          </div>
          <div>
            <label className="canon-label">Matte Colour</label>
            <input type="color" value={bg} onChange={(e) => setBg(e.target.value)} style={{ width: '100%', height: 38, border: '1px solid var(--border-strong)', padding: 0 }} />
          </div>
          <button className="canon-btn canon-btn-primary" onClick={() => canvasRef.current?.toBlob((b) => { if (b) { downloadBlob(b, `matte-${ratio.replace(':', 'x')}.png`); notify?.('Downloaded matte image'); } })}>
            <Download size={15} /> Download PNG
          </button>
        </div>
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">Framed Output</div>
        <div className="canon-checker" style={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 20 }}>
          <canvas ref={canvasRef} style={{ maxWidth: '100%', maxHeight: '68vh', border: '1px solid var(--border-strong)' }} />
        </div>
      </div>
    </div>
  );
}

// 10. SOCIAL MEDIA CROPPER
const SOCIAL_PRESETS = [
  { id: 'ig-sq', label: 'Instagram Square', w: 1080, h: 1080 },
  { id: 'ig-port', label: 'Instagram Portrait', w: 1080, h: 1350 },
  { id: 'x-post', label: 'X / Bluesky Post', w: 1200, h: 675 },
  { id: 'yt-thumb', label: 'YouTube Thumbnail', w: 1280, h: 720 },
  { id: 'ig-story', label: 'Story / Reel', w: 1080, h: 1920 },
];

export function SocialCropper({ handoffFile, notify }) {
  const [src, setSrc] = useState(HERO_TWO_IMG);
  const [presetId, setPresetId] = useState('ig-sq');
  const canvasRef = useRef(null);
  const preset = SOCIAL_PRESETS.find((p) => p.id === presetId);

  useEffect(() => {
    if (handoffFile?.type?.startsWith('image/')) readFileAsDataURL(handoffFile).then(setSrc);
  }, [handoffFile]);

  useEffect(() => {
    loadImage(src).then((img) => {
      const c = canvasRef.current;
      if (!c) return;
      c.width = preset.w; c.height = preset.h;
      const ctx = c.getContext('2d');
      const scale = Math.max(preset.w / img.width, preset.h / img.height);
      const dw = img.width * scale, dh = img.height * scale;
      ctx.drawImage(img, (preset.w - dw) / 2, (preset.h - dh) / 2, dw, dh);
    });
  }, [src, preset]);

  return (
    <div className="canon-workspace is-sidebar-split">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Crop Preset</div>
        <div className="canon-pane-body">
          <FileDrop accept="image/*" onFiles={async (f) => setSrc(await readFileAsDataURL(f))} label="Open Image" />
          <div className="canon-stack" style={{ border: '1px solid var(--border)' }}>
            {SOCIAL_PRESETS.map((p) => (
              <button
                key={p.id}
                className={`canon-seg-btn ${presetId === p.id ? 'is-active' : ''}`}
                style={{ textAlign: 'left', padding: '10px 12px', display: 'flex', justifyContent: 'space-between' }}
                onClick={() => setPresetId(p.id)}
              >
                <span>{p.label}</span>
                <span className="mono" style={{ fontSize: 11, opacity: 0.8 }}>{p.w}×{p.h}</span>
              </button>
            ))}
          </div>
          <button className="canon-btn canon-btn-primary" onClick={() => canvasRef.current?.toBlob((b) => { if (b) { downloadBlob(b, `${preset.id}.png`); notify?.(`Saved ${preset.label}`); } })}>
            <Download size={15} /> Download {preset.w}×{preset.h}
          </button>
        </div>
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">{preset.label} · {preset.w}×{preset.h}px</div>
        <div className="canon-checker" style={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 20 }}>
          <canvas ref={canvasRef} style={{ maxWidth: '100%', maxHeight: '68vh', border: '1px solid var(--border-strong)' }} />
        </div>
      </div>
    </div>
  );
}

// 11. WATERMARKER
export function Watermarker({ handoffFile, notify }) {
  const [src, setSrc] = useState(HERO_TWO_IMG);
  const [text, setText] = useState('© fahmtools');
  const [opacity, setOpacity] = useState(0.32);
  const [tile, setTile] = useState(true);
  const [size, setSize] = useState(34);
  const [color, setColor] = useState('#14270f');
  const canvasRef = useRef(null);

  useEffect(() => {
    if (handoffFile?.type?.startsWith('image/')) readFileAsDataURL(handoffFile).then(setSrc);
  }, [handoffFile]);

  useEffect(() => {
    loadImage(src).then((img) => {
      const c = canvasRef.current;
      if (!c) return;
      const scale = Math.min(1, 1200 / img.width);
      c.width = Math.round(img.width * scale);
      c.height = Math.round(img.height * scale);
      const ctx = c.getContext('2d');
      ctx.drawImage(img, 0, 0, c.width, c.height);
      ctx.save();
      ctx.globalAlpha = opacity;
      ctx.fillStyle = color;
      ctx.font = `italic 700 ${size}px "Open Sans", sans-serif`;
      if (tile) {
        ctx.translate(c.width / 2, c.height / 2);
        ctx.rotate(-0.45);
        for (let y = -c.height; y < c.height; y += size * 4) {
          for (let x = -c.width; x < c.width; x += Math.max(180, text.length * size * 0.8)) {
            ctx.fillText(text, x, y);
          }
        }
      } else {
        ctx.textAlign = 'right';
        ctx.fillText(text, c.width - 24, c.height - 24);
      }
      ctx.restore();
    });
  }, [src, text, opacity, tile, size, color]);

  return (
    <div className="canon-workspace is-sidebar-split">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Watermark Controls</div>
        <div className="canon-pane-body">
          <FileDrop accept="image/*" onFiles={async (f) => setSrc(await readFileAsDataURL(f))} label="Load Image" />
          <div><label className="canon-label">Watermark Text</label><input className="canon-input" value={text} onChange={(e) => setText(e.target.value)} /></div>
          <div className="canon-seg">
            <button className={`canon-seg-btn ${tile ? 'is-active' : ''}`} onClick={() => setTile(true)}>Tiled Diagonal</button>
            <button className={`canon-seg-btn ${!tile ? 'is-active' : ''}`} onClick={() => setTile(false)}>Corner Stamp</button>
          </div>
          <div><div className="canon-label">Opacity <span>{Math.round(opacity * 100)}%</span></div><input type="range" min={0.05} max={1} step={0.02} value={opacity} onChange={(e) => setOpacity(Number(e.target.value))} className="canon-range" /></div>
          <div><div className="canon-label">Font Size <span>{size}px</span></div><input type="range" min={14} max={96} value={size} onChange={(e) => setSize(Number(e.target.value))} className="canon-range" /></div>
          <div><label className="canon-label">Colour</label><input type="color" value={color} onChange={(e) => setColor(e.target.value)} style={{ width: '100%', height: 36, padding: 0, border: '1px solid var(--border-strong)' }} /></div>
          <button className="canon-btn canon-btn-primary" onClick={() => canvasRef.current?.toBlob((b) => { if (b) { downloadBlob(b, 'watermarked.png'); notify?.('Saved watermarked image'); } })}>
            <Download size={15} /> Download PNG
          </button>
        </div>
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">Preview</div>
        <div style={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 16 }}>
          <canvas ref={canvasRef} style={{ maxWidth: '100%', maxHeight: '68vh', border: '1px solid var(--border-strong)' }} />
        </div>
      </div>
    </div>
  );
}
