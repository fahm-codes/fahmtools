import { useEffect, useMemo, useRef, useState } from 'react';
import QRCode from 'qrcode';
import JsBarcode from 'jsbarcode';
import { Volume2, RefreshCw, Download } from 'lucide-react';
import { ActionBar } from '../components/ToolWidgets';
import { downloadBlob, downloadDataUrl, downloadText } from '../utils/helpers';

// 1. QR GENERATOR (real scannable QR via qrcode)
export function QrGenerator({ notify }) {
  const [text, setText] = useState('https://fahmtools.local');
  const [fg, setFg] = useState('#14270f');
  const [bg, setBg] = useState('#faf5e6');
  const [margin, setMargin] = useState(2);
  const [ecl, setEcl] = useState('M');
  const [size, setSize] = useState(320);
  const [label, setLabel] = useState('');
  const [pngUrl, setPngUrl] = useState('');
  const [svgStr, setSvgStr] = useState('');

  useEffect(() => {
    const val = text.trim() || 'fahmtools';
    QRCode.toDataURL(val, { width: size, margin, color: { dark: fg, light: bg }, errorCorrectionLevel: ecl })
      .then(setPngUrl)
      .catch(() => {});
    QRCode.toString(val, { type: 'svg', margin, color: { dark: fg, light: bg }, errorCorrectionLevel: ecl })
      .then(setSvgStr)
      .catch(() => {});
  }, [text, fg, bg, margin, ecl, size]);

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">QR Content & Style</div>
        <div className="canon-pane-body">
          <div><label className="canon-label">URL, Text, or Wi-Fi payload</label><textarea className="canon-textarea" rows={3} value={text} onChange={(e) => setText(e.target.value)} /></div>
          <div className="canon-grid-2">
            <div><label className="canon-label">Foreground</label><input type="color" value={fg} onChange={(e) => setFg(e.target.value)} style={{ width: '100%', height: 38, padding: 0, border: '1px solid var(--border-strong)' }} /></div>
            <div><label className="canon-label">Background</label><input type="color" value={bg} onChange={(e) => setBg(e.target.value)} style={{ width: '100%', height: 38, padding: 0, border: '1px solid var(--border-strong)' }} /></div>
          </div>
          <div><label className="canon-label">Caption Below QR (optional)</label><input className="canon-input" value={label} onChange={(e) => setLabel(e.target.value)} placeholder="SCAN ME" /></div>
          <div><div className="canon-label">Size <span>{size}px</span></div><input type="range" min={160} max={1024} step={32} value={size} onChange={(e) => setSize(Number(e.target.value))} className="canon-range" /></div>
          <div><div className="canon-label">Quiet Zone Margin <span>{margin}</span></div><input type="range" min={0} max={8} value={margin} onChange={(e) => setMargin(Number(e.target.value))} className="canon-range" /></div>
          <div>
            <div className="canon-label" style={{ marginBottom: 4 }}>Error Correction</div>
            <div className="canon-seg">
              {['L', 'M', 'Q', 'H'].map((e) => (
                <button key={e} className={`canon-seg-btn ${ecl === e ? 'is-active' : ''}`} onClick={() => setEcl(e)}>{e}</button>
              ))}
            </div>
          </div>
          <button className="canon-btn" onClick={() => downloadBlob(new Blob([svgStr], { type: 'image/svg+xml' }), 'fahmtools-qr.svg')}>
            <Download size={14} /> Download Vector SVG
          </button>
        </div>
      </div>

      <div className="canon-pane">
        <div className="canon-pane-head">Live QR Code</div>
        <div className="canon-checker" style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', padding: 28, gap: 10 }}>
          {pngUrl && (
            <div style={{ background: bg, border: `2px solid ${fg}`, padding: 12, textAlign: 'center' }}>
              <img src={pngUrl} alt="QR code" style={{ width: Math.min(340, size), display: 'block' }} />
              {label && <div style={{ color: fg, fontWeight: 700, letterSpacing: '0.12em', fontSize: 14, marginTop: 6, textTransform: 'uppercase' }}>{label}</div>}
            </div>
          )}
        </div>
        <ActionBar
          disabled={!pngUrl}
          downloadLabel="Download PNG"
          onDownload={() => downloadDataUrl(pngUrl, 'fahmtools-qr.png')}
          copyValue={svgStr}
          copyLabel="Copy SVG"
          notify={notify}
        />
      </div>
    </div>
  );
}

