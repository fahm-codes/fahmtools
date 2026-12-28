import { useEffect, useRef, useState } from 'react';
import { PDFDocument, degrees, rgb, StandardFonts } from 'pdf-lib';
import {
  RotateCw, RotateCcw, FlipHorizontal, FlipVertical, Download, Trash2,
  Plus, ArrowUp, ArrowDown, Eraser, Undo2, Type, Square, Circle, Pencil
} from 'lucide-react';
import { FileDrop, ActionBar } from '../components/ToolWidgets';
import { downloadBlob, formatBytes, loadImage, readFileAsDataURL } from '../utils/helpers';

// =========================================================================
// SUITE 1: STRATA — Browser Canvas Image Editor
// =========================================================================
export function StrataSuite({ handoffFile, notify }) {
  const canvasRef = useRef(null);
  const baseImgRef = useRef(null);
  const drawingRef = useRef(false);
  const startPtRef = useRef(null);

  const [fileName, setFileName] = useState('strata-canvas');
  const [size, setSize] = useState({ w: 960, h: 600 });
  const [mode, setMode] = useState('brush'); // brush | rect | circle | text
  const [brushColor, setBrushColor] = useState('#1e6626');
  const [brushSize, setBrushSize] = useState(5);
  const [textValue, setTextValue] = useState('fahmtools');
  const [filters, setFilters] = useState({ brightness: 100, contrast: 100, saturate: 100, grayscale: 0, blur: 0 });
  const [rotation, setRotation] = useState(0);
  const [flipH, setFlipH] = useState(false);
  const [flipV, setFlipV] = useState(false);
  const [strokes, setStrokes] = useState([]);
  const [format, setFormat] = useState('image/png');
  const [quality, setQuality] = useState(0.92);

  const renderCanvas = (previewShape = null) => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    const swapped = rotation % 180 !== 0;
    const w = swapped ? size.h : size.w;
    const h = swapped ? size.w : size.h;
    canvas.width = w;
    canvas.height = h;

    ctx.clearRect(0, 0, w, h);
    ctx.fillStyle = '#faf5e6';
    ctx.fillRect(0, 0, w, h);

    ctx.save();
    ctx.translate(w / 2, h / 2);
    ctx.rotate((rotation * Math.PI) / 180);
    ctx.scale(flipH ? -1 : 1, flipV ? -1 : 1);
    ctx.filter = `brightness(${filters.brightness}%) contrast(${filters.contrast}%) saturate(${filters.saturate}%) grayscale(${filters.grayscale}%) blur(${filters.blur}px)`;
    if (baseImgRef.current) {
      ctx.drawImage(baseImgRef.current, -size.w / 2, -size.h / 2, size.w, size.h);
    } else {
      ctx.filter = 'none';
      ctx.fillStyle = '#ede8d9';
      ctx.fillRect(-size.w / 2, -size.h / 2, size.w, size.h);
      ctx.strokeStyle = '#c2bc9f';
      ctx.lineWidth = 2;
      ctx.strokeRect(-size.w / 2 + 12, -size.h / 2 + 12, size.w - 24, size.h - 24);
      ctx.fillStyle = '#576953';
      ctx.font = 'italic 600 28px "Open Sans", sans-serif';
      ctx.textAlign = 'center';
      ctx.fillText('Drop an image or start drawing here', 0, 0);
    }
    ctx.restore();

    // Draw overlay annotations
    const all = previewShape ? [...strokes, previewShape] : strokes;
    for (const s of all) {
      ctx.save();
      ctx.strokeStyle = s.color;
      ctx.fillStyle = s.color;
      ctx.lineWidth = s.size;
      ctx.lineCap = 'round';
      ctx.lineJoin = 'round';
      if (s.type === 'brush' && s.points.length > 0) {
        ctx.beginPath();
        ctx.moveTo(s.points[0].x, s.points[0].y);
        for (let i = 1; i < s.points.length; i++) ctx.lineTo(s.points[i].x, s.points[i].y);
        ctx.stroke();
      } else if (s.type === 'rect') {
        ctx.strokeRect(s.x, s.y, s.w, s.h);
      } else if (s.type === 'circle') {
        ctx.beginPath();
        ctx.ellipse(s.x + s.w / 2, s.y + s.h / 2, Math.abs(s.w / 2), Math.abs(s.h / 2), 0, 0, Math.PI * 2);
        ctx.stroke();
      } else if (s.type === 'text') {
        ctx.font = `700 ${s.size * 5 + 14}px "Open Sans", sans-serif`;
        ctx.fillText(s.text, s.x, s.y);
      }
      ctx.restore();
    }
  };

  useEffect(() => {
    renderCanvas();
  }, [size, filters, rotation, flipH, flipV, strokes]);

  const loadImgFile = async (file) => {
    if (!file || !file.type.startsWith('image/')) return;
    const url = await readFileAsDataURL(file);
    const img = await loadImage(url);
    baseImgRef.current = img;
    setFileName(file.name.replace(/\.[^.]+$/, ''));
    const maxDim = 1280;
    const scale = Math.min(1, maxDim / Math.max(img.width, img.height));
    setSize({ w: Math.round(img.width * scale), h: Math.round(img.height * scale) });
    setRotation(0);
    setFlipH(false);
    setFlipV(false);
    setStrokes([]);
    notify?.(`Opened ${file.name} in Strata`);
  };

  useEffect(() => {
    if (handoffFile?.type?.startsWith('image/')) loadImgFile(handoffFile);
  }, [handoffFile]);

  const getPt = (e) => {
    const rect = canvasRef.current.getBoundingClientRect();
    return {
      x: ((e.clientX - rect.left) / rect.width) * canvasRef.current.width,
      y: ((e.clientY - rect.top) / rect.height) * canvasRef.current.height,
    };
  };

  const onDown = (e) => {
    const pt = getPt(e);
    if (mode === 'text') {
      if (textValue.trim()) {
        setStrokes((prev) => [...prev, { type: 'text', x: pt.x, y: pt.y, text: textValue, color: brushColor, size: brushSize }]);
      }
      return;
    }
    drawingRef.current = true;
    startPtRef.current = pt;
    if (mode === 'brush') {
      setStrokes((prev) => [...prev, { type: 'brush', color: brushColor, size: brushSize, points: [pt] }]);
    }
  };

  const onMove = (e) => {
    if (!drawingRef.current) return;
    const pt = getPt(e);
    if (mode === 'brush') {
      setStrokes((prev) => {
        const copy = [...prev];
        const last = { ...copy[copy.length - 1] };
        last.points = [...last.points, pt];
        copy[copy.length - 1] = last;
        return copy;
      });
    } else if (startPtRef.current) {
      renderCanvas({
        type: mode,
        x: startPtRef.current.x,
        y: startPtRef.current.y,
        w: pt.x - startPtRef.current.x,
        h: pt.y - startPtRef.current.y,
        color: brushColor,
        size: brushSize,
      });
    }
  };

  const onUp = (e) => {
    if (!drawingRef.current) return;
    drawingRef.current = false;
    if ((mode === 'rect' || mode === 'circle') && startPtRef.current) {
      const pt = getPt(e);
      setStrokes((prev) => [
        ...prev,
        {
          type: mode,
          x: startPtRef.current.x,
          y: startPtRef.current.y,
          w: pt.x - startPtRef.current.x,
          h: pt.y - startPtRef.current.y,
          color: brushColor,
          size: brushSize,
        },
      ]);
    }
    startPtRef.current = null;
  };

  const exportImg = () => {
    const ext = format.split('/')[1];
    canvasRef.current?.toBlob(
      (blob) => {
        if (blob) {
          downloadBlob(blob, `${fileName}-strata.${ext}`);
          notify?.(`Exported ${fileName}-strata.${ext}`);
        }
      },
      format,
      quality
    );
  };

  return (
    <div className="canon-workspace is-sidebar-split">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Strata Controls</div>
        <div className="canon-stack">
          <div className="canon-block">
            <FileDrop accept="image/*" onFiles={loadImgFile} label="Open Image" hint="PNG, JPEG, WebP, GIF" />
          </div>
          <div className="canon-block">
            <div className="canon-label">Tool</div>
            <div className="canon-seg">
              {[
                ['brush', Pencil, 'Brush'],
                ['rect', Square, 'Rect'],
                ['circle', Circle, 'Oval'],
                ['text', Type, 'Text'],
              ].map(([id, Icon, label]) => (
                <button
                  key={id}
                  className={`canon-seg-btn ${mode === id ? 'is-active' : ''}`}
                  onClick={() => setMode(id)}
                  style={{ display: 'inline-flex', alignItems: 'center', justifyContent: 'center', gap: 4 }}
                >
                  <Icon size={13} /> {label}
                </button>
              ))}
            </div>
            {mode === 'text' && (
              <input
                className="canon-input"
                value={textValue}
                onChange={(e) => setTextValue(e.target.value)}
                placeholder="Click canvas to stamp text..."
              />
            )}
            <div className="canon-row">
              <input
                type="color"
                value={brushColor}
                onChange={(e) => setBrushColor(e.target.value)}
                style={{ width: 38, height: 32, border: '1px solid var(--border-strong)', padding: 0 }}
              />
              <div style={{ flex: 1 }}>
                <div className="canon-label">Stroke <span>{brushSize}px</span></div>
                <input
                  type="range"
                  min={1}
                  max={28}
                  value={brushSize}
                  onChange={(e) => setBrushSize(Number(e.target.value))}
                  className="canon-range"
                />
              </div>
            </div>
            <div className="canon-row">
              <button className="canon-btn canon-btn-sm" onClick={() => setStrokes((s) => s.slice(0, -1))} disabled={!strokes.length}>
                <Undo2 size={13} /> Undo
              </button>
              <button className="canon-btn canon-btn-sm" onClick={() => setStrokes([])} disabled={!strokes.length}>
                <Eraser size={13} /> Clear Marks
              </button>
            </div>
          </div>

          <div className="canon-block">
            <div className="canon-label">Transform</div>
            <div className="canon-row">
              <button className="canon-btn canon-btn-sm" onClick={() => setRotation((r) => (r + 270) % 360)}><RotateCcw size={13} /> -90°</button>
              <button className="canon-btn canon-btn-sm" onClick={() => setRotation((r) => (r + 90) % 360)}><RotateCw size={13} /> +90°</button>
              <button className={`canon-btn canon-btn-sm ${flipH ? 'canon-btn-primary' : ''}`} onClick={() => setFlipH((f) => !f)}><FlipHorizontal size={13} /></button>
              <button className={`canon-btn canon-btn-sm ${flipV ? 'canon-btn-primary' : ''}`} onClick={() => setFlipV((f) => !f)}><FlipVertical size={13} /></button>
            </div>
          </div>

          <div className="canon-block">
            <div className="canon-label">
              Adjustments
              <button
                style={{ color: 'var(--primary)', fontSize: 11 }}
                onClick={() => setFilters({ brightness: 100, contrast: 100, saturate: 100, grayscale: 0, blur: 0 })}
              >
                Reset
              </button>
            </div>
            {[
              ['brightness', 'Brightness', 20, 200, '%'],
              ['contrast', 'Contrast', 20, 200, '%'],
              ['saturate', 'Saturation', 0, 250, '%'],
              ['grayscale', 'Grayscale', 0, 100, '%'],
              ['blur', 'Blur', 0, 16, 'px'],
            ].map(([key, label, min, max, unit]) => (
              <div key={key}>
                <div className="canon-label" style={{ fontWeight: 500 }}>
                  {label} <span>{filters[key]}{unit}</span>
                </div>
                <input
                  type="range"
                  min={min}
                  max={max}
                  value={filters[key]}
                  onChange={(e) => setFilters((f) => ({ ...f, [key]: Number(e.target.value) }))}
                  className="canon-range"
                />
              </div>
            ))}
          </div>

          <div className="canon-block">
            <div className="canon-label">Export Format</div>
            <div className="canon-seg">
              {['image/png', 'image/jpeg', 'image/webp'].map((f) => (
                <button key={f} className={`canon-seg-btn ${format === f ? 'is-active' : ''}`} onClick={() => setFormat(f)}>
                  {f.split('/')[1].toUpperCase()}
                </button>
              ))}
            </div>
            {format !== 'image/png' && (
              <div>
                <div className="canon-label">Quality <span>{Math.round(quality * 100)}%</span></div>
                <input type="range" min={0.2} max={1} step={0.02} value={quality} onChange={(e) => setQuality(Number(e.target.value))} className="canon-range" />
              </div>
            )}
            <button className="canon-btn canon-btn-primary" onClick={exportImg}>
              <Download size={15} /> Export Image
            </button>
          </div>
        </div>
      </div>

      <div className="canon-pane">
        <div className="canon-pane-head">
          <span>Canvas · {size.w} × {size.h}px</span>
          <span>{strokes.length} mark{strokes.length === 1 ? '' : 's'}</span>
        </div>
        <div
          className="canon-checker"
          style={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 20, overflow: 'auto' }}
        >
          <canvas
            ref={canvasRef}
            onMouseDown={onDown}
            onMouseMove={onMove}
            onMouseUp={onUp}
            onMouseLeave={onUp}
            style={{
              maxWidth: '100%',
              maxHeight: '72vh',
              border: '1px solid var(--border-strong)',
              cursor: mode === 'text' ? 'text' : 'crosshair',
              display: 'block',
            }}
          />
        </div>
      </div>
    </div>
  );
}

