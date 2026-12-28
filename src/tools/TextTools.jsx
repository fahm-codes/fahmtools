import { useMemo, useState } from 'react';
import { marked } from 'marked';
import { ActionBar } from '../components/ToolWidgets';
import { downloadText } from '../utils/helpers';

// 1. WORD COUNTER
export function WordCounter() {
  const [text, setText] = useState(
    'fahmtools is a collection of small, low-stakes, local-first tools that run right inside your browser tab.\n\nNo logins, no paywalls, no tracking — just crisp utilities built for curious hands.'
  );

  const stats = useMemo(() => {
    const words = text.trim() ? text.trim().split(/\s+/) : [];
    const chars = text.length;
    const charsNoSpace = text.replace(/\s/g, '').length;
    const sentences = text.split(/[.!?]+/).filter((s) => s.trim().length > 0).length;
    const paragraphs = text.split(/\n\s*\n/).filter((p) => p.trim().length > 0).length;
    const readMin = Math.max(0, Math.ceil(words.length / 220));
    const speakMin = Math.max(0, Math.ceil(words.length / 130));
    const freq = {};
    for (const w of words) {
      const clean = w.toLowerCase().replace(/[^a-z0-9]/g, '');
      if (clean.length > 2) freq[clean] = (freq[clean] || 0) + 1;
    }
    const top = Object.entries(freq).sort((a, b) => b[1] - a[1]).slice(0, 8);
    return { words: words.length, chars, charsNoSpace, sentences, paragraphs, readMin, speakMin, top };
  }, [text]);

  return (
    <div className="canon-workspace">
      <div className="canon-pane">
        <div className="canon-pane-head">Text Input</div>
        <div className="canon-pane-body">
          <textarea className="canon-textarea" style={{ flex: 1, minHeight: 380, fontSize: 17 }} value={text} onChange={(e) => setText(e.target.value)} placeholder="Type or paste text..." />
        </div>
      </div>
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Statistics</div>
        <div className="canon-stats">
          <div className="canon-stat"><span className="canon-stat-label">Words</span><span className="canon-stat-val">{stats.words}</span></div>
          <div className="canon-stat"><span className="canon-stat-label">Characters</span><span className="canon-stat-val">{stats.chars}</span></div>
          <div className="canon-stat"><span className="canon-stat-label">No Spaces</span><span className="canon-stat-val">{stats.charsNoSpace}</span></div>
          <div className="canon-stat"><span className="canon-stat-label">Sentences</span><span className="canon-stat-val">{stats.sentences}</span></div>
          <div className="canon-stat"><span className="canon-stat-label">Paragraphs</span><span className="canon-stat-val">{stats.paragraphs}</span></div>
          <div className="canon-stat"><span className="canon-stat-label">Read / Speak</span><span className="canon-stat-val">{stats.readMin}m / {stats.speakMin}m</span></div>
        </div>
        <div className="canon-block" style={{ flex: 1 }}>
          <div className="canon-label">Top Keywords</div>
          {stats.top.length === 0 ? (
            <span style={{ color: 'var(--muted-fg)' }}>Start typing to see word frequency.</span>
          ) : (
            <div className="canon-row">
              {stats.top.map(([word, count]) => (
                <span key={word} className="canon-badge" style={{ padding: '4px 8px' }}>
                  {word} · {count}
                </span>
              ))}
            </div>
          )}
        </div>
      </div>
    </div>
  );
}

// 2. TEXT DIFF (LCS Line Diff)
function computeDiff(aText, bText) {
  const a = aText.split('\n');
  const b = bText.split('\n');
  const n = a.length, m = b.length;
  const dp = Array.from({ length: n + 1 }, () => new Array(m + 1).fill(0));
  for (let i = n - 1; i >= 0; i--) {
    for (let j = m - 1; j >= 0; j--) {
      dp[i][j] = a[i] === b[j] ? 1 + dp[i + 1][j + 1] : Math.max(dp[i + 1][j], dp[i][j + 1]);
    }
  }
  const out = [];
  let i = 0, j = 0;
  while (i < n && j < m) {
    if (a[i] === b[j]) { out.push({ type: 'eq', line: a[i] }); i++; j++; }
    else if (dp[i + 1][j] >= dp[i][j + 1]) { out.push({ type: 'del', line: a[i++] }); }
    else { out.push({ type: 'add', line: b[j++] }); }
  }
  while (i < n) out.push({ type: 'del', line: a[i++] });
  while (j < m) out.push({ type: 'add', line: b[j++] });
  return out;
}