// 2. BARCODE GENERATOR (JsBarcode)
export function BarcodeGenerator({ notify }) {
  const [val, setVal] = useState('FAHMTOOLS-2026');
  const [fmt, setFmt] = useState('CODE128');
  const [fg, setFg] = useState('#14270f');
  const [bg, setBg] = useState('#faf5e6');
  const [err, setErr] = useState('');
  const svgRef = useRef(null);

  useEffect(() => {
    if (!svgRef.current) return;
    try {
      JsBarcode(svgRef.current, val || '0000', { format: fmt, lineColor: fg, background: bg, width: 2.2, height: 84, displayValue: true });
      setErr('');
    } catch (e) {
      setErr(`Invalid value for ${fmt}: ${e.message || 'check digits/format'}`);
    }
  }, [val, fmt, fg, bg]);

  const getSvg = () => svgRef.current?.outerHTML || '';

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Barcode Options</div>
        <div className="canon-pane-body">
          <div><label className="canon-label">Value</label><input className="canon-input mono" value={val} onChange={(e) => setVal(e.target.value)} /></div>
          <div>
            <label className="canon-label">Format</label>
            <select className="canon-select" value={fmt} onChange={(e) => setFmt(e.target.value)}>
              {['CODE128', 'CODE39', 'EAN13', 'UPC', 'ITF14', 'codabar'].map((f) => <option key={f} value={f}>{f}</option>)}
            </select>
          </div>
          <div className="canon-grid-2">
            <div><label className="canon-label">Bars</label><input type="color" value={fg} onChange={(e) => setFg(e.target.value)} style={{ width: '100%', height: 38, padding: 0, border: '1px solid var(--border-strong)' }} /></div>
            <div><label className="canon-label">Background</label><input type="color" value={bg} onChange={(e) => setBg(e.target.value)} style={{ width: '100%', height: 38, padding: 0, border: '1px solid var(--border-strong)' }} /></div>
          </div>
          {err && <div className="canon-badge is-err" style={{ textTransform: 'none' }}>{err}</div>}
        </div>
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">Preview</div>
        <div className="canon-checker" style={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 24 }}>
          <svg ref={svgRef} style={{ maxWidth: '100%', border: '1px solid var(--border-strong)' }} />
        </div>
        <ActionBar copyValue={getSvg()} copyLabel="Copy SVG" onDownload={() => downloadBlob(new Blob([getSvg()], { type: 'image/svg+xml' }), `barcode-${fmt}.svg`)} notify={notify} />
      </div>
    </div>
  );
}

// 3. ENCODING TOOLS (Base64, URL, HTML, Hex, SHA hashes)
export function EncodingTools({ notify }) {
  const [input, setInput] = useState('Hello, fahmtools!');
  const [mode, setMode] = useState('b64enc');
  const [hashes, setHashes] = useState({});

  useEffect(() => {
    const enc = new TextEncoder().encode(input);
    Promise.all(['SHA-1', 'SHA-256', 'SHA-512'].map(async (alg) => {
      const h = await crypto.subtle.digest(alg, enc);
      return [alg, Array.from(new Uint8Array(h)).map((b) => b.toString(16).padStart(2, '0')).join('')];
    })).then((entries) => setHashes(Object.fromEntries(entries)));
  }, [input]);

  const output = useMemo(() => {
    try {
      if (mode === 'b64enc') return btoa(unescape(encodeURIComponent(input)));
      if (mode === 'b64dec') return decodeURIComponent(escape(atob(input.trim())));
      if (mode === 'urlenc') return encodeURIComponent(input);
      if (mode === 'urldec') return decodeURIComponent(input);
      if (mode === 'hex') return Array.from(new TextEncoder().encode(input)).map((b) => b.toString(16).padStart(2, '0')).join(' ');
      if (mode === 'bin') return Array.from(new TextEncoder().encode(input)).map((b) => b.toString(2).padStart(8, '0')).join(' ');
      return input;
    } catch (e) {
      return `Error: ${e.message}`;
    }
  }, [input, mode]);

  return (
    <div className="canon-workspace">
      <div className="canon-pane">
        <div className="canon-pane-head">Input Text</div>
        <div className="canon-pane-body">
          <div className="canon-seg" style={{ flexWrap: 'wrap' }}>
            {[['b64enc', 'B64 Enc'], ['b64dec', 'B64 Dec'], ['urlenc', 'URL Enc'], ['urldec', 'URL Dec'], ['hex', 'Hex'], ['bin', 'Binary']].map(([id, label]) => (
              <button key={id} className={`canon-seg-btn ${mode === id ? 'is-active' : ''}`} onClick={() => setMode(id)}>{label}</button>
            ))}
          </div>
          <textarea className="canon-textarea is-dashed" rows={8} value={input} onChange={(e) => setInput(e.target.value)} />
        </div>
      </div>
      <div className="canon-pane canon-pane-card">
        <div className="canon-stack" style={{ flex: 1 }}>
          <div className="canon-block">
            <div className="canon-label">Encoded / Decoded Result</div>
            <pre className="canon-codebox" style={{ whiteSpace: 'pre-wrap', wordBreak: 'break-all' }}>{output}</pre>
          </div>
          {['SHA-256', 'SHA-1', 'SHA-512'].map((alg) => (
            <div key={alg} className="canon-block" style={{ padding: '10px 14px' }}>
              <div className="canon-label">{alg}</div>
              <code className="mono" style={{ fontSize: 11, wordBreak: 'break-all' }}>{hashes[alg] || '...'}</code>
            </div>
          ))}
        </div>
        <ActionBar copyValue={output} copyLabel="Copy Result" notify={notify} />
      </div>
    </div>
  );
}

