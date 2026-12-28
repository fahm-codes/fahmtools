import { useEffect, useMemo, useRef, useState } from 'react';
import { Lock, Unlock, RefreshCw, ArrowLeftRight } from 'lucide-react';
import { ActionBar, FileDrop } from '../components/ToolWidgets';
import {
  contrastRatio, copyText, hexToRgb, hslToHex, idealTextColor, loadImage,
  normalizeHex, readFileAsDataURL, rgbToCmyk, rgbToHex, rgbToHsl, rgbToHsv,
  rgbToOklch, simulateColorBlind
} from '../utils/helpers';

// 1. COLOUR CONVERTER
export function ColourConverter({ handoffText, notify }) {
  const [hex, setHex] = useState(normalizeHex(handoffText) || '#1e6626');
  const [raw, setRaw] = useState(normalizeHex(handoffText) || '#1e6626');

  const rgb = hexToRgb(hex);
  const hsl = rgbToHsl(rgb.r, rgb.g, rgb.b);
  const hsv = rgbToHsv(rgb.r, rgb.g, rgb.b);
  const cmyk = rgbToCmyk(rgb.r, rgb.g, rgb.b);
  const oklch = rgbToOklch(rgb.r, rgb.g, rgb.b);

  const formats = [
    ['HEX', hex.toUpperCase()],
    ['RGB', `rgb(${rgb.r}, ${rgb.g}, ${rgb.b})`],
    ['HSL', `hsl(${hsl.h}deg ${hsl.s}% ${hsl.l}%)`],
    ['HSV', `hsv(${hsv.h}, ${hsv.s}%, ${hsv.v}%)`],
    ['CMYK', `cmyk(${cmyk.c}%, ${cmyk.m}%, ${cmyk.y}%, ${cmyk.k}%)`],
    ['OKLCH', `oklch(${oklch.l}% ${oklch.c} ${oklch.h})`],
    ['CSS Var', `--colour: ${hex};`],
  ];

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Pick Colour</div>
        <div className="canon-pane-body">
          <div style={{ height: 180, background: hex, border: '1px solid var(--border-strong)', display: 'flex', alignItems: 'flex-end', justifyContent: 'space-between', padding: 14, color: idealTextColor(hex) }}>
            <span className="mono" style={{ fontSize: 28, fontWeight: 700 }}>{hex.toUpperCase()}</span>
            <span style={{ fontSize: 13, fontWeight: 600 }}>OKLCH {oklch.l}%</span>
          </div>
          <div className="canon-row" style={{ flexWrap: 'nowrap' }}>
            <input type="color" value={hex} onChange={(e) => { setHex(e.target.value); setRaw(e.target.value); }} style={{ width: 54, height: 42, border: '1px solid var(--border-strong)', padding: 0 }} />
            <input
              className="canon-input mono"
              style={{ fontSize: 18 }}
              value={raw}
              onChange={(e) => {
                setRaw(e.target.value);
                const n = normalizeHex(e.target.value);
                if (n) setHex(n);
              }}
              placeholder="#1e6626"
            />
          </div>
          <div className="canon-stack" style={{ border: '1px solid var(--border)' }}>
            {[['R', rgb.r, 0], ['G', rgb.g, 1], ['B', rgb.b, 2]].map(([ch, val, i]) => (
              <div key={ch} className="canon-block" style={{ padding: '8px 12px' }}>
                <div className="canon-label">{ch} <span>{val}</span></div>
                <input
                  type="range" min={0} max={255} value={val} className="canon-range"
                  onChange={(e) => {
                    const arr = [rgb.r, rgb.g, rgb.b];
                    arr[i] = Number(e.target.value);
                    const next = rgbToHex(arr[0], arr[1], arr[2]);
                    setHex(next); setRaw(next);
                  }}
                />
              </div>
            ))}
          </div>
        </div>
      </div>

      <div className="canon-pane">
        <div className="canon-pane-head">Converted Formats</div>
        <div className="canon-stack" style={{ flex: 1 }}>
          {formats.map(([label, val]) => (
            <div key={label} className="canon-block" style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
              <div>
                <div className="canon-label">{label}</div>
                <code className="mono" style={{ fontSize: 16, fontWeight: 600 }}>{val}</code>
              </div>
              <button className="canon-btn canon-btn-sm" onClick={async () => { await copyText(val); notify?.(`Copied ${label}`); }}>
                Copy
              </button>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}

// 2. CONTRAST CHECKER
export function ContrastChecker({ notify }) {
  const [fg, setFg] = useState('#14270f');
  const [bg, setBg] = useState('#faf5e6');
  const ratio = contrastRatio(fg, bg);
  const aaNormal = ratio >= 4.5;
  const aaLarge = ratio >= 3;
  const aaaNormal = ratio >= 7;
  const aaaLarge = ratio >= 4.5;

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Colours</div>
        <div className="canon-pane-body">
          <div className="canon-grid-2">
            <div>
              <label className="canon-label" style={{ marginBottom: 4 }}>Foreground (Text)</label>
              <div className="canon-row" style={{ flexWrap: 'nowrap' }}>
                <input type="color" value={fg} onChange={(e) => setFg(e.target.value)} style={{ width: 42, height: 38, border: '1px solid var(--border-strong)', padding: 0 }} />
                <input className="canon-input mono" value={fg} onChange={(e) => { const n = normalizeHex(e.target.value); if (n) setFg(n); }} />
              </div>
            </div>
            <div>
              <label className="canon-label" style={{ marginBottom: 4 }}>Background</label>
              <div className="canon-row" style={{ flexWrap: 'nowrap' }}>
                <input type="color" value={bg} onChange={(e) => setBg(e.target.value)} style={{ width: 42, height: 38, border: '1px solid var(--border-strong)', padding: 0 }} />
                <input className="canon-input mono" value={bg} onChange={(e) => { const n = normalizeHex(e.target.value); if (n) setBg(n); }} />
              </div>
            </div>
          </div>
          <button className="canon-btn" onClick={() => { setFg(bg); setBg(fg); }}>
            <ArrowLeftRight size={14} /> Swap Foreground & Background
          </button>
          <div style={{ padding: 24, background: bg, color: fg, border: '1px solid var(--border-strong)', display: 'flex', flexDirection: 'column', gap: 10 }}>
            <div style={{ fontSize: 30, fontWeight: 700, fontStyle: 'italic' }}>The quick brown fox jumps</div>
            <div style={{ fontSize: 16, lineHeight: 1.5 }}>
              Long live the handmade web. Clear legibility is the foundation of honest, calm interfaces that work for everyone.
            </div>
          </div>
        </div>
      </div>

      <div className="canon-pane">
        <div className="canon-pane-head">WCAG 2.1 Results</div>
        <div className="canon-block" style={{ alignItems: 'center', padding: 28 }}>
          <div className="canon-label">Contrast Ratio</div>
          <div className="mono" style={{ fontSize: 56, fontWeight: 700, color: ratio >= 4.5 ? 'var(--success)' : ratio >= 3 ? 'var(--warning)' : 'var(--destructive)' }}>
            {ratio.toFixed(2)}:1
          </div>
        </div>
        <div className="canon-stats">
          {[
            ['AA Normal (4.5:1)', aaNormal],
            ['AA Large (3:1)', aaLarge],
            ['AAA Normal (7:1)', aaaNormal],
            ['AAA Large (4.5:1)', aaaLarge],
          ].map(([label, pass]) => (
            <div key={label} className="canon-stat" style={{ padding: 18 }}>
              <span className="canon-stat-label">{label}</span>
              <span className={`canon-badge ${pass ? 'is-ok' : 'is-err'}`} style={{ alignSelf: 'flex-start', marginTop: 6 }}>
                {pass ? 'PASS' : 'FAIL'}
              </span>
            </div>
          ))}
        </div>
        <ActionBar copyValue={`${ratio.toFixed(2)}:1 (fg: ${fg}, bg: ${bg})`} copyLabel="Copy Report" notify={notify} />
      </div>
    </div>
  );
}

// 3. GRADIENT GENERATOR
export function GradientGenerator({ notify }) {
  const [type, setType] = useState('linear');
  const [angle, setAngle] = useState(135);
  const [stops, setStops] = useState([
    { color: '#1e6626', pos: 0 },
    { color: '#c2ad61', pos: 55 },
    { color: '#2b6a99', pos: 100 },
  ]);

  const stopStr = stops.map((s) => `${s.color} ${s.pos}%`).join(', ');
  const cssVal =
    type === 'linear'
      ? `linear-gradient(${angle}deg, ${stopStr})`
      : type === 'radial'
      ? `radial-gradient(circle, ${stopStr})`
      : `conic-gradient(from ${angle}deg, ${stopStr})`;
  const css = `background: ${cssVal};`;

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Gradient Controls</div>
        <div className="canon-pane-body">
          <div className="canon-seg">
            {['linear', 'radial', 'conic'].map((t) => (
              <button key={t} className={`canon-seg-btn ${type === t ? 'is-active' : ''}`} onClick={() => setType(t)}>{t.toUpperCase()}</button>
            ))}
          </div>
          {type !== 'radial' && (
            <div>
              <div className="canon-label">Angle <span>{angle}°</span></div>
              <input type="range" min={0} max={360} value={angle} onChange={(e) => setAngle(Number(e.target.value))} className="canon-range" />
            </div>
          )}
          <div className="canon-stack" style={{ border: '1px solid var(--border)' }}>
            {stops.map((st, i) => (
              <div key={i} className="canon-block" style={{ flexDirection: 'row', alignItems: 'center', gap: 10, padding: '8px 10px' }}>
                <input
                  type="color" value={st.color}
                  onChange={(e) => setStops((prev) => prev.map((x, j) => (j === i ? { ...x, color: e.target.value } : x)))}
                  style={{ width: 36, height: 30, border: '1px solid var(--border-strong)', padding: 0 }}
                />
                <input
                  type="range" min={0} max={100} value={st.pos} className="canon-range"
                  onChange={(e) => setStops((prev) => prev.map((x, j) => (j === i ? { ...x, pos: Number(e.target.value) } : x)))}
                />
                <span className="mono" style={{ width: 40, textAlign: 'right', fontSize: 12 }}>{st.pos}%</span>
                {stops.length > 2 && (
                  <button className="canon-btn canon-btn-sm canon-btn-danger" onClick={() => setStops((p) => p.filter((_, j) => j !== i))}>×</button>
                )}
              </div>
            ))}
          </div>
          <button className="canon-btn" onClick={() => setStops((p) => [...p, { color: hslToHex(Math.random() * 360, 58, 48), pos: 50 }])}>
            + Add Colour Stop
          </button>
        </div>
      </div>

      <div className="canon-pane">
        <div className="canon-pane-head">Preview</div>
        <div style={{ flex: 1, minHeight: 280, background: cssVal, borderBottom: '1px solid var(--border)' }} />
        <div className="canon-block">
          <div className="canon-label">CSS</div>
          <pre className="canon-codebox" style={{ whiteSpace: 'pre-wrap' }}>{css}</pre>
        </div>
        <ActionBar copyValue={css} copyLabel="Copy CSS" notify={notify} />
      </div>
    </div>
  );
}

// 4. PALETTE GENERATOR
export function PaletteGenerator({ notify }) {
  const [swatches, setSwatches] = useState([
    { hex: '#14270f', locked: false },
    { hex: '#1e6626', locked: false },
    { hex: '#6e9463', locked: false },
    { hex: '#c2ad61', locked: false },
    { hex: '#faf5e6', locked: false },
  ]);

  const randomize = () => {
    const baseHue = Math.floor(Math.random() * 360);
    setSwatches((prev) =>
      prev.map((s, i) => {
        if (s.locked) return s;
        const h = (baseHue + i * 28 + Math.random() * 18) % 360;
        const sat = 38 + Math.random() * 34;
        const l = 18 + i * 16;
        return { ...s, hex: hslToHex(h, sat, Math.min(92, l)) };
      })
    );
  };

  const cssVars = swatches.map((s, i) => `  --color-${i + 1}: ${s.hex};`).join('\n');
  const exportCss = `:root {\n${cssVars}\n}`;

  return (
    <div className="canon-workspace is-single">
      <div className="canon-pane">
        <div className="canon-pane-head">
          <span>Interactive 5-Colour Palette</span>
          <button className="canon-btn canon-btn-primary canon-btn-sm" onClick={randomize}>
            <RefreshCw size={13} /> Generate New Palette
          </button>
        </div>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(5, minmax(0, 1fr))', minHeight: 360 }}>
          {swatches.map((s, i) => {
            const fg = idealTextColor(s.hex);
            return (
              <div
                key={i}
                style={{
                  background: s.hex,
                  color: fg,
                  display: 'flex',
                  flexDirection: 'column',
                  justifyContent: 'space-between',
                  padding: 16,
                }}
              >
                <button
                  onClick={() => setSwatches((p) => p.map((x, j) => (j === i ? { ...x, locked: !x.locked } : x)))}
                  style={{ alignSelf: 'flex-end', color: fg, opacity: s.locked ? 1 : 0.6 }}
                  title={s.locked ? 'Unlock' : 'Lock'}
                >
                  {s.locked ? <Lock size={18} /> : <Unlock size={18} />}
                </button>
                <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
                  <input
                    type="color"
                    value={s.hex}
                    onChange={(e) => setSwatches((p) => p.map((x, j) => (j === i ? { ...x, hex: e.target.value } : x)))}
                    style={{ width: '100%', height: 28, border: `1px solid ${fg}`, background: 'transparent', padding: 0 }}
                  />
                  <button
                    className="mono"
                    style={{ fontSize: 18, fontWeight: 700, textAlign: 'left', color: fg }}
                    onClick={async () => { await copyText(s.hex); notify?.(`Copied ${s.hex}`); }}
                  >
                    {s.hex.toUpperCase()}
                  </button>
                </div>
              </div>
            );
          })}
        </div>
        <div className="canon-block">
          <div className="canon-label">CSS Variables</div>
          <pre className="canon-codebox">{exportCss}</pre>
        </div>
        <ActionBar copyValue={exportCss} copyLabel="Copy CSS Variables" notify={notify} />
      </div>
    </div>
  );
}

// 5. HARMONY GENERATOR
export function HarmonyGenerator({ notify }) {
  const [hex, setHex] = useState('#1e6626');
  const [scheme, setScheme] = useState('complementary');
  const rgb = hexToRgb(hex);
  const { h, s, l } = rgbToHsl(rgb.r, rgb.g, rgb.b);

  const offsets = {
    complementary: [0, 180],
    analogous: [-30, 0, 30],
    triadic: [0, 120, 240],
    split: [0, 150, 210],
    tetradic: [0, 90, 180, 270],
    mono: [0],
  };

  const colors =
    scheme === 'mono'
      ? [20, 36, 52, 68, 84].map((ll) => hslToHex(h, s, ll))
      : offsets[scheme].map((d) => hslToHex(h + d, s, l));

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Base Colour & Harmony</div>
        <div className="canon-pane-body">
          <div className="canon-row" style={{ flexWrap: 'nowrap' }}>
            <input type="color" value={hex} onChange={(e) => setHex(e.target.value)} style={{ width: 48, height: 40, border: '1px solid var(--border-strong)', padding: 0 }} />
            <input className="canon-input mono" value={hex} onChange={(e) => { const n = normalizeHex(e.target.value); if (n) setHex(n); }} />
          </div>
          <div className="ft-grid ft-grid-2" style={{ border: '1px solid var(--border)' }}>
            {[
              ['complementary', 'Complementary'],
              ['analogous', 'Analogous'],
              ['triadic', 'Triadic'],
              ['split', 'Split-Complementary'],
              ['tetradic', 'Tetradic'],
              ['mono', 'Monochromatic'],
            ].map(([id, label]) => (
              <button
                key={id}
                className={`canon-seg-btn ${scheme === id ? 'is-active' : ''}`}
                style={{ padding: 12 }}
                onClick={() => setScheme(id)}
              >
                {label}
              </button>
            ))}
          </div>
        </div>
      </div>

      <div className="canon-pane">
        <div className="canon-pane-head">Harmony Swatches</div>
        <div style={{ display: 'flex', flexDirection: 'column', flex: 1 }}>
          {colors.map((c, i) => (
            <button
              key={i}
              style={{
                flex: 1,
                minHeight: 68,
                background: c,
                color: idealTextColor(c),
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
                padding: '0 20px',
              }}
              onClick={async () => { await copyText(c); notify?.(`Copied ${c}`); }}
            >
              <span className="mono" style={{ fontSize: 20, fontWeight: 700 }}>{c.toUpperCase()}</span>
              <span style={{ fontSize: 12, fontWeight: 600 }}>Click to copy</span>
            </button>
          ))}
        </div>
        <ActionBar copyValue={colors.join(', ')} copyLabel="Copy Hex List" notify={notify} />
      </div>
    </div>
  );
}