export function TextDiff({ notify }) {
  const [left, setLeft] = useState('name: delphitools\ntheme: forest\nlogins: false\nversion: 2.5');
  const [right, setRight] = useState('name: fahmtools\ntheme: forest\nlogins: false\nlocalOnly: true\nversion: 1.0');
  const diff = useMemo(() => computeDiff(left, right), [left, right]);
  const added = diff.filter((d) => d.type === 'add').length;
  const removed = diff.filter((d) => d.type === 'del').length;

  return (
    <div className="canon-workspace is-single">
      <div className="canon-pane">
        <div className="canon-pane-body">
          <div className="canon-grid-2">
            <div><label className="canon-label">Original</label><textarea className="canon-textarea is-dashed" rows={7} value={left} onChange={(e) => setLeft(e.target.value)} /></div>
            <div><label className="canon-label">Modified</label><textarea className="canon-textarea is-dashed" rows={7} value={right} onChange={(e) => setRight(e.target.value)} /></div>
          </div>
          <div className="canon-row">
            <span className="canon-badge is-ok">+{added} added</span>
            <span className="canon-badge is-err">-{removed} removed</span>
          </div>
          <div style={{ border: '1px solid var(--border-strong)', background: 'var(--card)', fontFamily: 'var(--font-active-mono)', fontSize: 13 }}>
            {diff.map((d, i) => (
              <div
                key={i}
                style={{
                  padding: '3px 12px',
                  background: d.type === 'add' ? 'rgba(52, 199, 89, 0.16)' : d.type === 'del' ? 'rgba(204, 39, 46, 0.14)' : 'transparent',
                  color: d.type === 'add' ? 'var(--success)' : d.type === 'del' ? 'var(--destructive)' : 'var(--fg)',
                  whiteSpace: 'pre-wrap',
                }}
              >
                {d.type === 'add' ? '+ ' : d.type === 'del' ? '- ' : '  '}{d.line}
              </div>
            ))}
          </div>
        </div>
        <ActionBar copyValue={diff.map((d) => `${d.type === 'add' ? '+' : d.type === 'del' ? '-' : ' '} ${d.line}`).join('\n')} copyLabel="Copy Unified Diff" notify={notify} />
      </div>
    </div>
  );
}

// 3. MARKDOWN EDITOR
export function MarkdownEditor({ notify }) {
  const [md, setMd] = useState(
    `# Hello, fahmtools\n\nA calm, **distraction-free** Markdown writer running strictly in your browser.\n\n- Zero sign-ups\n- Instant live preview\n- Export as \`.md\` or \`.html\`\n\n> Long live the handmade web.\n\n\`\`\`js\nconsole.log("100% local");\n\`\`\``
  );
  const html = useMemo(() => marked.parse(md), [md]);

  return (
    <div className="canon-workspace">
      <div className="canon-pane">
        <div className="canon-pane-head">Markdown Source</div>
        <div className="canon-pane-body">
          <textarea className="canon-textarea is-dashed" style={{ flex: 1, minHeight: 460 }} value={md} onChange={(e) => setMd(e.target.value)} />
        </div>
        <ActionBar copyValue={md} copyLabel="Copy MD" onDownload={() => downloadText(md, 'note.md', 'text/markdown')} notify={notify} />
      </div>
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Live Preview</div>
        <div
          className="canon-pane-body"
          style={{ flex: 1, lineHeight: 1.6 }}
          dangerouslySetInnerHTML={{ __html: html }}
        />
        <ActionBar copyValue={html} copyLabel="Copy HTML" onDownload={() => downloadText(html, 'note.html', 'text/html')} notify={notify} />
      </div>
    </div>
  );
}

// 4. PX TO REM
export function PxToRem({ notify }) {
  const [base, setBase] = useState(16);
  const [px, setPx] = useState(24);
  const rem = px / base;
  const pt = px * 0.75;
  const presets = [10, 12, 13, 14, 15, 16, 18, 20, 24, 28, 32, 36, 48, 64];

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Converter</div>
        <div className="canon-pane-body">
          <div className="canon-grid-2">
            <div><label className="canon-label">Pixels (px)</label><input type="number" className="canon-input mono" style={{ fontSize: 22 }} value={px} onChange={(e) => setPx(Number(e.target.value) || 0)} /></div>
            <div><label className="canon-label">Base Font Size (px)</label><input type="number" className="canon-input mono" style={{ fontSize: 22 }} value={base} onChange={(e) => setBase(Math.max(1, Number(e.target.value) || 16))} /></div>
          </div>
          <div className="canon-stats">
            <div className="canon-stat"><span className="canon-stat-label">REM / EM</span><span className="canon-stat-val">{Number(rem.toFixed(4))}rem</span></div>
            <div className="canon-stat"><span className="canon-stat-label">Points (pt)</span><span className="canon-stat-val">{Number(pt.toFixed(2))}pt</span></div>
          </div>
        </div>
        <ActionBar copyValue={`${Number(rem.toFixed(4))}rem`} copyLabel="Copy REM" notify={notify} />
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">Quick Scale Table (base {base}px)</div>
        <div className="ft-grid ft-grid-2">
          {presets.map((p) => (
            <button
              key={p}
              style={{ background: 'var(--card)', padding: '10px 14px', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}
              onClick={() => setPx(p)}
            >
              <span className="mono" style={{ fontWeight: 700 }}>{p}px</span>
              <span className="mono" style={{ color: 'var(--primary)' }}>{Number((p / base).toFixed(4))}rem</span>
            </button>
          ))}
        </div>
      </div>
    </div>
  );
}

