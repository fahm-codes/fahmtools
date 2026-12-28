import { useMemo, useRef, useState } from 'react';
import { Upload, ClipboardPaste, Trash2, ChevronRight, ChevronDown } from 'lucide-react';
import { ActionBar } from '../components/ToolWidgets';
import { downloadText, formatBytes } from '../utils/helpers';

// =========================================================================
// JSON FORMATTER (Flagship split-pane modeled after delphi.tools)
// =========================================================================
function analyzeJson(val) {
  let maxDepth = 0, keys = 0, values = 0;
  function walk(node, depth) {
    if (depth > maxDepth) maxDepth = depth;
    if (node && typeof node === 'object') {
      if (Array.isArray(node)) {
        for (const item of node) walk(item, depth + 1);
      } else {
        for (const k of Object.keys(node)) {
          keys++;
          walk(node[k], depth + 1);
        }
      }
    } else {
      values++;
    }
  }
  walk(val, 1);
  return { maxDepth, keys, values };
}

function JsonTreeNode({ label, value, defaultOpen = true }) {
  const [open, setOpen] = useState(defaultOpen);
  const isObj = value !== null && typeof value === 'object';
  const isArr = Array.isArray(value);

  if (!isObj) {
    let color = 'var(--syntax-str)';
    let display = JSON.stringify(value);
    if (typeof value === 'number') color = 'var(--syntax-num)';
    else if (typeof value === 'boolean') color = 'var(--syntax-bool)';
    else if (value === null) color = 'var(--syntax-null)';
    return (
      <div style={{ paddingLeft: 16, lineHeight: 1.5 }}>
        {label != null && <span style={{ color: 'var(--syntax-key)', fontWeight: 600 }}>"{label}": </span>}
        <span style={{ color }}>{display}</span>
      </div>
    );
  }

  const entries = isArr ? value.map((v, i) => [i, v]) : Object.entries(value);
  return (
    <div style={{ paddingLeft: 10 }}>
      <button
        onClick={() => setOpen((o) => !o)}
        style={{ display: 'inline-flex', alignItems: 'center', gap: 4, lineHeight: 1.5, color: 'var(--fg)' }}
      >
        {open ? <ChevronDown size={12} /> : <ChevronRight size={12} />}
        {label != null && <span style={{ color: 'var(--syntax-key)', fontWeight: 600 }}>"{label}": </span>}
        <span style={{ color: 'var(--muted-fg)' }}>
          {isArr ? `Array[${entries.length}]` : `Object{${entries.length}}`}
        </span>
      </button>
      {open && (
        <div style={{ borderLeft: '1px solid var(--border)', marginLeft: 5, paddingLeft: 6 }}>
          {entries.map(([k, v]) => (
            <JsonTreeNode key={k} label={isArr ? null : k} value={v} defaultOpen={entries.length < 15} />
          ))}
        </div>
      )}
    </div>
  );
}

function highlightJson(str) {
  return str.split('\n').map((line, idx) => {
    const parts = [];
    const rx = /("(?:\\.|[^"\\])*")(\s*:)?|\b(true|false|null)\b|-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?/g;
    let last = 0, m;
    while ((m = rx.exec(line))) {
      if (m.index > last) parts.push(<span key={`${idx}-${last}`}>{line.slice(last, m.index)}</span>);
      if (m[1]) {
        parts.push(
          <span key={`${idx}-${m.index}`} style={{ color: m[2] ? 'var(--syntax-key)' : 'var(--syntax-str)', fontWeight: m[2] ? 600 : 400 }}>
            {m[1]}
          </span>
        );
        if (m[2]) parts.push(<span key={`${idx}-${m.index}-c`}>{m[2]}</span>);
      } else if (m[3]) {
        parts.push(<span key={`${idx}-${m.index}`} style={{ color: m[3] === 'null' ? 'var(--syntax-null)' : 'var(--syntax-bool)', fontWeight: 600 }}>{m[3]}</span>);
      } else {
        parts.push(<span key={`${idx}-${m.index}`} style={{ color: 'var(--syntax-num)' }}>{m[0]}</span>);
      }
      last = rx.lastIndex;
    }
    if (last < line.length) parts.push(<span key={`${idx}-end`}>{line.slice(last)}</span>);
    return (
      <div key={idx} style={{ display: 'flex', gap: 12 }}>
        <span style={{ color: 'var(--muted-fg)', userSelect: 'none', minWidth: 26, textAlign: 'right', opacity: 0.65 }}>{idx + 1}</span>
        <span>{parts}</span>
      </div>
    );
  });
}

