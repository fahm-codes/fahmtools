import { useRef, useState } from 'react';
import { Copy, Check, Download, Upload } from 'lucide-react';
import { copyText, downloadStickerPng } from '../utils/helpers';

export function ActionBar({ onDownload, downloadLabel = 'Download', copyValue, copyLabel = 'Copy', disabled = false, notify }) {
  const [copied, setCopied] = useState(false);

  const handleCopy = async () => {
    if (disabled || copyValue == null) return;
    const ok = await copyText(String(copyValue));
    if (ok) {
      setCopied(true);
      notify?.('Copied to clipboard');
      setTimeout(() => setCopied(false), 1500);
    }
  };

  return (
    <div className="canon-action-bar" style={{ gridTemplateColumns: onDownload && copyValue != null ? '1fr 1fr' : '1fr' }}>
      {onDownload && (
        <button className="canon-action-btn" onClick={onDownload} disabled={disabled}>
          <Download size={16} /> {downloadLabel}
        </button>
      )}
      {copyValue != null && (
        <button
          className={`canon-action-btn is-primary ${copied ? 'is-copied' : ''}`}
          onClick={handleCopy}
          disabled={disabled}
        >
          {copied ? <Check size={16} /> : <Copy size={16} />}
          {copied ? 'Copied!' : copyLabel}
        </button>
      )}
    </div>
  );
}

export function FileDrop({ accept, multiple = false, onFiles, label = 'Drop a file here, or click to browse', hint = 'Processed locally in your browser' }) {
  const [dragging, setDragging] = useState(false);
  const inputRef = useRef(null);

  return (
    <div
      className={`canon-dropzone ${dragging ? 'is-dragging' : ''}`}
      onClick={() => inputRef.current?.click()}
      onDragOver={(e) => {
        e.preventDefault();
        setDragging(true);
      }}
      onDragLeave={() => setDragging(false)}
      onDrop={(e) => {
        e.preventDefault();
        setDragging(false);
        const files = Array.from(e.dataTransfer.files || []);
        if (files.length) onFiles(multiple ? files : files[0]);
      }}
    >
      <Upload size={24} style={{ color: 'var(--primary)' }} />
      <strong style={{ color: 'var(--fg)', fontSize: 16 }}>{label}</strong>
      <span style={{ fontSize: 12 }}>{hint}</span>
      <input
        ref={inputRef}
        type="file"
        accept={accept}
        multiple={multiple}
        style={{ display: 'none' }}
        onChange={(e) => {
          const files = Array.from(e.target.files || []);
          if (files.length) onFiles(multiple ? files : files[0]);
          e.target.value = '';
        }}
      />
    </div>
  );
}

export function ToolSticker({ tool, notify }) {
  const sticker = {
    title: `${tool.name}`,
    subtitle: 'fahmtools · local',
    bg: '#1e6626',
    fg: '#faf5e6',
    accent: '#c2ad61',
    shape: 'rect',
    filename: `fahmtools-${tool.id}.png`,
  };
  return (
    <div
      className="canon-block"
      style={{ alignItems: 'center', padding: '18px 16px', background: 'var(--bg)', gap: 8 }}
    >
      <button
        className="ft-sticker-btn"
        style={{ transform: 'rotate(-1.5deg)' }}
        onClick={() => {
          downloadStickerPng(sticker);
          notify?.(`Downloaded ${sticker.filename}`);
        }}
      >
        <div
          className="ft-sticker-badge"
          style={{
            background: sticker.bg,
            color: sticker.fg,
            outline: `2px solid ${sticker.accent}`,
            outlineOffset: -6,
            padding: '8px 16px',
            flexDirection: 'column',
            gap: 2,
          }}
        >
          <span style={{ fontStyle: 'italic', fontSize: 15 }}>{tool.name}</span>
          <span style={{ fontFamily: 'var(--font-active-mono)', fontSize: 9, letterSpacing: '0.08em', color: sticker.accent }}>
            FAHMTOOLS · LOCAL
          </span>
        </div>
      </button>
      <span style={{ fontSize: 12, color: 'var(--muted-fg)' }}>
        Have a sticker! Peel it off to download.
      </span>
    </div>
  );
}