// 6. TAILWIND SHADE GENERATOR
export function TailwindShades({ notify }) {
  const [name, setName] = useState('forest');
  const [hex, setHex] = useState('#1e6626');
  const rgb = hexToRgb(hex);
  const { h, s } = rgbToHsl(rgb.r, rgb.g, rgb.b);

  const steps = [
    [50, 96], [100, 91], [200, 82], [300, 70], [400, 56],
    [500, 44], [600, 35], [700, 27], [800, 20], [900, 14], [950, 9],
  ];
  const scale = steps.map(([k, l]) => [k, hslToHex(h, Math.min(95, s + (k < 300 ? -8 : 4)), l)]);
  const cssOut = scale.map(([k, c]) => `--color-${name}-${k}: ${c};`).join('\n');

  return (
    <div className="canon-workspace is-single">
      <div className="canon-pane">
        <div className="canon-pane-body">
          <div className="canon-row">
            <input type="color" value={hex} onChange={(e) => setHex(e.target.value)} style={{ width: 46, height: 38, border: '1px solid var(--border-strong)', padding: 0 }} />
            <input className="canon-input mono" style={{ width: 140 }} value={hex} onChange={(e) => { const n = normalizeHex(e.target.value); if (n) setHex(n); }} />
            <input className="canon-input" style={{ width: 180 }} value={name} onChange={(e) => setName(e.target.value.replace(/[^a-z0-9-]/gi, ''))} placeholder="token name" />
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(11, minmax(60px, 1fr))', gap: 1, background: 'var(--border)', overflowX: 'auto' }}>
            {scale.map(([k, c]) => (
              <button
                key={k}
                style={{
                  background: c,
                  color: idealTextColor(c),
                  height: 140,
                  display: 'flex',
                  flexDirection: 'column',
                  justifyContent: 'space-between',
                  padding: 8,
                  textAlign: 'left',
                }}
                onClick={async () => { await copyText(c); notify?.(`Copied ${name}-${k}: ${c}`); }}
              >
                <span style={{ fontWeight: 700, fontSize: 13 }}>{k}</span>
                <span className="mono" style={{ fontSize: 10 }}>{c}</span>
              </button>
            ))}
          </div>
          <pre className="canon-codebox">{cssOut}</pre>
        </div>
        <ActionBar copyValue={cssOut} copyLabel="Copy CSS Tokens" notify={notify} />
      </div>
    </div>
  );
}