// 4. MORSE CODE (with Web Audio playback!)
const MORSE_MAP = {
  A: '.-', B: '-...', C: '-.-.', D: '-..', E: '.', F: '..-.', G: '--.', H: '....', I: '..', J: '.---',
  K: '-.-', L: '.-..', M: '--', N: '-.', O: '---', P: '.--.', Q: '--.-', R: '.-.', S: '...', T: '-',
  U: '..-', V: '...-', W: '.--', X: '-..-', Y: '-.--', Z: '--..',
  0: '-----', 1: '.----', 2: '..---', 3: '...--', 4: '....-', 5: '.....', 6: '-....', 7: '--...', 8: '---..', 9: '----.',
  ' ': '/',
};
const MORSE_REV = Object.fromEntries(Object.entries(MORSE_MAP).map(([k, v]) => [v, k]));

export function MorseCode({ notify }) {
  const [text, setText] = useState('HELLO FAHM');
  const [wpm, setWpm] = useState(18);
  const morse = text.toUpperCase().split('').map((c) => MORSE_MAP[c] || '').filter(Boolean).join(' ');

  const play = () => {
    const AudioCtx = window.AudioContext || window.webkitAudioContext;
    if (!AudioCtx) return;
    const ctx = new AudioCtx();
    const unit = 1.2 / wpm;
    let t = ctx.currentTime + 0.05;
    for (const ch of morse) {
      if (ch === '.' || ch === '-') {
        const osc = ctx.createOscillator();
        const gain = ctx.createGain();
        osc.frequency.value = 640;
        gain.gain.value = 0.14;
        osc.connect(gain).connect(ctx.destination);
        const dur = ch === '.' ? unit : unit * 3;
        osc.start(t);
        osc.stop(t + dur);
        t += dur + unit;
      } else if (ch === ' ') {
        t += unit * 2;
      } else if (ch === '/') {
        t += unit * 5;
      }
    }
    notify?.('Playing Morse audio...');
  };

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Plain Text</div>
        <div className="canon-pane-body">
          <textarea className="canon-textarea" rows={5} value={text} onChange={(e) => setText(e.target.value)} />
          <div>
            <div className="canon-label">Speed <span>{wpm} WPM</span></div>
            <input type="range" min={8} max={35} value={wpm} onChange={(e) => setWpm(Number(e.target.value))} className="canon-range" />
          </div>
          <button className="canon-btn canon-btn-primary" onClick={play}><Volume2 size={15} /> Play Audio</button>
        </div>
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">Morse Output (editable to decode)</div>
        <div className="canon-pane-body">
          <textarea
            className="canon-textarea is-dashed"
            style={{ fontSize: 22, letterSpacing: '0.1em' }}
            rows={5}
            value={morse}
            onChange={(e) => {
              const dec = e.target.value.trim().split(/\s+/).map((tok) => (tok === '/' ? ' ' : MORSE_REV[tok] || '')).join('');
              setText(dec);
            }}
          />
        </div>
        <ActionBar copyValue={morse} copyLabel="Copy Morse" notify={notify} />
      </div>
    </div>
  );
}