export function JsonFormatter({ handoffText, notify }) {
  const [input, setInput] = useState(
    handoffText ||
      '{\n  "name": "fahmtools",\n  "version": "1.0.0",\n  "localOnly": true,\n  "tracking": null,\n  "suites": ["Strata", "Folio", "Forma"],\n  "philosophy": {\n    "logins": false,\n    "paywalls": false,\n    "handmadeWeb": true\n  }\n}'
  );
  const [indent, setIndent] = useState('2');
  const [view, setView] = useState('text');
  const fileRef = useRef(null);

  const parsed = useMemo(() => {
    if (!input.trim()) return { empty: true };
    try {
      const data = JSON.parse(input);
      const stats = analyzeJson(data);
      const space = indent === 'min' ? undefined : indent === 'tab' ? '\t' : Number(indent);
      const formatted = JSON.stringify(data, null, space);
      return { data, stats, formatted, bytes: new Blob([input]).size };
    } catch (e) {
      return { error: e.message };
    }
  }, [input, indent]);

  const paste = async () => {
    try {
      const text = await navigator.clipboard.readText();
      if (text) setInput(text);
    } catch {
      notify?.('Clipboard blocked — paste with Ctrl+V');
    }
  };

  return (
    <div className="canon-workspace">
      {/* Left: Input */}
      <div className="canon-pane">
        <div className="canon-pane-head">
          <span>Source</span>
          <div className="canon-row" style={{ gap: 4 }}>
            <button className="canon-btn canon-btn-sm" onClick={() => fileRef.current?.click()}><Upload size={12} /> Open</button>
            <button className="canon-btn canon-btn-sm" onClick={paste}><ClipboardPaste size={12} /> Paste</button>
            <button className="canon-btn canon-btn-sm" onClick={() => setInput('')}><Trash2 size={12} /> Clear</button>
            <input
              ref={fileRef}
              type="file"
              accept=".json,text/plain"
              style={{ display: 'none' }}
              onChange={async (e) => {
                const f = e.target.files?.[0];
                if (f) setInput(await f.text());
                e.target.value = '';
              }}
            />
          </div>
        </div>
        <div className="canon-pane-body">
          <textarea
            className="canon-textarea is-dashed"
            style={{ flex: 1, minHeight: 460 }}
            value={input}
            onChange={(e) => setInput(e.target.value)}
            placeholder="Paste JSON here..."
            spellCheck={false}
          />
        </div>
      </div>

      {/* Right: Output & Controls */}
      <div className="canon-pane canon-pane-card">
        <div className="canon-stack" style={{ flex: 1 }}>
          <div className="canon-block">
            <div className="canon-label">
              Document
              {parsed.error && <span className="canon-badge is-err">Invalid JSON</span>}
              {parsed.data !== undefined && <span className="canon-badge is-ok">Valid</span>}
            </div>
            {parsed.error ? (
              <div style={{ color: 'var(--destructive)', fontFamily: 'var(--font-active-mono)', fontSize: 13 }}>
                {parsed.error}
              </div>
            ) : parsed.data !== undefined ? (
              <div className="canon-codebox" style={{ maxHeight: 190 }}>
                <JsonTreeNode value={parsed.data} defaultOpen />
              </div>
            ) : (
              <div style={{ color: 'var(--muted-fg)', fontSize: 14 }}>Paste JSON to inspect its structure.</div>
            )}
          </div>

          <div className="canon-stats">
            <div className="canon-stat"><span className="canon-stat-label">Size</span><span className="canon-stat-val">{parsed.bytes != null ? formatBytes(parsed.bytes) : '—'}</span></div>
            <div className="canon-stat"><span className="canon-stat-label">Depth</span><span className="canon-stat-val">{parsed.stats?.maxDepth ?? '—'}</span></div>
            <div className="canon-stat"><span className="canon-stat-label">Keys</span><span className="canon-stat-val">{parsed.stats?.keys ?? '—'}</span></div>
            <div className="canon-stat"><span className="canon-stat-label">Values</span><span className="canon-stat-val">{parsed.stats?.values ?? '—'}</span></div>
          </div>

          <div className="canon-block">
            <div className="canon-grid-2">
              <div>
                <div className="canon-label" style={{ marginBottom: 4 }}>Indent</div>
                <div className="canon-seg">
                  {[['2', '2 spaces'], ['4', '4 spaces'], ['tab', 'Tabs'], ['min', 'Minify']].map(([id, label]) => (
                    <button key={id} className={`canon-seg-btn ${indent === id ? 'is-active' : ''}`} onClick={() => setIndent(id)}>{label}</button>
                  ))}
                </div>
              </div>
              <div>
                <div className="canon-label" style={{ marginBottom: 4 }}>View</div>
                <div className="canon-seg">
                  <button className={`canon-seg-btn ${view === 'text' ? 'is-active' : ''}`} onClick={() => setView('text')}>Text</button>
                  <button className={`canon-seg-btn ${view === 'tree' ? 'is-active' : ''}`} onClick={() => setView('tree')}>Tree</button>
                </div>
              </div>
            </div>
          </div>

          <div className="canon-block" style={{ flex: 1 }}>
            <div className="canon-label">Result</div>
            {parsed.formatted ? (
              view === 'text' ? (
                <div className="canon-codebox" style={{ flex: 1, maxHeight: 340 }}>
                  {highlightJson(parsed.formatted)}
                </div>
              ) : (
                <div className="canon-codebox" style={{ flex: 1, maxHeight: 340 }}>
                  <JsonTreeNode value={parsed.data} defaultOpen />
                </div>
              )
            ) : (
              <div style={{ color: 'var(--muted-fg)', fontSize: 14 }}>None</div>
            )}
          </div>
        </div>

        <ActionBar
          disabled={!parsed.formatted}
          copyValue={parsed.formatted || ''}
          onDownload={() => downloadText(parsed.formatted || '', 'formatted.json', 'application/json')}
          notify={notify}
        />
      </div>
    </div>
  );
}