// 7. COLOUR BLINDNESS SIMULATOR
export function ColourBlindnessSim({ handoffFile }) {
  const [mode, setMode] = useState('deuteranopia');
  const [imgSrc, setImgSrc] = useState(null);
  const canvasRef = useRef(null);
  const samplePalette = ['#1e6626', '#cc272e', '#2b6a99', '#d99a1e', '#8b3a8b', '#faf5e6'];

  useEffect(() => {
    if (handoffFile?.type?.startsWith('image/')) {
      readFileAsDataURL(handoffFile).then(setImgSrc);
    }
  }, [handoffFile]);

  useEffect(() => {
    if (!imgSrc || !canvasRef.current) return;
    loadImage(imgSrc).then((img) => {
      const c = canvasRef.current;
      const scale = Math.min(1, 700 / img.width);
      c.width = Math.round(img.width * scale);
      c.height = Math.round(img.height * scale);
      const ctx = c.getContext('2d');
      ctx.drawImage(img, 0, 0, c.width, c.height);
      const id = ctx.getImageData(0, 0, c.width, c.height);
      const d = id.data;
      const m = {
        normal: [1,0,0,0,1,0,0,0,1],
        protanopia: [0.567,0.433,0,0.558,0.442,0,0,0.242,0.758],
        deuteranopia: [0.625,0.375,0,0.7,0.3,0,0,0.3,0.7],
        tritanopia: [0.95,0.05,0,0,0.433,0.567,0,0.475,0.525],
        achromatopsia: [0.299,0.587,0.114,0.299,0.587,0.114,0.299,0.587,0.114],
      }[mode];
      for (let i = 0; i < d.length; i += 4) {
        const r = d[i], g = d[i + 1], b = d[i + 2];
        d[i] = r * m[0] + g * m[1] + b * m[2];
        d[i + 1] = r * m[3] + g * m[4] + b * m[5];
        d[i + 2] = r * m[6] + g * m[7] + b * m[8];
      }
      ctx.putImageData(id, 0, 0);
    });
  }, [imgSrc, mode]);

  return (
    <div className="canon-workspace is-single">
      <div className="canon-pane">
        <div className="canon-pane-body">
          <div className="canon-seg">
            {['normal', 'protanopia', 'deuteranopia', 'tritanopia', 'achromatopsia'].map((m) => (
              <button key={m} className={`canon-seg-btn ${mode === m ? 'is-active' : ''}`} onClick={() => setMode(m)}>
                {m.charAt(0).toUpperCase() + m.slice(1)}
              </button>
            ))}
          </div>
          <div className="canon-grid-2">
            <div>
              <div className="canon-label" style={{ marginBottom: 4 }}>Original Swatches</div>
              <div style={{ display: 'flex', height: 80, border: '1px solid var(--border)' }}>
                {samplePalette.map((c) => <div key={c} style={{ flex: 1, background: c }} />)}
              </div>
            </div>
            <div>
              <div className="canon-label" style={{ marginBottom: 4 }}>Simulated ({mode})</div>
              <div style={{ display: 'flex', height: 80, border: '1px solid var(--border)' }}>
                {samplePalette.map((c) => <div key={c} style={{ flex: 1, background: simulateColorBlind(c, mode) }} />)}
              </div>
            </div>
          </div>
          <FileDrop accept="image/*" onFiles={async (f) => setImgSrc(await readFileAsDataURL(f))} label="Or drop an image to simulate" />
          {imgSrc && <canvas ref={canvasRef} style={{ maxWidth: '100%', border: '1px solid var(--border-strong)', alignSelf: 'center' }} />}
        </div>
      </div>
    </div>
  );
}

