import { useState } from 'react';
import { PDFDocument, rgb, StandardFonts } from 'pdf-lib';
import { Download, Trash2, ArrowUp, ArrowDown } from 'lucide-react';
import { FileDrop } from '../components/ToolWidgets';
import { downloadBlob } from '../utils/helpers';

// 1. IMAGES TO PDF (pdf-lib)
export function ImagesToPdf({ notify }) {
  const [items, setItems] = useState([]);
  const [pageSize, setPageSize] = useState('A4');
  const [margin, setMargin] = useState(24);
  const [busy, setBusy] = useState(false);

  const addFiles = (files) => {
    const arr = Array.isArray(files) ? files : [files];
    const imgs = arr.filter((f) => f.type.startsWith('image/')).map((file) => ({
      id: `${Date.now()}-${Math.random()}`,
      file,
      url: URL.createObjectURL(file),
    }));
    setItems((prev) => [...prev, ...imgs]);
  };

  const move = (i, dir) => {
    setItems((prev) => {
      const next = [...prev];
      const t = i + dir;
      if (t < 0 || t >= next.length) return prev;
      [next[i], next[t]] = [next[t], next[i]];
      return next;
    });
  };

  const build = async () => {
    if (!items.length) return;
    setBusy(true);
    try {
      const pdf = await PDFDocument.create();
      const presets = { A4: [595.28, 841.89], Letter: [612, 792] };
      for (const item of items) {
        let embedded;
        const bytes = await item.file.arrayBuffer();
        if (item.file.type === 'image/png') embedded = await pdf.embedPng(bytes);
        else if (item.file.type === 'image/jpeg') embedded = await pdf.embedJpg(bytes);
        else {
          // Convert WebP/GIF/etc to PNG via canvas
          const bmp = await createImageBitmap(item.file);
          const c = document.createElement('canvas');
          c.width = bmp.width; c.height = bmp.height;
          c.getContext('2d').drawImage(bmp, 0, 0);
          const pngBlob = await new Promise((r) => c.toBlob(r, 'image/png'));
          embedded = await pdf.embedPng(await pngBlob.arrayBuffer());
        }
        if (pageSize === 'Fit') {
          const p = pdf.addPage([embedded.width + margin * 2, embedded.height + margin * 2]);
          p.drawImage(embedded, { x: margin, y: margin, width: embedded.width, height: embedded.height });
        } else {
          const [pw, ph] = presets[pageSize];
          const p = pdf.addPage([pw, ph]);
          const maxW = pw - margin * 2, maxH = ph - margin * 2;
          const scale = Math.min(maxW / embedded.width, maxH / embedded.height);
          const w = embedded.width * scale, h = embedded.height * scale;
          p.drawImage(embedded, { x: (pw - w) / 2, y: (ph - h) / 2, width: w, height: h });
        }
      }
      const bytes = await pdf.save();
      downloadBlob(new Blob([bytes], { type: 'application/pdf' }), 'images-bundle.pdf');
      notify?.(`Created PDF with ${items.length} page${items.length === 1 ? '' : 's'}!`);
    } catch (e) {
      notify?.(`Error: ${e.message}`);
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="canon-workspace is-sidebar-split">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">PDF Options</div>
        <div className="canon-pane-body">
          <FileDrop accept="image/*" multiple onFiles={addFiles} label="Add Images" hint="PNG, JPEG, WebP, GIF" />
          <div>
            <div className="canon-label" style={{ marginBottom: 4 }}>Page Size</div>
            <div className="canon-seg">
              {['A4', 'Letter', 'Fit'].map((s) => (
                <button key={s} className={`canon-seg-btn ${pageSize === s ? 'is-active' : ''}`} onClick={() => setPageSize(s)}>{s}</button>
              ))}
            </div>
          </div>
          <div>
            <div className="canon-label">Margin <span>{margin}pt</span></div>
            <input type="range" min={0} max={72} value={margin} onChange={(e) => setMargin(Number(e.target.value))} className="canon-range" />
          </div>
          <button className="canon-btn canon-btn-primary" disabled={!items.length || busy} onClick={build}>
            <Download size={15} /> {busy ? 'Building...' : `Create PDF (${items.length})`}
          </button>
        </div>
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">Image Sequence ({items.length})</div>
        <div className="canon-pane-body">
          {!items.length ? (
            <div style={{ color: 'var(--muted-fg)', padding: 40, textAlign: 'center' }}>Add one or more images to compile into a clean downloadable PDF.</div>
          ) : (
            <div className="ft-grid ft-grid-3" style={{ border: '1px solid var(--border)' }}>
              {items.map((it, i) => (
                <div key={it.id} style={{ background: 'var(--card)', padding: 10, display: 'flex', flexDirection: 'column', gap: 6 }}>
                  <img src={it.url} alt={it.file.name} style={{ height: 110, width: '100%', objectFit: 'contain', background: 'var(--muted)' }} />
                  <div style={{ fontSize: 12, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{i + 1}. {it.file.name}</div>
                  <div className="canon-row" style={{ gap: 4 }}>
                    <button className="canon-btn canon-btn-sm" onClick={() => move(i, -1)} disabled={i === 0}><ArrowUp size={12} /></button>
                    <button className="canon-btn canon-btn-sm" onClick={() => move(i, 1)} disabled={i === items.length - 1}><ArrowDown size={12} /></button>
                    <button className="canon-btn canon-btn-sm canon-btn-danger" style={{ marginLeft: 'auto' }} onClick={() => setItems((p) => p.filter((_, j) => j !== i))}><Trash2 size={12} /></button>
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

// 2. PDF PAGE NUMBERS
export function PdfPageNumbers({ notify }) {
  const [file, setFile] = useState(null);
  const [pos, setPos] = useState('bottom-center');
  const [format, setFormat] = useState('Page {n} of {total}');
  const [fontSize, setFontSize] = useState(11);
  const [busy, setBusy] = useState(false);

  const stamp = async () => {
    if (!file) return;
    setBusy(true);
    try {
      const pdf = await PDFDocument.load(await file.arrayBuffer());
      const font = await pdf.embedFont(StandardFonts.Helvetica);
      const total = pdf.getPageCount();
      for (let i = 0; i < total; i++) {
        const p = pdf.getPage(i);
        const text = format.replace('{n}', String(i + 1)).replace('{total}', String(total));
        const tw = font.widthOfTextAtSize(text, fontSize);
        const x = pos.includes('left') ? 28 : pos.includes('right') ? p.getWidth() - tw - 28 : p.getWidth() / 2 - tw / 2;
        const y = pos.startsWith('top') ? p.getHeight() - 28 : 20;
        p.drawText(text, { x, y, size: fontSize, font, color: rgb(0.12, 0.18, 0.12) });
      }
      const bytes = await pdf.save();
      downloadBlob(new Blob([bytes], { type: 'application/pdf' }), `numbered-${file.name}`);
      notify?.(`Stamped ${total} pages!`);
    } catch (e) {
      notify?.(`Error: ${e.message}`);
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="canon-workspace is-single">
      <div className="canon-pane">
        <div className="canon-pane-body" style={{ maxWidth: 680 }}>
          <FileDrop accept="application/pdf" onFiles={setFile} label={file ? `Loaded: ${file.name}` : 'Drop a PDF to add page numbers'} />
          <div><label className="canon-label">Format Template</label><input className="canon-input mono" value={format} onChange={(e) => setFormat(e.target.value)} /></div>
          <div>
            <div className="canon-label" style={{ marginBottom: 4 }}>Position</div>
            <div className="canon-grid-3">
              {['top-left', 'top-center', 'top-right', 'bottom-left', 'bottom-center', 'bottom-right'].map((p) => (
                <button key={p} className={`canon-seg-btn ${pos === p ? 'is-active' : ''}`} style={{ border: '1px solid var(--border-strong)' }} onClick={() => setPos(p)}>
                  {p.replace('-', ' ')}
                </button>
              ))}
            </div>
          </div>
          <div><div className="canon-label">Font Size <span>{fontSize}pt</span></div><input type="range" min={7} max={24} value={fontSize} onChange={(e) => setFontSize(Number(e.target.value))} className="canon-range" /></div>
          <button className="canon-btn canon-btn-primary" disabled={!file || busy} onClick={stamp}>
            <Download size={15} /> {busy ? 'Stamping...' : 'Stamp & Download PDF'}
          </button>
        </div>
      </div>
    </div>
  );
}

// 3. PAPER SIZES (Interactive scaled reference)
const PAPER_DATA = [
  ['A0', 'ISO A', 841, 1189], ['A1', 'ISO A', 594, 841], ['A2', 'ISO A', 420, 594],
  ['A3', 'ISO A', 297, 420], ['A4', 'ISO A', 210, 297], ['A5', 'ISO A', 148, 210],
  ['A6', 'ISO A', 105, 148], ['B4', 'ISO B', 250, 353], ['B5', 'ISO B', 176, 250],
  ['Letter', 'US', 215.9, 279.4], ['Legal', 'US', 215.9, 355.6], ['Tabloid', 'US', 279.4, 431.8],
];

export function PaperSizes() {
  const [selected, setSelected] = useState('A4');
  const cur = PAPER_DATA.find((p) => p[0] === selected) || PAPER_DATA[4];
  const [, grp, mmW, mmH] = cur;
  const inW = (mmW / 25.4).toFixed(2);
  const inH = (mmH / 25.4).toFixed(2);
  const px300W = Math.round((mmW / 25.4) * 300);
  const px300H = Math.round((mmH / 25.4) * 300);
  const maxRef = 1189;

  return (
    <div className="canon-workspace">
      <div className="canon-pane canon-pane-card">
        <div className="canon-pane-head">Standard Sizes</div>
        <div className="ft-grid ft-grid-3">
          {PAPER_DATA.map(([name, g, w, h]) => (
            <button
              key={name}
              style={{
                background: selected === name ? 'var(--primary)' : 'var(--card)',
                color: selected === name ? 'var(--primary-fg)' : 'var(--fg)',
                padding: 12,
                textAlign: 'left',
              }}
              onClick={() => setSelected(name)}
            >
              <div style={{ fontSize: 18, fontWeight: 700 }}>{name}</div>
              <div style={{ fontSize: 11, opacity: 0.78 }}>{g} · {w}×{h}mm</div>
            </button>
          ))}
        </div>
      </div>
      <div className="canon-pane">
        <div className="canon-pane-head">{selected} Dimensions ({grp})</div>
        <div className="canon-stats canon-stats-4" style={{ gridTemplateColumns: 'repeat(3, 1fr)' }}>
          <div className="canon-stat"><span className="canon-stat-label">Millimetres</span><span className="canon-stat-val" style={{ fontSize: 15 }}>{mmW} × {mmH}</span></div>
          <div className="canon-stat"><span className="canon-stat-label">Inches</span><span className="canon-stat-val" style={{ fontSize: 15 }}>{inW} × {inH}</span></div>
          <div className="canon-stat"><span className="canon-stat-label">px @ 300 DPI</span><span className="canon-stat-val" style={{ fontSize: 15 }}>{px300W} × {px300H}</span></div>
        </div>
        <div className="canon-pane-body" style={{ alignItems: 'center', justifyContent: 'center' }}>
          <div style={{ position: 'relative', width: 220, height: 310, border: '1px dashed var(--border-strong)', background: 'var(--muted)', display: 'flex', alignItems: 'flex-end', justifyContent: 'flex-start' }}>
            <div style={{ position: 'absolute', top: 6, right: 6, fontSize: 10, color: 'var(--muted-fg)' }}>A0 ref</div>
            <div
              style={{
                width: `${(mmW / maxRef) * 310}px`,
                height: `${(mmH / maxRef) * 310}px`,
                minWidth: 22,
                minHeight: 30,
                background: 'var(--primary)',
                border: '1px solid var(--fg)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                color: 'var(--primary-fg)',
                fontWeight: 700,
                fontSize: 12,
                transition: 'all 180ms ease',
              }}
            >
              {selected}
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