// =========================================================================
// REGEX TESTER
// =========================================================================
export function RegexTester({ notify }) {
  const [pattern, setPattern] = useState('\\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Z|a-z]{2,}\\b');
  const [flags, setFlags] = useState('g');
  const [text, setText] = useState('Reach us at hello@fahmtools.local or support@example.org.\nInvalid: not-an-email@');
  const [replaceWith, setReplaceWith] = useState('[REDACTED]');

  const toggleFlag = (f) => setFlags((prev) => (prev.includes(f) ? prev.replace(f, '') : prev + f));

  const res = useMemo(() => {
    try {
      const safeFlags = flags.includes('g') ? flags : flags;
      const rx = new RegExp(pattern, safeFlags);
      const matches = [];
      if (rx.global) {
        let m, guard = 0;
        while ((m = rx.exec(text)) !== null && guard++ < 500) {
          matches.push({ match: m[0], index: m.index, groups: m.slice(1) });
          if (m[0] === '') rx.lastIndex++;
        }
      } else {
        const m = rx.exec(text);
        if (m) matches.push({ match: m[0], index: m.index, groups: m.slice(1) });
      }
      const replaced = text.replace(new RegExp(pattern, flags), replaceWith);
      return { matches, replaced };
    } catch (e) {
      return { error: e.message, matches: [] };
    }
  }, [pattern, flags, text, replaceWith]);

  const highlighted = useMemo(() => {
    if (res.error || !pattern) return text;
    try {
      const rx = new RegExp(pattern, flags.includes('g') ? flags : `${flags}g`);
      const parts = [];
      let last = 0, m, guard = 0;
      while ((m = rx.exec(text)) !== null && guard++ < 500) {
        if (m.index > last) parts.push(text.slice(last, m.index));
        parts.push(
          <mark key={m.index} style={{ background: 'var(--primary)', color: 'var(--primary-fg)', padding: '0 2px' }}>
            {m[0]}
          </mark>
        );
        last = rx.lastIndex;
        if (m[0] === '') rx.lastIndex++;
      }
      parts.push(text.slice(last));
      return parts;
    } catch {
      return text;
    }
  }, [pattern, flags, text, res.error]);

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Pattern & Test String</div>
        <div className="canon-pane-body">
          <div>
            <div className="canon-label" style={{ marginBottom: 4 }}>
              Regular Expression
              {res.error ? <span className="canon-badge is-err">Syntax Error</span> : <span className="canon-badge is-ok">{res.matches.length} matches</span>}
            </div>
            <div className="canon-row" style={{ flexWrap: 'nowrap' }}>
              <input className="canon-input mono" value={pattern} onChange={(e) => setPattern(e.target.value)} />
              <div className="canon-seg" style={{ flexShrink: 0 }}>
                {['g', 'i', 'm', 's'].map((f) => (
                  <button key={f} className={`canon-seg-btn ${flags.includes(f) ? 'is-active' : ''}`} onClick={() => toggleFlag(f)}>{f}</button>
                ))}
              </div>
            </div>
            {res.error && <div style={{ color: 'var(--destructive)', fontSize: 13, marginTop: 4 }}>{res.error}</div>}
          </div>
          <div>
            <div className="canon-label" style={{ marginBottom: 4 }}>Test Text</div>
            <textarea className="canon-textarea is-dashed" rows={8} value={text} onChange={(e) => setText(e.target.value)} />
          </div>
          <div>
            <div className="canon-label" style={{ marginBottom: 4 }}>Replace With</div>
            <input className="canon-input mono" value={replaceWith} onChange={(e) => setReplaceWith(e.target.value)} />
          </div>
        </div>
      </div>

      <div className="canon-pane">
        <div className="canon-stack" style={{ flex: 1 }}>
          <div className="canon-block">
            <div className="canon-label">Highlighted Matches</div>
            <pre className="canon-codebox" style={{ whiteSpace: 'pre-wrap' }}>{highlighted}</pre>
          </div>
          <div className="canon-block">
            <div className="canon-label">Match List</div>
            {res.matches.length === 0 ? (
              <div style={{ color: 'var(--muted-fg)', fontSize: 14 }}>No matches found.</div>
            ) : (
              <div className="canon-stack" style={{ border: '1px solid var(--border)', maxHeight: 190, overflowY: 'auto' }}>
                {res.matches.map((m, i) => (
                  <div key={i} className="canon-block" style={{ padding: '6px 10px', flexDirection: 'row', justifyContent: 'space-between' }}>
                    <code className="mono" style={{ fontSize: 13 }}>{JSON.stringify(m.match)}</code>
                    <span className="canon-badge">@{m.index}</span>
                  </div>
                ))}
              </div>
            )}
          </div>
          <div className="canon-block" style={{ flex: 1 }}>
            <div className="canon-label">Replacement Preview</div>
            <pre className="canon-codebox" style={{ whiteSpace: 'pre-wrap' }}>{res.replaced || ''}</pre>
          </div>
        </div>
        <ActionBar copyValue={res.replaced || ''} copyLabel="Copy Replaced" notify={notify} />
      </div>
    </div>
  );
}