// 8. PALETTE EXTRACTOR
export function PaletteExtractor({ handoffFile, notify }) {
  const [imgSrc, setImgSrc] = useState(null);
  const [colors, setColors] = useState([]);

  const extract = async (file) => {
    const url = await readFileAsDataURL(file);
    setImgSrc(url);
    const img = await loadImage(url);
    const c = document.createElement('canvas');
    const max = 80;
    const scale = Math.min(1, max / Math.max(img.width, img.height));
    c.width = Math.max(1, Math.round(img.width * scale));
    c.height = Math.max(1, Math.round(img.height * scale));
    const ctx = c.getContext('2d');
    ctx.drawImage(img, 0, 0, c.width, c.height);
    const data = ctx.getImageData(0, 0, c.width, c.height).data;
    const buckets = new Map();
    for (let i = 0; i < data.length; i += 4) {
      if (data[i + 3] < 128) continue;
      const r = Math.round(data[i] / 24) * 24;
      const g = Math.round(data[i + 1] / 24) * 24;
      const b = Math.round(data[i + 2] / 24) * 24;
      const key = rgbToHex(r, g, b);
      buckets.set(key, (buckets.get(key) || 0) + 1);
    }
    const sorted = Array.from(buckets.entries()).sort((a, b) => b[1] - a[1]);
    const picked = [];
    for (const [hex] of sorted) {
      const rgb = hexToRgb(hex);
      const far = picked.every((p) => {
        const pr = hexToRgb(p);
        return Math.hypot(rgb.r - pr.r, rgb.g - pr.g, rgb.b - pr.b) > 48;
      });
      if (far) picked.push(hex);
      if (picked.length >= 8) break;
    }
    setColors(picked);
  };

  useEffect(() => {
    if (handoffFile?.type?.startsWith('image/')) extract(handoffFile);
  }, [handoffFile]);

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Source Image</div>
        <div className="canon-pane-body">
          <FileDrop accept="image/*" onFiles={extract} label="Drop an image to extract its palette" />
          {imgSrc && <img src={imgSrc} alt="Source" style={{ maxWidth: '100%', maxHeight: 360, objectFit: 'contain', border: '1px solid var(--border)' }} />}
        </div>
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">Dominant Colours ({colors.length})</div>
        {colors.length === 0 ? (
          <div className="canon-block" style={{ color: 'var(--muted-fg)' }}>Upload any photo or illustration to extract up to 8 distinct dominant colours.</div>
        ) : (
          <div style={{ display: 'flex', flexDirection: 'column', flex: 1 }}>
            {colors.map((c) => (
              <button
                key={c}
                style={{ flex: 1, minHeight: 54, background: c, color: idealTextColor(c), display: 'flex', justifyContent: 'space-between', alignItems: 'center', padding: '0 18px' }}
                onClick={async () => { await copyText(c); notify?.(`Copied ${c}`); }}
              >
                <span className="mono" style={{ fontSize: 17, fontWeight: 700 }}>{c.toUpperCase()}</span>
                <span style={{ fontSize: 12 }}>Copy</span>
              </button>
            ))}
          </div>
        )}
        <ActionBar disabled={!colors.length} copyValue={colors.join('\n')} copyLabel="Copy Palette" notify={notify} />
      </div>
    </div>
  );
}