// =========================================================================
// SUITE 2: FOLIO — PDF Studio (pdf-lib)
// =========================================================================
export function FolioSuite({ handoffFile, notify }) {
  const [pages, setPages] = useState([]); // { id, label, sourceBytes, pageIndex, rotation }
  const [addNumbers, setAddNumbers] = useState(false);
  const [numberPrefix, setNumberPrefix] = useState('Page ');
  const [busy, setBusy] = useState(false);
  const idCounter = useRef(1);

  const ingestPdf = async (files) => {
    const arr = Array.isArray(files) ? files : [files];
    setBusy(true);
    try {
      const added = [];
      for (const file of arr) {
        if (file.type === 'application/pdf' || file.name.toLowerCase().endsWith('.pdf')) {
          const bytes = await file.arrayBuffer();
          const doc = await PDFDocument.load(bytes);
          const count = doc.getPageCount();
          for (let i = 0; i < count; i++) {
            const p = doc.getPage(i);
            added.push({
              id: idCounter.current++,
              label: `${file.name} · p.${i + 1}`,
              w: Math.round(p.getWidth()),
              h: Math.round(p.getHeight()),
              sourceBytes: bytes,
              pageIndex: i,
              rotation: 0,
            });
          }
        }
      }
      if (added.length) {
        setPages((prev) => [...prev, ...added]);
        notify?.(`Added ${added.length} PDF page${added.length === 1 ? '' : 's'}`);
      }
    } catch (err) {
      notify?.(`Could not read PDF: ${err.message}`);
    } finally {
      setBusy(false);
    }
  };

  useEffect(() => {
    if (handoffFile?.name?.toLowerCase().endsWith('.pdf')) ingestPdf(handoffFile);
  }, [handoffFile]);

  const move = (idx, dir) => {
    setPages((prev) => {
      const next = [...prev];
      const target = idx + dir;
      if (target < 0 || target >= next.length) return prev;
      [next[idx], next[target]] = [next[target], next[idx]];
      return next;
    });
  };

  const rotate = (idx) => {
    setPages((prev) => prev.map((p, i) => (i === idx ? { ...p, rotation: (p.rotation + 90) % 360 } : p)));
  };

  const remove = (idx) => setPages((prev) => prev.filter((_, i) => i !== idx));

  const buildPdf = async () => {
    if (!pages.length) return;
    setBusy(true);
    try {
      const out = await PDFDocument.create();
      const cache = new Map();
      for (const p of pages) {
        let src = cache.get(p.sourceBytes);
        if (!src) {
          src = await PDFDocument.load(p.sourceBytes);
          cache.set(p.sourceBytes, src);
        }
        const [copied] = await out.copyPages(src, [p.pageIndex]);
        if (p.rotation) {
          const cur = copied.getRotation().angle;
          copied.setRotation(degrees((cur + p.rotation) % 360));
        }
        out.addPage(copied);
      }
      if (addNumbers) {
        const font = await out.embedFont(StandardFonts.Helvetica);
        const total = out.getPageCount();
        for (let i = 0; i < total; i++) {
          const page = out.getPage(i);
          const text = `${numberPrefix}${i + 1} / ${total}`;
          const tw = font.widthOfTextAtSize(text, 10);
          page.drawText(text, {
            x: page.getWidth() / 2 - tw / 2,
            y: 18,
            size: 10,
            font,
            color: rgb(0.15, 0.25, 0.15),
          });
        }
      }
      const bytes = await out.save();
      downloadBlob(new Blob([bytes], { type: 'application/pdf' }), 'folio-output.pdf');
      notify?.(`Saved PDF with ${pages.length} page${pages.length === 1 ? '' : 's'}!`);
    } catch (err) {
      notify?.(`Error building PDF: ${err.message}`);
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="canon-workspace is-sidebar-split">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Folio PDF Studio</div>
        <div className="canon-stack">
          <div className="canon-block">
            <FileDrop accept="application/pdf" multiple onFiles={ingestPdf} label="Add PDF Files" hint="Merge, reorder, rotate & number locally" />
          </div>
          <div className="canon-block">
            <label className="canon-row" style={{ cursor: 'pointer', fontSize: 15 }}>
              <input type="checkbox" checked={addNumbers} onChange={(e) => setAddNumbers(e.target.checked)} />
              Stamp page numbers at bottom
            </label>
            {addNumbers && (
              <input
                className="canon-input"
                value={numberPrefix}
                onChange={(e) => setNumberPrefix(e.target.value)}
                placeholder="Prefix (e.g. Page )"
              />
            )}
          </div>
          <div className="canon-block">
            <button className="canon-btn canon-btn-primary" disabled={!pages.length || busy} onClick={buildPdf}>
              <Download size={15} /> {busy ? 'Processing...' : `Export PDF (${pages.length} pages)`}
            </button>
            <button className="canon-btn canon-btn-danger" disabled={!pages.length} onClick={() => setPages([])}>
              <Trash2 size={14} /> Clear All Pages
            </button>
          </div>
        </div>
      </div>

      <div className="canon-pane">
        <div className="canon-pane-head">
          <span>Document Pages</span>
          <span>{pages.length} page{pages.length === 1 ? '' : 's'}</span>
        </div>
        <div className="canon-pane-body">
          {!pages.length ? (
            <div style={{ textAlign: 'center', padding: '60px 20px', color: 'var(--muted-fg)' }}>
              Drop one or more PDF files on the left to merge, reorder, rotate, remove pages, or stamp page numbers — 100% locally via <code>pdf-lib</code>.
            </div>
          ) : (
            <div className="ft-grid ft-grid-3" style={{ border: '1px solid var(--border)' }}>
              {pages.map((p, i) => (
                <div key={p.id} style={{ background: 'var(--card)', padding: 12, display: 'flex', flexDirection: 'column', gap: 8 }}>
                  <div className="canon-row-between">
                    <span className="canon-badge">#{i + 1}</span>
                    <span className="mono" style={{ fontSize: 11, color: 'var(--muted-fg)' }}>
                      {p.w}×{p.h}pt{p.rotation ? ` · ${p.rotation}°` : ''}
                    </span>
                  </div>
                  <div
                    style={{
                      height: 84,
                      background: 'var(--muted)',
                      border: '1px dashed var(--border-strong)',
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      transform: `rotate(${p.rotation}deg)`,
                      fontSize: 12,
                      color: 'var(--muted-fg)',
                      padding: 6,
                      textAlign: 'center',
                      transition: 'transform 150ms ease',
                    }}
                  >
                    {p.label}
                  </div>
                  <div className="canon-row" style={{ gap: 4 }}>
                    <button className="canon-btn canon-btn-sm" onClick={() => move(i, -1)} disabled={i === 0}><ArrowUp size={12} /></button>
                    <button className="canon-btn canon-btn-sm" onClick={() => move(i, 1)} disabled={i === pages.length - 1}><ArrowDown size={12} /></button>
                    <button className="canon-btn canon-btn-sm" onClick={() => rotate(i)}><RotateCw size={12} /></button>
                    <button className="canon-btn canon-btn-sm canon-btn-danger" onClick={() => remove(i)} style={{ marginLeft: 'auto' }}><Trash2 size={12} /></button>
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>
    </div>
  );
}

// =========================================================================
// SUITE 3: FORMA — Universal File Inspector, Checksums, Hex & Data Converter
// =========================================================================
async function shaHex(algo, buffer) {
  const hash = await crypto.subtle.digest(algo, buffer);
  return Array.from(new Uint8Array(hash)).map((b) => b.toString(16).padStart(2, '0')).join('');
}

function makeHexDump(buffer, maxBytes = 512) {
  const bytes = new Uint8Array(buffer.slice(0, maxBytes));
  const lines = [];
  for (let i = 0; i < bytes.length; i += 16) {
    const slice = bytes.slice(i, i + 16);
    const hex = Array.from(slice).map((b) => b.toString(16).padStart(2, '0')).join(' ').padEnd(47, ' ');
    const ascii = Array.from(slice).map((b) => (b >= 32 && b <= 126 ? String.fromCharCode(b) : '.')).join('');
    lines.push(`${i.toString(16).padStart(8, '0')}  ${hex}  |${ascii}|`);
  }
  return lines.join('\n');
}

function jsonToCsv(json) {
  const arr = Array.isArray(json) ? json : [json];
  const keys = Array.from(new Set(arr.flatMap((row) => (row && typeof row === 'object' ? Object.keys(row) : ['value']))));
  const esc = (v) => {
    const s = v == null ? '' : typeof v === 'object' ? JSON.stringify(v) : String(v);
    return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
  };
  return [keys.join(','), ...arr.map((row) => keys.map((k) => esc(typeof row === 'object' ? row[k] : row)).join(','))].join('\n');
}

function csvToJson(csv) {
  const lines = csv.trim().split(/\r?\n/).filter(Boolean);
  if (!lines.length) return [];
  const parseLine = (line) => {
    const out = [];
    let cur = '', inQ = false;
    for (let i = 0; i < line.length; i++) {
      const ch = line[i];
      if (ch === '"' && line[i + 1] === '"') { cur += '"'; i++; }
      else if (ch === '"') inQ = !inQ;
      else if (ch === ',' && !inQ) { out.push(cur); cur = ''; }
      else cur += ch;
    }
    out.push(cur);
    return out;
  };
  const headers = parseLine(lines[0]);
  return lines.slice(1).map((ln) => {
    const cols = parseLine(ln);
    return Object.fromEntries(headers.map((h, i) => [h.trim(), cols[i] ?? '']));
  });
}

export function FormaSuite({ handoffFile, notify }) {
  const [tab, setTab] = useState('inspect'); // inspect | data
  const [fileInfo, setFileInfo] = useState(null);
  const [hashes, setHashes] = useState({});
  const [hex, setHex] = useState('');
  const [dataInput, setDataInput] = useState('[\n  {"name": "fahmtools", "local": true, "tools": 55},\n  {"name": "delphitools", "local": true, "tools": 80}\n]');
  const [dataMode, setDataMode] = useState('json2csv');

  const inspectFile = async (file) => {
    const buf = await file.arrayBuffer();
    setFileInfo({
      name: file.name,
      size: file.size,
      type: file.type || 'application/octet-stream',
      modified: new Date(file.lastModified).toISOString(),
    });
    setHex(makeHexDump(buf));
    const [sha1, sha256, sha512] = await Promise.all([
      shaHex('SHA-1', buf),
      shaHex('SHA-256', buf),
      shaHex('SHA-512', buf),
    ]);
    setHashes({ sha1, sha256, sha512 });
    setTab('inspect');
    notify?.(`Inspected ${file.name}`);
  };

  useEffect(() => {
    if (handoffFile) inspectFile(handoffFile);
  }, [handoffFile]);

  let dataOutput = '';
  let dataErr = '';
  try {
    if (dataMode === 'json2csv') dataOutput = jsonToCsv(JSON.parse(dataInput));
    else if (dataMode === 'csv2json') dataOutput = JSON.stringify(csvToJson(dataInput), null, 2);
    else if (dataMode === 'json2tsv') dataOutput = jsonToCsv(JSON.parse(dataInput)).replace(/,/g, '\t');
  } catch (e) {
    dataErr = e.message;
  }

  return (
    <div className="canon-workspace is-single">
      <div className="canon-pane">
        <div className="canon-pane-head">
          <div className="canon-seg" style={{ width: 320 }}>
            <button className={`canon-seg-btn ${tab === 'inspect' ? 'is-active' : ''}`} onClick={() => setTab('inspect')}>File Hex & Checksums</button>
            <button className={`canon-seg-btn ${tab === 'data' ? 'is-active' : ''}`} onClick={() => setTab('data')}>JSON ↔ CSV Converter</button>
          </div>
        </div>
        <div className="canon-pane-body">
          {tab === 'inspect' ? (
            <>
              <FileDrop onFiles={inspectFile} label="Drop ANY file to inspect" hint="Calculates SHA-1, SHA-256, SHA-512 & hex dump locally" />
              {fileInfo && (
                <>
                  <div className="canon-stats canon-stats-4" style={{ border: '1px solid var(--border)' }}>
                    <div className="canon-stat"><span className="canon-stat-label">Filename</span><span className="canon-stat-val" style={{ fontSize: 13 }}>{fileInfo.name}</span></div>
                    <div className="canon-stat"><span className="canon-stat-label">Size</span><span className="canon-stat-val">{formatBytes(fileInfo.size)}</span></div>
                    <div className="canon-stat"><span className="canon-stat-label">MIME Type</span><span className="canon-stat-val" style={{ fontSize: 13 }}>{fileInfo.type}</span></div>
                    <div className="canon-stat"><span className="canon-stat-label">Modified</span><span className="canon-stat-val" style={{ fontSize: 12 }}>{fileInfo.modified.slice(0, 19)}Z</span></div>
                  </div>
                  <div className="canon-stack" style={{ border: '1px solid var(--border)' }}>
                    {[['SHA-256', hashes.sha256], ['SHA-1', hashes.sha1], ['SHA-512', hashes.sha512]].map(([label, val]) => (
                      <div key={label} className="canon-block">
                        <div className="canon-label">{label}</div>
                        <code className="mono" style={{ fontSize: 12, wordBreak: 'break-all' }}>{val}</code>
                      </div>
                    ))}
                  </div>
                  <div>
                    <div className="canon-label" style={{ marginBottom: 6 }}>Hex Dump (first 512 bytes)</div>
                    <pre className="canon-codebox">{hex}</pre>
                  </div>
                </>
              )}
            </>
          ) : (
            <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
              <div className="canon-seg" style={{ maxWidth: 420 }}>
                <button className={`canon-seg-btn ${dataMode === 'json2csv' ? 'is-active' : ''}`} onClick={() => setDataMode('json2csv')}>JSON → CSV</button>
                <button className={`canon-seg-btn ${dataMode === 'csv2json' ? 'is-active' : ''}`} onClick={() => setDataMode('csv2json')}>CSV → JSON</button>
                <button className={`canon-seg-btn ${dataMode === 'json2tsv' ? 'is-active' : ''}`} onClick={() => setDataMode('json2tsv')}>JSON → TSV</button>
              </div>
              <div className="canon-grid-2">
                <div>
                  <div className="canon-label" style={{ marginBottom: 4 }}>Input</div>
                  <textarea className="canon-textarea is-dashed" rows={12} value={dataInput} onChange={(e) => setDataInput(e.target.value)} />
                </div>
                <div>
                  <div className="canon-label" style={{ marginBottom: 4 }}>Output</div>
                  <pre className="canon-codebox" style={{ minHeight: 230 }}>{dataErr ? `Error: ${dataErr}` : dataOutput}</pre>
                  <ActionBar
                    copyValue={dataOutput}
                    onDownload={() => downloadBlob(new Blob([dataOutput]), `converted.${dataMode === 'csv2json' ? 'json' : dataMode === 'json2tsv' ? 'tsv' : 'csv'}`)}
                    notify={notify}
                  />
                </div>
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