// =========================================================================
// CRON BUILDER
// =========================================================================
function describeCron(expr) {
  const parts = expr.trim().split(/\s+/);
  if (parts.length !== 5) return 'Enter 5 fields: minute hour day month weekday';
  const [m, h, dom, mon, dow] = parts;
  const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  const desc = [];
  if (m === '*' && h === '*') desc.push('Every minute');
  else if (m.startsWith('*/') && h === '*') desc.push(`Every ${m.slice(2)} minutes`);
  else if (h.startsWith('*/')) desc.push(`At minute ${m} past every ${h.slice(2)} hours`);
  else desc.push(`At ${h.padStart(2, '0')}:${m.padStart(2, '0')}`);
  if (dom !== '*') desc.push(`on day ${dom} of the month`);
  if (mon !== '*') desc.push(`in month ${mon}`);
  if (dow === '1-5') desc.push('on weekdays (Mon–Fri)');
  else if (dow === '0,6') desc.push('on weekends');
  else if (dow !== '*') desc.push(`on ${dow.split(',').map((d) => days[Number(d)] ?? d).join(', ')}`);
  return desc.join(' ');
}

function nextCronRuns(expr, count = 8) {
  const parts = expr.trim().split(/\s+/);
  if (parts.length !== 5) return [];
  const matchField = (field, val, max) => {
    if (field === '*') return true;
    return field.split(',').some((tok) => {
      if (tok.includes('/')) {
        const [base, step] = tok.split('/');
        const s = Number(step);
        if (!s) return false;
        const start = base === '*' ? 0 : Number(base);
        return val >= start && (val - start) % s === 0;
      }
      if (tok.includes('-')) {
        const [a, b] = tok.split('-').map(Number);
        return val >= a && val <= b;
      }
      return Number(tok) === val && val <= max;
    });
  };
  const runs = [];
  const d = new Date();
  d.setSeconds(0, 0);
  d.setMinutes(d.getMinutes() + 1);
  let checked = 0;
  while (runs.length < count && checked++ < 250000) {
    if (
      matchField(parts[0], d.getMinutes(), 59) &&
      matchField(parts[1], d.getHours(), 23) &&
      matchField(parts[2], d.getDate(), 31) &&
      matchField(parts[3], d.getMonth() + 1, 12) &&
      matchField(parts[4], d.getDay(), 6)
    ) {
      runs.push(new Date(d));
    }
    d.setMinutes(d.getMinutes() + 1);
  }
  return runs;
}