// 9. PIXEL PICKER (with magnified zoom loupe)
export function PixelPicker({ handoffFile, notify }) {
  const canvasRef = useRef(null);
  const loupeRef = useRef(null);
  const [loaded, setLoaded] = useState(false);
  const [picked, setPicked] = useState('#1e6626');
  const [hoverHex, setHoverHex] = useState('#1e6626');
  const [coords, setCoords] = useState({ x: 0, y: 0 });

  const load = async (file) => {
    const url = await readFileAsDataURL(file);
    const img = await loadImage(url);
    const c = canvasRef.current;
    const scale = Math.min(1, 900 / img.width);
    c.width = Math.round(img.width * scale);
    c.height = Math.round(img.height * scale);
    c.getContext('2d').drawImage(img, 0, 0, c.width, c.height);
    setLoaded(true);
  };

  useEffect(() => {
    if (handoffFile?.type?.startsWith('image/')) load(handoffFile);
  }, [handoffFile]);

  const sample = (e, click = false) => {
    const c = canvasRef.current;
    if (!c || !loaded) return;
    const rect = c.getBoundingClientRect();
    const x = Math.max(0, Math.min(c.width - 1, Math.floor(((e.clientX - rect.left) / rect.width) * c.width)));
    const y = Math.max(0, Math.min(c.height - 1, Math.floor(((e.clientY - rect.top) / rect.height) * c.height)));
    const ctx = c.getContext('2d');
    const [r, g, b] = ctx.getImageData(x, y, 1, 1).data;
    const h = rgbToHex(r, g, b);
    setHoverHex(h);
    setCoords({ x, y });
    if (click) {
      setPicked(h);
      copyText(h);
      notify?.(`Picked & copied ${h}`);
    }
    const lc = loupeRef.current;
    if (lc) {
      const lctx = lc.getContext('2d');
      lctx.imageSmoothingEnabled = false;
      lctx.clearRect(0, 0, 110, 110);
      lctx.drawImage(c, x - 5, y - 5, 11, 11, 0, 0, 110, 110);
      lctx.strokeStyle = '#ff3b30';
      lctx.lineWidth = 2;
      lctx.strokeRect(50, 50, 10, 10);
    }
  };

  return (
    <div className="canon-workspace is-sidebar-split">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Zoom Loupe & Sample</div>
        <div className="canon-pane-body">
          <FileDrop accept="image/*" onFiles={load} label="Load Image" />
          <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
            <canvas ref={loupeRef} width={110} height={110} style={{ border: '2px solid var(--primary)', background: 'var(--muted)' }} />
            <div>
              <div className="canon-label">Hover</div>
              <div className="mono" style={{ fontSize: 18, fontWeight: 700 }}>{hoverHex.toUpperCase()}</div>
              <div className="mono" style={{ fontSize: 12, color: 'var(--muted-fg)' }}>x:{coords.x} y:{coords.y}</div>
            </div>
          </div>
          <div style={{ padding: 14, background: picked, color: idealTextColor(picked), border: '1px solid var(--border-strong)' }}>
            <div style={{ fontSize: 11, textTransform: 'uppercase', letterSpacing: '0.06em' }}>Last Picked (copied)</div>
            <div className="mono" style={{ fontSize: 22, fontWeight: 700 }}>{picked.toUpperCase()}</div>
          </div>
        </div>
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">Click any pixel to sample & copy</div>
        <div className="canon-pane-body" style={{ alignItems: 'center', justifyContent: 'center' }}>
          <canvas
            ref={canvasRef}
            onMouseMove={(e) => sample(e, false)}
            onClick={(e) => sample(e, true)}
            style={{ maxWidth: '100%', border: '1px solid var(--border-strong)', cursor: 'crosshair', display: loaded ? 'block' : 'none' }}
          />
          {!loaded && <div style={{ color: 'var(--muted-fg)' }}>Drop an image on the left to inspect pixels up close.</div>}
        </div>
      </div>
    </div>
  );
}