// 5. NATO PHONETIC
const NATO = {
  A: 'Alfa', B: 'Bravo', C: 'Charlie', D: 'Delta', E: 'Echo', F: 'Foxtrot', G: 'Golf', H: 'Hotel', I: 'India',
  J: 'Juliett', K: 'Kilo', L: 'Lima', M: 'Mike', N: 'November', O: 'Oscar', P: 'Papa', Q: 'Quebec', R: 'Romeo',
  S: 'Sierra', T: 'Tango', U: 'Uniform', V: 'Victor', W: 'Whiskey', X: 'X-ray', Y: 'Yankee', Z: 'Zulu',
  0: 'Zero', 1: 'One', 2: 'Two', 3: 'Three', 4: 'Four', 5: 'Five', 6: 'Six', 7: 'Seven', 8: 'Eight', 9: 'Niner',
};

export function NatoPhonetic({ notify }) {
  const [text, setText] = useState('FAHM 2026');
  const words = text.toUpperCase().split('').map((c) => (c === ' ' ? '—' : NATO[c] || c));
  const out = words.join(' ');

  return (
    <div className="canon-workspace is-single">
      <div className="canon-pane">
        <div className="canon-pane-body">
          <input className="canon-input" style={{ fontSize: 22, fontWeight: 700 }} value={text} onChange={(e) => setText(e.target.value)} placeholder="Type letters or digits..." />
          <div className="canon-row" style={{ gap: 8 }}>
            {words.map((w, i) => (
              <span key={i} className="canon-badge" style={{ fontSize: 15, padding: '8px 12px', textTransform: 'none' }}>{w}</span>
            ))}
          </div>
        </div>
        <ActionBar copyValue={out} copyLabel="Copy Call Signs" notify={notify} />
      </div>
    </div>
  );
}

// 6. PASSWORD GENERATOR
const WORDS = ['amber', 'atlas', 'birch', 'cedar', 'creek', 'delta', 'ember', 'flora', 'forge', 'grain', 'grove', 'harbor', 'index', 'linen', 'maple', 'moss', 'notebook', 'ochre', 'olive', 'paper', 'petal', 'pine', 'press', 'quill', 'ridge', 'river', 'sage', 'slate', 'spark', 'stamp', 'stone', 'table', 'timber', 'valley', 'willow'];

export function PasswordGenerator({ notify }) {
  const [mode, setMode] = useState('chars');
  const [len, setLen] = useState(20);
  const [wordCount, setWordCount] = useState(5);
  const [opts, setOpts] = useState({ upper: true, lower: true, num: true, sym: true });
  const [seed, setSeed] = useState(0);

  const pw = useMemo(() => {
    void seed;
    const rand = (max) => {
      const a = new Uint32Array(1);
      crypto.getRandomValues(a);
      return a[0] % max;
    };
    if (mode === 'words') {
      return Array.from({ length: wordCount }, () => WORDS[rand(WORDS.length)]).join('-');
    }
    let pool = '';
    if (opts.lower) pool += 'abcdefghijkmnpqrstuvwxyz';
    if (opts.upper) pool += 'ABCDEFGHJKLMNPQRSTUVWXYZ';
    if (opts.num) pool += '23456789';
    if (opts.sym) pool += '!@#$%&*?-_=+';
    if (!pool) pool = 'abcdefghijklmnopqrstuvwxyz';
    return Array.from({ length: len }, () => pool[rand(pool.length)]).join('');
  }, [mode, len, wordCount, opts, seed]);

  const entropy = mode === 'words'
    ? Math.round(wordCount * Math.log2(WORDS.length))
    : Math.round(len * Math.log2((opts.lower ? 24 : 0) + (opts.upper ? 24 : 0) + (opts.num ? 8 : 0) + (opts.sym ? 12 : 0) || 24));

  return (
    <div className="canon-workspace is-single">
      <div className="canon-pane">
        <div className="canon-pane-body" style={{ maxWidth: 720 }}>
          <div style={{ padding: 20, border: '2px solid var(--primary)', background: 'var(--card)', display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 12 }}>
            <code className="mono" style={{ fontSize: 22, fontWeight: 700, wordBreak: 'break-all' }}>{pw}</code>
            <button className="canon-btn canon-btn-primary" onClick={() => setSeed((s) => s + 1)}><RefreshCw size={15} /></button>
          </div>
          <div className="canon-row">
            <span className={`canon-badge ${entropy >= 75 ? 'is-ok' : entropy >= 50 ? 'is-warn' : 'is-err'}`}>
              {entropy >= 75 ? 'Strong' : entropy >= 50 ? 'Good' : 'Weak'} · ~{entropy} bits entropy
            </span>
          </div>
          <div className="canon-seg" style={{ maxWidth: 320 }}>
            <button className={`canon-seg-btn ${mode === 'chars' ? 'is-active' : ''}`} onClick={() => setMode('chars')}>Random Password</button>
            <button className={`canon-seg-btn ${mode === 'words' ? 'is-active' : ''}`} onClick={() => setMode('words')}>Passphrase</button>
          </div>
          {mode === 'chars' ? (
            <>
              <div><div className="canon-label">Length <span>{len}</span></div><input type="range" min={8} max={64} value={len} onChange={(e) => setLen(Number(e.target.value))} className="canon-range" /></div>
              <div className="canon-row">
                {[['upper', 'A–Z'], ['lower', 'a–z'], ['num', '0–9'], ['sym', 'Symbols']].map(([k, label]) => (
                  <label key={k} className="canon-row" style={{ gap: 6, cursor: 'pointer' }}>
                    <input type="checkbox" checked={opts[k]} onChange={(e) => setOpts((o) => ({ ...o, [k]: e.target.checked }))} /> {label}
                  </label>
                ))}
              </div>
            </>
          ) : (
            <div><div className="canon-label">Words <span>{wordCount}</span></div><input type="range" min={3} max={10} value={wordCount} onChange={(e) => setWordCount(Number(e.target.value))} className="canon-range" /></div>
          )}
        </div>
        <ActionBar copyValue={pw} copyLabel="Copy Password" notify={notify} />
      </div>
    </div>
  );
}