export function CronBuilder({ notify }) {
  const [expr, setExpr] = useState('0 9 * * 1-5');
  const fields = expr.trim().split(/\s+/);
  const setField = (i, val) => {
    const next = [fields[0] || '*', fields[1] || '*', fields[2] || '*', fields[3] || '*', fields[4] || '*'];
    next[i] = val || '*';
    setExpr(next.join(' '));
  };
  const runs = useMemo(() => nextCronRuns(expr), [expr]);
  const presets = [
    ['Every minute', '* * * * *'],
    ['Every 15 min', '*/15 * * * *'],
    ['Hourly', '0 * * * *'],
    ['Daily 9 AM', '0 9 * * *'],
    ['Weekdays 9 AM', '0 9 * * 1-5'],
    ['Weekly Sunday', '0 0 * * 0'],
  ];

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Cron Expression</div>
        <div className="canon-pane-body">
          <input
            className="canon-input mono"
            style={{ fontSize: 24, fontWeight: 700, textAlign: 'center', letterSpacing: '0.12em' }}
            value={expr}
            onChange={(e) => setExpr(e.target.value)}
          />
          <div style={{ padding: '12px 14px', background: 'var(--primary-soft)', border: '1px solid var(--primary)', fontWeight: 600, fontSize: 17 }}>
            {describeCron(expr)}
          </div>
          <div className="canon-grid-2">
            {[['Minute (0-59)', 0], ['Hour (0-23)', 1], ['Day of Month (1-31)', 2], ['Month (1-12)', 3], ['Weekday (0=Sun..6=Sat)', 4]].map(([label, i]) => (
              <div key={label}>
                <label className="canon-label" style={{ marginBottom: 4 }}>{label}</label>
                <input className="canon-input mono" value={fields[i] || ''} onChange={(e) => setField(i, e.target.value)} />
              </div>
            ))}
          </div>
          <div>
            <div className="canon-label" style={{ marginBottom: 6 }}>Presets</div>
            <div className="canon-row">
              {presets.map(([label, val]) => (
                <button key={label} className="canon-btn canon-btn-sm" onClick={() => setExpr(val)}>{label}</button>
              ))}
            </div>
          </div>
        </div>
        <ActionBar copyValue={expr} copyLabel="Copy Cron" notify={notify} />
      </div>

      <div className="canon-pane">
        <div className="canon-pane-head">Next {runs.length} Scheduled Runs (Local Time)</div>
        <div className="canon-stack">
          {runs.length === 0 ? (
            <div className="canon-block" style={{ color: 'var(--muted-fg)' }}>No upcoming runs matched within the next ~5 months.</div>
          ) : (
            runs.map((d, i) => (
              <div key={i} className="canon-block" style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
                <span className="canon-badge">#{i + 1}</span>
                <span className="mono" style={{ fontSize: 14 }}>{d.toLocaleString()}</span>
              </div>
            ))
          )}
        </div>
      </div>
    </div>
  );
}

// =========================================================================
// HTTP STATUS SEARCH
// =========================================================================
const HTTP_CODES = [
  [100, 'Continue', 'Request headers received; proceed to send body.'],
  [101, 'Switching Protocols', 'Server is switching protocols (e.g. WebSocket upgrade).'],
  [200, 'OK', 'The request succeeded.'],
  [201, 'Created', 'A new resource was created successfully.'],
  [202, 'Accepted', 'Request accepted for async processing.'],
  [204, 'No Content', 'Succeeded with no response body to return.'],
  [206, 'Partial Content', 'Serving a byte range (Range header).'],
  [301, 'Moved Permanently', 'Resource permanently moved to a new URI.'],
  [302, 'Found', 'Temporary redirect to another URI.'],
  [304, 'Not Modified', 'Cached version is still fresh.'],
  [307, 'Temporary Redirect', 'Temporary redirect preserving HTTP method.'],
  [308, 'Permanent Redirect', 'Permanent redirect preserving HTTP method.'],
  [400, 'Bad Request', 'Malformed syntax or invalid parameters.'],
  [401, 'Unauthorized', 'Authentication required or invalid credentials.'],
  [403, 'Forbidden', 'Server understood request but refuses to authorize it.'],
  [404, 'Not Found', 'The requested resource could not be found.'],
  [405, 'Method Not Allowed', 'HTTP method not supported on this endpoint.'],
  [408, 'Request Timeout', 'Server timed out waiting for the request.'],
  [409, 'Conflict', 'Request conflicts with current resource state.'],
  [410, 'Gone', 'Resource permanently removed.'],
  [413, 'Payload Too Large', 'Request body exceeds server limits.'],
  [415, 'Unsupported Media Type', 'Content-Type format is unsupported.'],
  [418, "I'm a teapot", 'RFC 2324 April Fools classic — cannot brew coffee.'],
  [422, 'Unprocessable Content', 'Valid syntax but semantic validation errors.'],
  [429, 'Too Many Requests', 'Rate limit exceeded; back off and retry.'],
  [500, 'Internal Server Error', 'Generic unhandled server error.'],
  [501, 'Not Implemented', 'Server does not support the requested method.'],
  [502, 'Bad Gateway', 'Invalid response received from upstream server.'],
  [503, 'Service Unavailable', 'Server overloaded or down for maintenance.'],
  [504, 'Gateway Timeout', 'Upstream server did not respond in time.'],
];