// 5. LINE HEIGHT CALCULATOR
export function LineHeightCalc({ notify }) {
  const [fontSize, setFontSize] = useState(17);
  const [ratio, setRatio] = useState(1.55);
  const [measure, setMeasure] = useState(64);
  const pxLine = Math.round(fontSize * ratio);
  const css = `font-size: ${fontSize}px;\nline-height: ${ratio};\nmax-width: ${measure}ch;`;

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Typography Controls</div>
        <div className="canon-pane-body">
          <div><div className="canon-label">Font Size <span>{fontSize}px</span></div><input type="range" min={12} max={42} value={fontSize} onChange={(e) => setFontSize(Number(e.target.value))} className="canon-range" /></div>
          <div><div className="canon-label">Line Height Ratio <span>{ratio} ({pxLine}px)</span></div><input type="range" min={1.0} max={2.2} step={0.05} value={ratio} onChange={(e) => setRatio(Number(e.target.value))} className="canon-range" /></div>
          <div><div className="canon-label">Measure (chars/line) <span>{measure}ch</span></div><input type="range" min={35} max={90} value={measure} onChange={(e) => setMeasure(Number(e.target.value))} className="canon-range" /></div>
          <pre className="canon-codebox">{css}</pre>
        </div>
        <ActionBar copyValue={css} copyLabel="Copy CSS" notify={notify} />
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">Reading Specimen</div>
        <div className="canon-pane-body">
          <p style={{ fontSize, lineHeight: ratio, maxWidth: `${measure}ch`, margin: 0 }}>
            Good typography feels effortless. When the vertical rhythm and horizontal measure align with how the eye travels across paper or screen, dense technical writing turns calm and inviting. Adjust the sliders to find a ratio suited to your font weight and reading distance.
          </p>
        </div>
      </div>
    </div>
  );
}

// 6. TEXT SCRATCHPAD
export function TextScratchpad({ notify }) {
  const [text, setText] = useState('Banana\nApple\nCherry\nApple\nHello   World');
  const apply = (fn) => setText((t) => fn(t));
  const ops = [
    ['UPPERCASE', (t) => t.toUpperCase()],
    ['lowercase', (t) => t.toLowerCase()],
    ['Title Case', (t) => t.replace(/\b\w/g, (c) => c.toUpperCase())],
    ['slugify-text', (t) => t.toLowerCase().trim().replace(/[^a-z0-9\s-]/g, '').replace(/\s+/g, '-')],
    ['Trim Lines', (t) => t.split('\n').map((l) => l.trim()).join('\n')],
    ['Sort A–Z', (t) => t.split('\n').sort((a, b) => a.localeCompare(b)).join('\n')],
    ['Deduplicate', (t) => Array.from(new Set(t.split('\n'))).join('\n')],
    ['Remove Blank', (t) => t.split('\n').filter((l) => l.trim()).join('\n')],
    ['Reverse Lines', (t) => t.split('\n').reverse().join('\n')],
    ['Escape JSON', (t) => JSON.stringify(t)],
  ];

  return (
    <div className="canon-workspace is-single">
      <div className="canon-pane">
        <div className="canon-pane-body">
          <div className="canon-row">
            {ops.map(([label, fn]) => (
              <button key={label} className="canon-btn canon-btn-sm" onClick={() => apply(fn)}>{label}</button>
            ))}
          </div>
          <textarea className="canon-textarea is-dashed" style={{ minHeight: 360 }} value={text} onChange={(e) => setText(e.target.value)} />
        </div>
        <ActionBar copyValue={text} onDownload={() => downloadText(text, 'scratchpad.txt')} notify={notify} />
      </div>
    </div>
  );
}

// 7. LARGE TYPE
export function LargeType() {
  const [text, setText] = useState('HELLO!');
  const [size, setSize] = useState(140);
  const [fg, setFg] = useState('#14270f');
  const [bg, setBg] = useState('#faf5e6');

  return (
    <div className="canon-workspace is-single">
      <div className="canon-pane">
        <div className="canon-pane-head">
          <div className="canon-row" style={{ flex: 1 }}>
            <input className="canon-input" style={{ maxWidth: 320 }} value={text} onChange={(e) => setText(e.target.value)} placeholder="Type something big..." />
            <input type="range" min={40} max={280} value={size} onChange={(e) => setSize(Number(e.target.value))} className="canon-range" style={{ width: 160 }} />
            <input type="color" value={fg} onChange={(e) => setFg(e.target.value)} style={{ width: 34, height: 30, border: '1px solid var(--border-strong)', padding: 0 }} title="Text colour" />
            <input type="color" value={bg} onChange={(e) => setBg(e.target.value)} style={{ width: 34, height: 30, border: '1px solid var(--border-strong)', padding: 0 }} title="Background colour" />
          </div>
        </div>
        <div
          style={{
            flex: 1,
            minHeight: 420,
            background: bg,
            color: fg,
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            padding: 32,
            textAlign: 'center',
            fontSize: size,
            fontWeight: 700,
            fontStyle: 'italic',
            lineHeight: 1.02,
            wordBreak: 'break-word',
          }}
        >
          {text || ' '}
        </div>
      </div>
    </div>
  );
}