// 7. JWT DECODER
const SAMPLE_JWT = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJmYWhtLTAxIiwibmFtZSI6ImZhaG10b29scyB1c2VyIiwibG9jYWxPbmx5Ijp0cnVlLCJpYXQiOjE3NjAwMDAwMDAsImV4cCI6MTkyMDAwMDAwMH0.signature-placeholder';

export function JwtDecoder({ handoffText, notify }) {
  const [token, setToken] = useState(handoffText?.includes('.') ? handoffText : SAMPLE_JWT);
  const decoded = useMemo(() => {
    try {
      const parts = token.trim().split('.');
      if (parts.length < 2) return { error: 'JWT must have 3 dot-separated parts' };
      const dec = (s) => JSON.parse(atob(s.replace(/-/g, '+').replace(/_/g, '/')));
      return { header: dec(parts[0]), payload: dec(parts[1]), sig: parts[2] || '' };
    } catch (e) {
      return { error: `Invalid JWT: ${e.message}` };
    }
  }, [token]);

  return (
    <div className="canon-workspace">
      <div className="canon-pane">
        <div className="canon-pane-head">JWT Token (decoded 100% locally)</div>
        <div className="canon-pane-body">
          <textarea className="canon-textarea is-dashed" style={{ flex: 1, minHeight: 280 }} value={token} onChange={(e) => setToken(e.target.value)} />
        </div>
      </div>
      <div className="canon-pane canon-pane-card">
        <div className="canon-stack" style={{ flex: 1 }}>
          {decoded.error ? (
            <div className="canon-block" style={{ color: 'var(--destructive)' }}>{decoded.error}</div>
          ) : (
            <>
              <div className="canon-block">
                <div className="canon-label">Header</div>
                <pre className="canon-codebox">{JSON.stringify(decoded.header, null, 2)}</pre>
              </div>
              <div className="canon-block" style={{ flex: 1 }}>
                <div className="canon-label">
                  Payload Claims
                  {decoded.payload.exp && (
                    <span className={`canon-badge ${decoded.payload.exp * 1000 > Date.now() ? 'is-ok' : 'is-err'}`}>
                      {decoded.payload.exp * 1000 > Date.now() ? 'Active' : 'Expired'}
                    </span>
                  )}
                </div>
                <pre className="canon-codebox">{JSON.stringify(decoded.payload, null, 2)}</pre>
              </div>
            </>
          )}
        </div>
        <ActionBar disabled={!!decoded.error} copyValue={decoded.payload ? JSON.stringify(decoded.payload, null, 2) : ''} copyLabel="Copy Payload" notify={notify} />
      </div>
    </div>
  );
}