export function HttpStatusTool() {
  const [q, setQ] = useState('');
  const [cat, setCat] = useState('all');

  const list = HTTP_CODES.filter(([code, phrase, desc]) => {
    if (cat !== 'all' && Math.floor(code / 100) !== Number(cat)) return false;
    if (!q.trim()) return true;
    const s = q.toLowerCase();
    return String(code).includes(s) || phrase.toLowerCase().includes(s) || desc.toLowerCase().includes(s);
  });

  const badgeClass = (c) => (c >= 500 ? 'is-err' : c >= 400 ? 'is-warn' : c >= 200 && c < 300 ? 'is-ok' : '');

  return (
    <div className="canon-workspace is-single">
      <div className="canon-pane">
        <div className="canon-pane-body">
          <div className="canon-row">
            <input className="canon-input" style={{ flex: 1, minWidth: 220 }} placeholder="Search code or keyword (e.g. 429, timeout, teapot)..." value={q} onChange={(e) => setQ(e.target.value)} />
            <div className="canon-seg">
              {['all', '1', '2', '3', '4', '5'].map((c) => (
                <button key={c} className={`canon-seg-btn ${cat === c ? 'is-active' : ''}`} onClick={() => setCat(c)}>
                  {c === 'all' ? 'All' : `${c}xx`}
                </button>
              ))}
            </div>
          </div>
          <div className="ft-grid ft-grid-3" style={{ border: '1px solid var(--border)' }}>
            {list.map(([code, phrase, desc]) => (
              <div key={code} style={{ background: 'var(--card)', padding: 14, display: 'flex', flexDirection: 'column', gap: 4 }}>
                <div className="canon-row-between">
                  <span className="mono" style={{ fontSize: 22, fontWeight: 700 }}>{code}</span>
                  <span className={`canon-badge ${badgeClass(code)}`}>{Math.floor(code / 100)}xx</span>
                </div>
                <div style={{ fontWeight: 700, fontSize: 16 }}>{phrase}</div>
                <div style={{ fontSize: 13, color: 'var(--muted-fg)' }}>{desc}</div>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}

// =========================================================================
// UUID / NANO ID GENERATOR
// =========================================================================
function makeUuidV7() {
  const bytes = new Uint8Array(16);
  crypto.getRandomValues(bytes);
  const ts = BigInt(Date.now());
  bytes[0] = Number((ts >> 40n) & 0xffn);
  bytes[1] = Number((ts >> 32n) & 0xffn);
  bytes[2] = Number((ts >> 24n) & 0xffn);
  bytes[3] = Number((ts >> 16n) & 0xffn);
  bytes[4] = Number((ts >> 8n) & 0xffn);
  bytes[5] = Number(ts & 0xffn);
  bytes[6] = (bytes[6] & 0x0f) | 0x70;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  const h = Array.from(bytes).map((b) => b.toString(16).padStart(2, '0')).join('');
  return `${h.slice(0, 8)}-${h.slice(8, 12)}-${h.slice(12, 16)}-${h.slice(16, 20)}-${h.slice(20)}`;
}

function makeNanoId(len = 21) {
  const alphabet = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ_abcdefghijklmnopqrstuvwxyz-';
  const bytes = new Uint8Array(len);
  crypto.getRandomValues(bytes);
  return Array.from(bytes).map((b) => alphabet[b & 63]).join('');
}

export function UuidGenerator({ notify }) {
  const [kind, setKind] = useState('v4');
  const [count, setCount] = useState(10);
  const [upper, setUpper] = useState(false);
  const [noDash, setNoDash] = useState(false);
  const [seed, setSeed] = useState(0);

  const ids = useMemo(() => {
    void seed;
    return Array.from({ length: count }, () => {
      let id = kind === 'v4' ? crypto.randomUUID() : kind === 'v7' ? makeUuidV7() : makeNanoId(21);
      if (noDash && kind !== 'nano') id = id.replace(/-/g, '');
      if (upper) id = id.toUpperCase();
      return id;
    });
  }, [kind, count, upper, noDash, seed]);

  const text = ids.join('\n');

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Options</div>
        <div className="canon-pane-body">
          <div>
            <div className="canon-label" style={{ marginBottom: 4 }}>Identifier Format</div>
            <div className="canon-seg">
              <button className={`canon-seg-btn ${kind === 'v4' ? 'is-active' : ''}`} onClick={() => setKind('v4')}>UUID v4</button>
              <button className={`canon-seg-btn ${kind === 'v7' ? 'is-active' : ''}`} onClick={() => setKind('v7')}>UUID v7 (sorted)</button>
              <button className={`canon-seg-btn ${kind === 'nano' ? 'is-active' : ''}`} onClick={() => setKind('nano')}>Nano ID (21)</button>
            </div>
          </div>
          <div>
            <div className="canon-label">Count <span>{count}</span></div>
            <input type="range" min={1} max={100} value={count} onChange={(e) => setCount(Number(e.target.value))} className="canon-range" />
          </div>
          <div className="canon-row">
            <label className="canon-row" style={{ gap: 6, cursor: 'pointer' }}><input type="checkbox" checked={upper} onChange={(e) => setUpper(e.target.checked)} /> Uppercase</label>
            <label className="canon-row" style={{ gap: 6, cursor: 'pointer' }}><input type="checkbox" checked={noDash} onChange={(e) => setNoDash(e.target.checked)} /> Strip hyphens</label>
          </div>
          <button className="canon-btn canon-btn-primary" onClick={() => setSeed((s) => s + 1)}>Regenerate Batch</button>
        </div>
      </div>

      <div className="canon-pane">
        <div className="canon-pane-head">Generated IDs ({ids.length})</div>
        <div className="canon-pane-body" style={{ flex: 1 }}>
          <pre className="canon-codebox" style={{ flex: 1, maxHeight: 420 }}>{text}</pre>
        </div>
        <ActionBar copyValue={text} copyLabel="Copy All" onDownload={() => downloadText(text, `${kind}-ids.txt`)} notify={notify} />
      </div>
    </div>
  );
}

// =========================================================================
// META TAG GENERATOR
// =========================================================================
export function MetaTagGenerator({ notify }) {
  const [title, setTitle] = useState('fahmtools — indie digital toolkit');
  const [desc, setDesc] = useState('A collection of small, local-only browser tools. No logins, no paywalls, no tracking.');
  const [url, setUrl] = useState('https://fahmtools.local/');
  const [image, setImage] = useState('https://fahmtools.local/og.png');
  const [author, setAuthor] = useState('fahmtools');

  const snippet = [
    `<title>${title}</title>`,
    `<meta name="description" content="${desc}" />`,
    author ? `<meta name="author" content="${author}" />` : '',
    `<meta property="og:type" content="website" />`,
    `<meta property="og:url" content="${url}" />`,
    `<meta property="og:title" content="${title}" />`,
    `<meta property="og:description" content="${desc}" />`,
    image ? `<meta property="og:image" content="${image}" />` : '',
    `<meta name="twitter:card" content="summary_large_image" />`,
    `<meta name="twitter:title" content="${title}" />`,
    `<meta name="twitter:description" content="${desc}" />`,
    image ? `<meta name="twitter:image" content="${image}" />` : '',
  ].filter(Boolean).join('\n');

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Page Metadata</div>
        <div className="canon-pane-body">
          <div><label className="canon-label">Title ({title.length}/60)</label><input className="canon-input" value={title} onChange={(e) => setTitle(e.target.value)} /></div>
          <div><label className="canon-label">Description ({desc.length}/160)</label><textarea className="canon-textarea" rows={3} value={desc} onChange={(e) => setDesc(e.target.value)} /></div>
          <div><label className="canon-label">Canonical URL</label><input className="canon-input" value={url} onChange={(e) => setUrl(e.target.value)} /></div>
          <div><label className="canon-label">Social Image URL</label><input className="canon-input" value={image} onChange={(e) => setImage(e.target.value)} /></div>
          <div><label className="canon-label">Author</label><input className="canon-input" value={author} onChange={(e) => setAuthor(e.target.value)} /></div>
        </div>
      </div>

      <div className="canon-pane">
        <div className="canon-stack" style={{ flex: 1 }}>
          <div className="canon-block">
            <div className="canon-label">Search Preview</div>
            <div style={{ padding: 12, border: '1px solid var(--border)', background: 'var(--bg)' }}>
              <div style={{ fontSize: 12, color: 'var(--muted-fg)' }}>{url}</div>
              <div style={{ fontSize: 19, color: 'var(--suite-forma)', fontWeight: 700 }}>{title || 'Untitled Page'}</div>
              <div style={{ fontSize: 14, color: 'var(--fg)', opacity: 0.85 }}>{desc}</div>
            </div>
          </div>
          <div className="canon-block" style={{ flex: 1 }}>
            <div className="canon-label">HTML Meta Tags</div>
            <pre className="canon-codebox" style={{ whiteSpace: 'pre-wrap' }}>{snippet}</pre>
          </div>
        </div>
        <ActionBar copyValue={snippet} copyLabel="Copy HTML" onDownload={() => downloadText(snippet, 'meta-tags.html', 'text/html')} notify={notify} />
      </div>
    </div>
  );
}

// =========================================================================
// REQUEST BUILDER (cURL / fetch / Python)
// =========================================================================
export function RequestBuilder({ notify }) {
  const [method, setMethod] = useState('POST');
  const [url, setUrl] = useState('https://api.example.com/v1/items');
  const [headers, setHeaders] = useState('Content-Type: application/json\nAuthorization: Bearer TOKEN');
  const [body, setBody] = useState('{\n  "title": "Hello",\n  "local": true\n}');
  const [lang, setLang] = useState('curl');

  const hdrs = headers
    .split('\n')
    .map((ln) => ln.trim())
    .filter((ln) => ln.includes(':'))
    .map((ln) => {
      const idx = ln.indexOf(':');
      return [ln.slice(0, idx).trim(), ln.slice(idx + 1).trim()];
    });

  const code = useMemo(() => {
    const hasBody = !['GET', 'HEAD'].includes(method) && body.trim();
    if (lang === 'curl') {
      const parts = [`curl -X ${method} "${url}"`];
      for (const [k, v] of hdrs) parts.push(`  -H "${k}: ${v}"`);
      if (hasBody) parts.push(`  -d '${body.replace(/'/g, "'\\''")}'`);
      return parts.join(' \\\n');
    }
    if (lang === 'fetch') {
      const hObj = Object.fromEntries(hdrs);
      return `const res = await fetch(${JSON.stringify(url)}, {\n  method: ${JSON.stringify(method)},\n  headers: ${JSON.stringify(hObj, null, 4).replace(/\n/g, '\n  ')}${hasBody ? `,\n  body: JSON.stringify(${body})` : ''}\n});\nconst data = await res.json();`;
    }
    const hObj = Object.fromEntries(hdrs);
    return `import requests\n\nres = requests.${method.toLowerCase()}(\n    ${JSON.stringify(url)},\n    headers=${JSON.stringify(hObj, null, 4).replace(/\n/g, '\n    ')}${hasBody ? `,\n    json=${body}` : ''}\n)\nprint(res.json())`;
  }, [method, url, headers, body, lang]);

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">HTTP Request</div>
        <div className="canon-pane-body">
          <div className="canon-row" style={{ flexWrap: 'nowrap' }}>
            <select className="canon-select" style={{ width: 110 }} value={method} onChange={(e) => setMethod(e.target.value)}>
              {['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'HEAD'].map((m) => <option key={m}>{m}</option>)}
            </select>
            <input className="canon-input mono" value={url} onChange={(e) => setUrl(e.target.value)} />
          </div>
          <div><label className="canon-label">Headers (one Key: Value per line)</label><textarea className="canon-textarea is-dashed" rows={4} value={headers} onChange={(e) => setHeaders(e.target.value)} /></div>
          {!['GET', 'HEAD'].includes(method) && (
            <div><label className="canon-label">Body</label><textarea className="canon-textarea is-dashed" rows={7} value={body} onChange={(e) => setBody(e.target.value)} /></div>
          )}
        </div>
      </div>

      <div className="canon-pane">
        <div className="canon-pane-head">
          <span>Snippet</span>
          <div className="canon-seg" style={{ width: 240 }}>
            {[['curl', 'cURL'], ['fetch', 'fetch()'], ['py', 'Python']].map(([id, label]) => (
              <button key={id} className={`canon-seg-btn ${lang === id ? 'is-active' : ''}`} onClick={() => setLang(id)}>{label}</button>
            ))}
          </div>
        </div>
        <div className="canon-pane-body" style={{ flex: 1 }}>
          <pre className="canon-codebox" style={{ flex: 1 }}>{code}</pre>
        </div>
        <ActionBar copyValue={code} copyLabel="Copy Snippet" notify={notify} />
      </div>
    </div>
  );
}
