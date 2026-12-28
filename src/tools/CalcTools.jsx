import { useEffect, useMemo, useRef, useState } from 'react';
import { ActionBar } from '../components/ToolWidgets';

// 1. BASE CONVERTER (BigInt)
export function BaseConverter({ notify }) {
  const [val, setVal] = useState('255');
  const [fromBase, setFromBase] = useState(10);

  const num = useMemo(() => {
    try {
      const clean = val.trim().replace(/^0[xob]/i, '').replace(/[\s_]/g, '');
      if (!clean) return null;
      const digits = '0123456789abcdefghijklmnopqrstuvwxyz';
      let acc = 0n;
      const b = BigInt(fromBase);
      for (const ch of clean.toLowerCase()) {
        const d = digits.indexOf(ch);
        if (d < 0 || d >= fromBase) return null;
        acc = acc * b + BigInt(d);
      }
      return acc;
    } catch {
      return null;
    }
  }, [val, fromBase]);

  const rows = [
    ['Decimal (10)', num != null ? num.toString(10) : '—'],
    ['Hexadecimal (16)', num != null ? `0x${num.toString(16).toUpperCase()}` : '—'],
    ['Binary (2)', num != null ? num.toString(2) : '—'],
    ['Octal (8)', num != null ? num.toString(8) : '—'],
    ['Base-36', num != null ? num.toString(36).toUpperCase() : '—'],
  ];

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Input Value</div>
        <div className="canon-pane-body">
          <div className="canon-seg">
            {[[10, 'DEC'], [16, 'HEX'], [2, 'BIN'], [8, 'OCT']].map(([b, l]) => (
              <button key={b} className={`canon-seg-btn ${fromBase === b ? 'is-active' : ''}`} onClick={() => setFromBase(b)}>{l}</button>
            ))}
          </div>
          <input className="canon-input mono" style={{ fontSize: 26, fontWeight: 700 }} value={val} onChange={(e) => setVal(e.target.value)} />
          {num == null && val.trim() && <span className="canon-badge is-err">Invalid digits for base {fromBase}</span>}
        </div>
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">Converted Bases</div>
        <div className="canon-stack" style={{ flex: 1 }}>
          {rows.map(([label, out]) => (
            <div key={label} className="canon-block" style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
              <div>
                <div className="canon-label">{label}</div>
                <code className="mono" style={{ fontSize: 18, fontWeight: 700, wordBreak: 'break-all' }}>{out}</code>
              </div>
              <button className="canon-btn canon-btn-sm" onClick={() => { navigator.clipboard?.writeText(out); notify?.(`Copied ${label}`); }}>Copy</button>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}

// 2. SCIENTIFIC CALCULATOR
function evalMath(expr, deg = false) {
  const f = deg ? Math.PI / 180 : 1;
  const safe = expr
    .replace(/\^/g, '**')
    .replace(/π|pi/gi, 'Math.PI')
    .replace(/\be\b/g, 'Math.E')
    .replace(/\bsin\(/g, `Math.sin(${f}*`)
    .replace(/\bcos\(/g, `Math.cos(${f}*`)
    .replace(/\btan\(/g, `Math.tan(${f}*`)
    .replace(/\bsqrt\(/g, 'Math.sqrt(')
    .replace(/\blog\(/g, 'Math.log10(')
    .replace(/\bln\(/g, 'Math.log(')
    .replace(/\babs\(/g, 'Math.abs(');
  if (/[^0-9+\-*/().,\sMathsincoqrtlgbPIE*]/.test(safe.replace(/Math\.(PI|E|sin|cos|tan|sqrt|log10|log|abs)/g, ''))) {
    throw new Error('Unsupported characters');
  }
  // eslint-disable-next-line no-new-func
  const res = Function(`"use strict"; return (${safe})`)();
  if (!Number.isFinite(res)) throw new Error('Undefined result');
  return res;
}

export function ScientificCalculator({ notify }) {
  const [expr, setExpr] = useState('sin(30) + sqrt(144)');
  const [deg, setDeg] = useState(true);
  const [history, setHistory] = useState([]);

  let preview = '';
  try {
    preview = expr.trim() ? String(Number(evalMath(expr, deg).toPrecision(12))) : '';
  } catch {
    preview = '—';
  }

  const commit = () => {
    try {
      const r = Number(evalMath(expr, deg).toPrecision(12));
      setHistory((h) => [[expr, String(r)], ...h.slice(0, 14)]);
      setExpr(String(r));
    } catch (e) {
      notify?.(e.message);
    }
  };

  const keys = ['7','8','9','/','sin(','4','5','6','*','cos(','1','2','3','-','tan(','0','.','(',')','sqrt(','+','^','pi','log(','C'];

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">
          <span>Calculator</span>
          <div className="canon-seg" style={{ width: 120 }}>
            <button className={`canon-seg-btn ${deg ? 'is-active' : ''}`} onClick={() => setDeg(true)}>DEG</button>
            <button className={`canon-seg-btn ${!deg ? 'is-active' : ''}`} onClick={() => setDeg(false)}>RAD</button>
          </div>
        </div>
        <div className="canon-pane-body">
          <input className="canon-input mono" style={{ fontSize: 22 }} value={expr} onChange={(e) => setExpr(e.target.value)} onKeyDown={(e) => e.key === 'Enter' && commit()} />
          <div style={{ textAlign: 'right', fontSize: 32, fontWeight: 700, color: 'var(--primary)' }} className="mono">{preview}</div>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(5, 1fr)', gap: 4 }}>
            {keys.map((k) => (
              <button
                key={k}
                className="canon-btn"
                style={{ padding: '12px 0', fontWeight: 700 }}
                onClick={() => (k === 'C' ? setExpr('') : setExpr((s) => s + k))}
              >
                {k}
              </button>
            ))}
          </div>
          <button className="canon-btn canon-btn-primary" style={{ padding: 12, fontSize: 18 }} onClick={commit}>=</button>
        </div>
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">History Tape</div>
        <div className="canon-stack">
          {history.length === 0 ? (
            <div className="canon-block" style={{ color: 'var(--muted-fg)' }}>Press = or Enter to record calculations.</div>
          ) : (
            history.map(([e, r], i) => (
              <button key={i} className="canon-block" style={{ flexDirection: 'row', justifyContent: 'space-between', textAlign: 'left' }} onClick={() => setExpr(r)}>
                <span className="mono" style={{ color: 'var(--muted-fg)' }}>{e}</span>
                <span className="mono" style={{ fontWeight: 700 }}>= {r}</span>
              </button>
            ))
          )}
        </div>
      </div>
    </div>
  );
}

// 3. TIME CALCULATOR
export function TimeCalculator({ notify }) {
  const [nowSec, setNowSec] = useState(() => Math.floor(Date.now() / 1000));
  const [tsInput, setTsInput] = useState(() => String(Math.floor(Date.now() / 1000)));
  const [d1, setD1] = useState('2026-01-01');
  const [d2, setD2] = useState('2026-12-28');

  useEffect(() => {
    const id = setInterval(() => setNowSec(Math.floor(Date.now() / 1000)), 1000);
    return () => clearInterval(id);
  }, []);

  const parsedDate = useMemo(() => {
    const n = Number(tsInput);
    if (!Number.isFinite(n)) return null;
    const ms = tsInput.trim().length > 11 ? n : n * 1000;
    const d = new Date(ms);
    return Number.isNaN(d.getTime()) ? null : d;
  }, [tsInput]);

  const diffDays = Math.round((new Date(d2) - new Date(d1)) / 86400000);

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Unix Timestamp Converter</div>
        <div className="canon-pane-body">
          <div className="canon-stat" style={{ border: '1px solid var(--primary)', background: 'var(--primary-soft)' }}>
            <span className="canon-stat-label">Current Unix Epoch (seconds)</span>
            <span className="canon-stat-val" style={{ fontSize: 28 }}>{nowSec}</span>
          </div>
          <div><label className="canon-label">Timestamp (s or ms)</label><input className="canon-input mono" style={{ fontSize: 20 }} value={tsInput} onChange={(e) => setTsInput(e.target.value)} /></div>
          {parsedDate && (
            <div className="canon-stack" style={{ border: '1px solid var(--border)' }}>
              <div className="canon-block"><div className="canon-label">ISO 8601 (UTC)</div><code className="mono">{parsedDate.toISOString()}</code></div>
              <div className="canon-block"><div className="canon-label">Local Time</div><code className="mono">{parsedDate.toString()}</code></div>
            </div>
          )}
        </div>
        <ActionBar copyValue={parsedDate ? parsedDate.toISOString() : ''} copyLabel="Copy ISO" notify={notify} />
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">Date Difference</div>
        <div className="canon-pane-body">
          <div className="canon-grid-2">
            <div><label className="canon-label">Start Date</label><input type="date" className="canon-input mono" value={d1} onChange={(e) => setD1(e.target.value)} /></div>
            <div><label className="canon-label">End Date</label><input type="date" className="canon-input mono" value={d2} onChange={(e) => setD2(e.target.value)} /></div>
          </div>
          <div className="canon-stats">
            <div className="canon-stat"><span className="canon-stat-label">Days</span><span className="canon-stat-val">{Number.isFinite(diffDays) ? diffDays : '—'}</span></div>
            <div className="canon-stat"><span className="canon-stat-label">Weeks</span><span className="canon-stat-val">{Number.isFinite(diffDays) ? (diffDays / 7).toFixed(1) : '—'}</span></div>
            <div className="canon-stat"><span className="canon-stat-label">Hours</span><span className="canon-stat-val">{Number.isFinite(diffDays) ? (diffDays * 24).toLocaleString() : '—'}</span></div>
            <div className="canon-stat"><span className="canon-stat-label">Minutes</span><span className="canon-stat-val">{Number.isFinite(diffDays) ? (diffDays * 1440).toLocaleString() : '—'}</span></div>
          </div>
        </div>
      </div>
    </div>
  );
}

// 4. UNIT CONVERTER
const UNITS = {
  Length: { m: 1, km: 1000, cm: 0.01, mm: 0.001, in: 0.0254, ft: 0.3048, mi: 1609.344 },
  Weight: { kg: 1, g: 0.001, mg: 0.000001, lb: 0.45359237, oz: 0.0283495 },
  Data: { B: 1, KB: 1024, MB: 1048576, GB: 1073741824, TB: 1099511627776 },
  Speed: { 'm/s': 1, 'km/h': 0.277778, mph: 0.44704, knot: 0.514444 },
};

export function UnitConverter({ notify }) {
  const [group, setGroup] = useState('Length');
  const [val, setVal] = useState(1);
  const [from, setFrom] = useState('km');
  const [to, setTo] = useState('mi');
  const [temp, setTemp] = useState(22);

  const map = UNITS[group];
  const keys = Object.keys(map);
  const curFrom = keys.includes(from) ? from : keys[0];
  const curTo = keys.includes(to) ? to : keys[1];
  const result = (val * map[curFrom]) / map[curTo];

  return (
    <div className="canon-workspace is-single">
      <div className="canon-pane">
        <div className="canon-pane-body" style={{ maxWidth: 720 }}>
          <div className="canon-seg">
            {[...Object.keys(UNITS), 'Temp'].map((g) => (
              <button key={g} className={`canon-seg-btn ${group === g ? 'is-active' : ''}`} onClick={() => setGroup(g)}>{g}</button>
            ))}
          </div>
          {group === 'Temp' ? (
            <div className="canon-stats canon-stats-4" style={{ gridTemplateColumns: 'repeat(3, 1fr)', border: '1px solid var(--border)' }}>
              <div className="canon-stat"><span className="canon-stat-label">Celsius (°C)</span><input type="number" className="canon-input mono" value={temp} onChange={(e) => setTemp(Number(e.target.value) || 0)} /></div>
              <div className="canon-stat"><span className="canon-stat-label">Fahrenheit (°F)</span><span className="canon-stat-val">{((temp * 9) / 5 + 32).toFixed(2)}°F</span></div>
              <div className="canon-stat"><span className="canon-stat-label">Kelvin (K)</span><span className="canon-stat-val">{(temp + 273.15).toFixed(2)} K</span></div>
            </div>
          ) : (
            <div className="canon-grid-2">
              <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
                <input type="number" className="canon-input mono" style={{ fontSize: 22 }} value={val} onChange={(e) => setVal(Number(e.target.value) || 0)} />
                <select className="canon-select" value={curFrom} onChange={(e) => setFrom(e.target.value)}>{keys.map((k) => <option key={k}>{k}</option>)}</select>
              </div>
              <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
                <div className="canon-input mono" style={{ fontSize: 22, fontWeight: 700, color: 'var(--primary)' }}>
                  {Number.isFinite(result) ? Number(result.toPrecision(8)) : '—'}
                </div>
                <select className="canon-select" value={curTo} onChange={(e) => setTo(e.target.value)}>{keys.map((k) => <option key={k}>{k}</option>)}</select>
              </div>
            </div>
          )}
        </div>
        {group !== 'Temp' && <ActionBar copyValue={`${Number(result.toPrecision(8))} ${curTo}`} copyLabel="Copy Result" notify={notify} />}
      </div>
    </div>
  );
}

// 5. GRAPH CALCULATOR (Interactive Canvas Plotter)
export function GraphCalculator() {
  const [f1, setF1] = useState('sin(x) * 2');
  const [f2, setF2] = useState('0.2 * x^2 - 2');
  const [range, setRange] = useState(8);
  const canvasRef = useRef(null);

  useEffect(() => {
    const c = canvasRef.current;
    if (!c) return;
    const w = 780, h = 440;
    c.width = w; c.height = h;
    const ctx = c.getContext('2d');
    ctx.fillStyle = '#fcf8ed';
    ctx.fillRect(0, 0, w, h);

    const toPxX = (x) => ((x + range) / (range * 2)) * w;
    const yRange = (range * h) / w;
    const toPxY = (y) => h - ((y + yRange) / (yRange * 2)) * h;

    // Grid
    ctx.strokeStyle = '#ddd8c2';
    ctx.lineWidth = 1;
    for (let x = -Math.ceil(range); x <= Math.ceil(range); x++) {
      ctx.beginPath(); ctx.moveTo(toPxX(x), 0); ctx.lineTo(toPxX(x), h); ctx.stroke();
    }
    for (let y = -Math.ceil(yRange); y <= Math.ceil(yRange); y++) {
      ctx.beginPath(); ctx.moveTo(0, toPxY(y)); ctx.lineTo(w, toPxY(y)); ctx.stroke();
    }

    // Axes
    ctx.strokeStyle = '#14270f';
    ctx.lineWidth = 2;
    ctx.beginPath(); ctx.moveTo(0, toPxY(0)); ctx.lineTo(w, toPxY(0)); ctx.stroke();
    ctx.beginPath(); ctx.moveTo(toPxX(0), 0); ctx.lineTo(toPxX(0), h); ctx.stroke();

    const plot = (expr, color) => {
      if (!expr.trim()) return;
      const safe = expr
        .replace(/\^/g, '**')
        .replace(/\bsin\(/g, 'Math.sin(')
        .replace(/\bcos\(/g, 'Math.cos(')
        .replace(/\btan\(/g, 'Math.tan(')
        .replace(/\bsqrt\(/g, 'Math.sqrt(')
        .replace(/\babs\(/g, 'Math.abs(')
        .replace(/\bexp\(/g, 'Math.exp(')
        .replace(/\blog\(/g, 'Math.log(');
      let fn;
      try {
        // eslint-disable-next-line no-new-func
        fn = new Function('x', `return (${safe});`);
      } catch {
        return;
      }
      ctx.strokeStyle = color;
      ctx.lineWidth = 2.6;
      ctx.beginPath();
      let started = false;
      for (let i = 0; i <= w; i += 2) {
        const x = (i / w) * range * 2 - range;
        let y;
        try { y = fn(x); } catch { started = false; continue; }
        if (!Number.isFinite(y) || Math.abs(y) > yRange * 4) { started = false; continue; }
        const py = toPxY(y);
        if (!started) { ctx.moveTo(i, py); started = true; }
        else ctx.lineTo(i, py);
      }
      ctx.stroke();
    };

    plot(f1, '#1e6626');
    plot(f2, '#b96f08');
  }, [f1, f2, range]);

  return (
    <div className="canon-workspace is-sidebar-split">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Functions</div>
        <div className="canon-pane-body">
          <div><label className="canon-label" style={{ color: '#1e6626' }}>f(x) — Forest Green</label><input className="canon-input mono" value={f1} onChange={(e) => setF1(e.target.value)} /></div>
          <div><label className="canon-label" style={{ color: '#b96f08' }}>g(x) — Amber</label><input className="canon-input mono" value={f2} onChange={(e) => setF2(e.target.value)} /></div>
          <div><div className="canon-label">X Axis Range <span>±{range}</span></div><input type="range" min={2} max={25} value={range} onChange={(e) => setRange(Number(e.target.value))} className="canon-range" /></div>
          <div style={{ fontSize: 13, color: 'var(--muted-fg)' }}>Supports <code>sin(x)</code>, <code>cos(x)</code>, <code>tan(x)</code>, <code>sqrt(x)</code>, <code>abs(x)</code>, <code>x^2</code>.</div>
        </div>
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">Plot Canvas</div>
        <div className="canon-pane-body" style={{ alignItems: 'center', justifyContent: 'center' }}>
          <canvas ref={canvasRef} style={{ maxWidth: '100%', border: '1px solid var(--border-strong)' }} />
        </div>
      </div>
    </div>
  );
}