// 8. BRAILLE CONVERTER
const BRAILLE = {
  a:'⠁',b:'⠃',c:'⠉',d:'⠙',e:'⠑',f:'⠋',g:'⠛',h:'⠓',i:'⠊',j:'⠚',k:'⠅',l:'⠇',m:'⠍',
  n:'⠝',o:'⠕',p:'⠏',q:'⠟',r:'⠗',s:'⠎',t:'⠞',u:'⠥',v:'⠧',w:'⠺',x:'⠭',y:'⠽',z:'⠵',
  ' ':' ','0':'⠴','1':'⠂','2':'⠆','3':'⠒','4':'⠲','5':'⠢','6':'⠖','7':'⠶','8':'⠦','9':'⠔',
};

export function BrailleConverter({ notify }) {
  const [text, setText] = useState('fahmtools');
  const out = text.toLowerCase().split('').map((c) => BRAILLE[c] ?? c).join('');
  return (
    <div className="canon-workspace is-single">
      <div className="canon-pane">
        <div className="canon-pane-body">
          <input className="canon-input" style={{ fontSize: 20 }} value={text} onChange={(e) => setText(e.target.value)} />
          <div style={{ padding: 28, border: '1px dashed var(--border-strong)', background: 'var(--card)', fontSize: 48, letterSpacing: '0.12em', minHeight: 140 }}>
            {out}
          </div>
        </div>
        <ActionBar copyValue={out} copyLabel="Copy Braille" notify={notify} />
      </div>
    </div>
  );
}

// 9. CIPHER DECODER (Caesar + Brute Force + ROT13 + Atbash)
function caesarShift(str, shift) {
  return str.replace(/[a-zA-Z]/g, (ch) => {
    const base = ch <= 'Z' ? 65 : 97;
    return String.fromCharCode(((ch.charCodeAt(0) - base + shift + 26) % 26) + base);
  });
}

export function CipherDecoder({ notify }) {
  const [input, setInput] = useState('Ybuvt qh sbuvgbbyf!');
  const [shift, setShift] = useState(13);
  const [mode, setMode] = useState('caesar');

  const out = mode === 'caesar'
    ? caesarShift(input, shift)
    : input.replace(/[a-zA-Z]/g, (ch) => {
        const base = ch <= 'Z' ? 65 : 97;
        return String.fromCharCode(base + (25 - (ch.charCodeAt(0) - base)));
      });

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Cipher Input</div>
        <div className="canon-pane-body">
          <div className="canon-seg">
            <button className={`canon-seg-btn ${mode === 'caesar' ? 'is-active' : ''}`} onClick={() => setMode('caesar')}>Caesar / ROT</button>
            <button className={`canon-seg-btn ${mode === 'atbash' ? 'is-active' : ''}`} onClick={() => setMode('atbash')}>Atbash Mirror</button>
          </div>
          <textarea className="canon-textarea is-dashed" rows={4} value={input} onChange={(e) => setInput(e.target.value)} />
          {mode === 'caesar' && (
            <div><div className="canon-label">Shift <span>+{shift}</span></div><input type="range" min={0} max={25} value={shift} onChange={(e) => setShift(Number(e.target.value))} className="canon-range" /></div>
          )}
          <div className="canon-block" style={{ border: '1px solid var(--primary)', background: 'var(--bg)' }}>
            <div className="canon-label">Result</div>
            <div className="mono" style={{ fontSize: 18, fontWeight: 700 }}>{out}</div>
          </div>
        </div>
        <ActionBar copyValue={out} copyLabel="Copy Result" onDownload={() => downloadText(out, 'cipher-output.txt')} notify={notify} />
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">Caesar Brute Force (All 26 Shifts)</div>
        <div style={{ maxHeight: 480, overflowY: 'auto' }}>
          <div className="canon-stack">
            {Array.from({ length: 26 }, (_, s) => (
              <button
                key={s}
                className="canon-block"
                style={{ padding: '6px 12px', flexDirection: 'row', gap: 10, alignItems: 'center', textAlign: 'left', background: s === shift && mode === 'caesar' ? 'var(--primary-soft)' : 'var(--card)' }}
                onClick={() => { setMode('caesar'); setShift(s); }}
              >
                <span className="canon-badge">+{s}</span>
                <span className="mono" style={{ fontSize: 13 }}>{caesarShift(input, s)}</span>
              </button>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}
