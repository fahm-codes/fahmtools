import { useMemo, useRef, useState } from 'react';
import {
  Search, Upload, ClipboardPaste, Dices, Shuffle, ChevronRight,
  Workflow, Star, Globe, Download, Sparkles
} from 'lucide-react';
import {
  CATEGORIES, GREATEST_HITS, HERO_ARTS, STICKERS, SUITES, TOOLS, TOOL_MAP
} from '../data/registry';
import { detectFileKind, downloadStickerPng, suggestedToolsForKind } from '../utils/helpers';
import { ToolIcon } from './ToolIcon';

export function HomeView({
  navigate,
  starred,
  toggleStar,
  heroArtIndex,
  shuffleHeroArt,
  hideHeroArt,
  onFileHandoff,
  openModal,
  notify,
  heroSearchRef,
}) {
  const [query, setQuery] = useState('');
  const [dragging, setDragging] = useState(false);
  const [droppedFile, setDroppedFile] = useState(null);
  const fileInputRef = useRef(null);

  const heroArt = HERO_ARTS[heroArtIndex % HERO_ARTS.length];

  const matches = useMemo(() => {
    const q = query.trim().toLowerCase();
    if (!q) return [];
    return TOOLS.filter(
      (t) =>
        t.name.toLowerCase().includes(q) ||
        t.desc.toLowerCase().includes(q) ||
        t.category.toLowerCase().includes(q) ||
        (t.keywords || []).some((k) => k.toLowerCase().includes(q))
    );
  }, [query]);

  const handleFile = (file) => {
    if (!file) return;
    const kind = detectFileKind(file);
    const targets = suggestedToolsForKind(kind).map((id) => TOOL_MAP[id]).filter(Boolean);
    setDroppedFile({ file, kind, targets });
    onFileHandoff(file);
    notify(`Loaded ${file.name} — pick a tool below`);
  };

  const handlePaste = async () => {
    try {
      const text = await navigator.clipboard.readText();
      if (!text) {
        notify('Clipboard is empty');
        return;
      }
      const trimmed = text.trim();
      if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
        onFileHandoff(null, trimmed);
        navigate({ type: 'tool', id: 'json-formatter' });
        notify('Opened pasted JSON in JSON Formatter');
      } else if (/^#[0-9a-fA-F]{3,6}$/.test(trimmed)) {
        onFileHandoff(null, trimmed);
        navigate({ type: 'tool', id: 'colour-converter' });
        notify('Opened pasted colour in Colour Converter');
      } else if (trimmed.split('.').length === 3 && trimmed.startsWith('eyJ')) {
        onFileHandoff(null, trimmed);
        navigate({ type: 'tool', id: 'jwt-decoder' });
        notify('Opened pasted token in JWT Decoder');
      } else {
        setQuery(trimmed.slice(0, 60));
      }
    } catch {
      notify('Paste blocked by browser — try Ctrl+V in the box');
      heroSearchRef.current?.focus();
    }
  };

  const feelLucky = () => {
    const pick = TOOLS[Math.floor(Math.random() * TOOLS.length)];
    navigate({ type: 'tool', id: pick.id });
  };

  const renderToolCard = (tool) => {
    const isStar = starred.includes(tool.id);
    return (
      <div
        key={tool.id}
        className="ft-tool-card"
        role="button"
        tabIndex={0}
        onClick={() => navigate({ type: 'tool', id: tool.id })}
        onKeyDown={(e) => {
          if (e.key === 'Enter' || e.key === ' ') {
            e.preventDefault();
            navigate({ type: 'tool', id: tool.id });
          }
        }}
      >
        <div className="ft-tool-card-bg-icon">
          <ToolIcon name={tool.icon} size={74} strokeWidth={1.2} />
        </div>
        <div className="ft-tool-card-top">
          <span className="ft-tool-card-icon">
            <ToolIcon name={tool.icon} size={20} />
          </span>
          <button
            className={`ft-tool-card-star ${isStar ? 'is-starred' : ''}`}
            title={isStar ? 'Unstar tool' : 'Star tool'}
            onClick={(e) => {
              e.stopPropagation();
              toggleStar(tool.id);
            }}
          >
            <Star size={14} fill={isStar ? '#c98a09' : 'none'} />
          </button>
        </div>
        <div className="ft-tool-card-title">{tool.name}</div>
        <div className="ft-tool-card-desc">{tool.desc}</div>
      </div>
    );
  };

  return (
    <div>
      {/* HERO */}
      <section className="ft-hero">
        <div className="ft-hero-pattern" aria-hidden="true" />

        <button className="ft-whats-new" onClick={() => openModal('whatsnew')}>
          what's new? <ChevronRight size={14} />
        </button>

        {!hideHeroArt && (
          <div className="ft-hero-art-wrap">
            <div className="ft-hero-art-box">
              <img src={heroArt.src} alt="fahmtools editorial illustration" />
              <div className="ft-hero-wordmark-badge">{heroArt.badge}</div>
            </div>
          </div>
        )}

        {/* Primary Smart Omnibox / Dropzone */}
        <div
          className={`ft-omnibox ${dragging ? 'is-dragging' : ''}`}
          onDragOver={(e) => {
            e.preventDefault();
            setDragging(true);
          }}
          onDragLeave={() => setDragging(false)}
          onDrop={(e) => {
            e.preventDefault();
            setDragging(false);
            const file = e.dataTransfer.files?.[0];
            if (file) handleFile(file);
          }}
        >
          <div className="ft-omnibox-input-row">
            <Search size={20} style={{ color: 'var(--primary)', flexShrink: 0 }} />
            <input
              ref={heroSearchRef}
              id="hero-omnibox-input"
              type="text"
              placeholder="Drop a file, search for a tool, paste in text"
              value={query}
              onChange={(e) => {
                setQuery(e.target.value);
                if (e.target.value) setDroppedFile(null);
              }}
              onKeyDown={(e) => {
                if (e.key === 'Enter' && matches.length > 0) {
                  navigate({ type: 'tool', id: matches[0].id });
                }
              }}
              onPaste={(e) => {
                const file = e.clipboardData.files?.[0];
                if (file) {
                  e.preventDefault();
                  handleFile(file);
                }
              }}
            />
            {query && (
              <button
                className="canon-btn canon-btn-sm"
                onClick={() => setQuery('')}
              >
                Clear
              </button>
            )}
          </div>

          {query.trim() ? (
            <div className="ft-omnibox-results">
              <div className="ft-omnibox-results-head">
                Matches · {matches.length}
              </div>
              {matches.length === 0 ? (
                <div style={{ padding: 16, fontSize: 15, color: 'var(--muted-fg)', textAlign: 'center' }}>
                  No tools match "{query}". Try "json", "pdf", "qr", or "colour".
                </div>
              ) : (
                <div className="ft-omnibox-match-grid">
                  {matches.map((t) => (
                    <button
                      key={t.id}
                      className="ft-omnibox-match"
                      onClick={() => navigate({ type: 'tool', id: t.id })}
                    >
                      <span style={{ color: 'var(--primary)', display: 'flex' }}>
                        <ToolIcon name={t.icon} size={18} />
                      </span>
                      <span style={{ minWidth: 0 }}>
                        <div className="ft-omnibox-match-title">{t.name}</div>
                        <div className="ft-omnibox-match-desc">{t.desc}</div>
                      </span>
                    </button>
                  ))}
                </div>
              )}
            </div>
          ) : droppedFile ? (
            <div className="ft-omnibox-results">
              <div className="ft-omnibox-results-head" style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                <span>Open "{droppedFile.file.name}" ({droppedFile.kind}) in:</span>
                <button onClick={() => setDroppedFile(null)} style={{ color: 'var(--primary)', fontWeight: 700 }}>
                  Dismiss
                </button>
              </div>
              <div className="ft-omnibox-match-grid">
                {droppedFile.targets.map((t) => (
                  <button
                    key={t.id}
                    className="ft-omnibox-match"
                    onClick={() => navigate({ type: 'tool', id: t.id })}
                  >
                    <span style={{ color: 'var(--primary)', display: 'flex' }}>
                      <ToolIcon name={t.icon} size={18} />
                    </span>
                    <span style={{ minWidth: 0 }}>
                      <div className="ft-omnibox-match-title">{t.name}</div>
                      <div className="ft-omnibox-match-desc">{t.desc}</div>
                    </span>
                  </button>
                ))}
              </div>
            </div>
          ) : (
            <div className="ft-omnibox-actions">
              <button className="ft-omnibox-action" onClick={() => fileInputRef.current?.click()}>
                <Upload size={15} /> Choose a file
              </button>
              <button className="ft-omnibox-action" onClick={handlePaste}>
                <ClipboardPaste size={15} /> Paste from clipboard
              </button>
              <button className="ft-omnibox-action" onClick={feelLucky}>
                <Dices size={15} /> I'm feeling lucky
              </button>
            </div>
          )}

          <input
            ref={fileInputRef}
            type="file"
            style={{ display: 'none' }}
            onChange={(e) => {
              handleFile(e.target.files?.[0]);
              e.target.value = '';
            }}
          />
        </div>

        {!hideHeroArt && (
          <div className="ft-omnibox-meta">
            <span>{heroArt.credit}</span>
            <button className="ft-meta-btn" onClick={shuffleHeroArt}>
              <Shuffle size={12} /> shuffle
            </button>
          </div>
        )}

        <div className="ft-hero-links">
          <button className="ft-hero-link" onClick={() => navigate({ type: 'workflows' })}>
            <Workflow size={17} /> Workflows
          </button>
          <button className="ft-hero-link" onClick={() => openModal('settings')}>
            <Sparkles size={17} /> Themes
          </button>
        </div>

        <h1 className="ft-hero-tagline">
          A collection of small, low stakes and low effort tools.
        </h1>

        <button className="ft-hero-pill" onClick={() => openModal('about')}>
          <Globe size={13} /> {TOOLS.length} tools · runs 100% locally in your browser
        </button>

        <p className="ft-hero-manifesto">
          <strong>No logins, no paywalls, no data collection, forever.</strong>
          <br />
          Inspired by delphitools. Built for speed, privacy, and curiosity.
          <br />
          Long live the handmade web.
        </p>
      </section>

      {/* GREATEST HITS */}
      <section className="ft-section">
        <div className="ft-section-head">
          <span className="ft-section-head-left">
            Greatest Hits <ChevronRight size={13} />
          </span>
          <span className="ft-section-head-count">3 picks</span>
        </div>
        <div className="ft-grid ft-grid-3">
          {GREATEST_HITS.map((id) => TOOL_MAP[id]).filter(Boolean).map(renderToolCard)}
        </div>
      </section>

      {/* SUITES */}
      <section className="ft-section">
        <div className="ft-section-head">
          <span className="ft-section-head-left">
            Suites <ChevronRight size={13} />
          </span>
          <span className="ft-section-head-count">{SUITES.length} full apps</span>
        </div>
        <div className="ft-grid ft-grid-2">
          {SUITES.map((s) => (
            <button
              key={s.id}
              className="ft-suite-card"
              style={{ '--suite-color': s.color, '--suite-tint': s.tint }}
              onClick={() => navigate({ type: 'tool', id: s.id })}
            >
              <div className="ft-suite-rail">
                <span className="ft-suite-rail-text">{s.name}</span>
              </div>
              <div className="ft-suite-body">
                <div className="ft-suite-watermark" aria-hidden="true">
                  {s.watermark.split('\n').map((ln, i) => (
                    <div key={i}>{ln}</div>
                  ))}
                </div>
                <div className="ft-suite-content">
                  <div className="ft-suite-title-row">
                    <ToolIcon name={s.icon} size={22} />
                    <span className="ft-suite-name">{s.name}</span>
                  </div>
                  <p className="ft-suite-desc">{s.desc}</p>
                  <div className="ft-suite-tags">
                    {s.tags.map((tg) => (
                      <span key={tg} className="ft-suite-tag">{tg}</span>
                    ))}
                  </div>
                </div>
                <div className="ft-suite-marquee">
                  <div className="ft-suite-marquee-track">
                    {Array.from({ length: 8 }).map((_, i) => (
                      <span key={i} style={{ marginRight: 24 }}>★ {s.marquee}</span>
                    ))}
                  </div>
                </div>
              </div>
            </button>
          ))}
          <div className="ft-suite-filler">
            <ToolIcon name="Compass" size={28} />
            <strong style={{ color: 'var(--fg)', fontSize: 17 }}>More Suites Soon?</strong>
            <span style={{ fontSize: 13 }}>Every tool runs right here, offline-ready.</span>
            <button
              className="canon-btn canon-btn-sm"
              style={{ marginTop: 4 }}
              onClick={() => navigate({ type: 'workflows' })}
            >
              Build a Workflow
            </button>
          </div>
        </div>
      </section>

      {/* CATEGORY GRIDS */}
      {CATEGORIES.map((cat) => {
        const list = TOOLS.filter((t) => t.category === cat.id);
        return (
          <section className="ft-section" key={cat.id} id={`cat-${cat.id}`}>
            <div className="ft-section-head">
              <span className="ft-section-head-left">
                <ToolIcon name={cat.icon} size={14} />
                {cat.name}
                <ChevronRight size={13} />
              </span>
              <span className="ft-section-head-count">{list.length} tools</span>
            </div>
            <div className="ft-grid ft-grid-4">
              {list.map(renderToolCard)}
            </div>
          </section>
        );
      })}

      {/* DIE-CUT STICKERS */}
      <section className="ft-stickers-section">
        <div className="ft-stickers-head">
          <h2>Stickers</h2>
          <p>Free for the taking. Peel one off and it'll download a high-res PNG for you to print it yourself!</p>
        </div>
        <div className="ft-stickers-row">
          {STICKERS.map((st) => (
            <button
              key={st.id}
              className="ft-sticker-btn"
              style={{ transform: `rotate(${st.rotate})` }}
              title={`Download ${st.filename}`}
              onClick={() => {
                downloadStickerPng(st);
                notify(`Peeled off "${st.title}" sticker!`);
              }}
            >
              <div
                className={`ft-sticker-badge ${st.shape === 'badge' ? 'ft-sticker-round' : ''}`}
                style={{
                  background: st.bg,
                  color: st.fg,
                  width: st.shape === 'badge' ? 142 : 196,
                  height: st.shape === 'badge' ? 142 : 98,
                  flexDirection: 'column',
                  gap: 4,
                  border: '6px solid #fffdf7',
                  boxShadow: `inset 0 0 0 2px ${st.accent}`,
                }}
              >
                <span style={{ fontStyle: 'italic', fontSize: 16 }}>{st.title}</span>
                <span
                  style={{
                    fontSize: 10,
                    fontFamily: 'var(--font-active-mono)',
                    letterSpacing: '0.08em',
                    textTransform: 'uppercase',
                    color: st.accent,
                    display: 'inline-flex',
                    alignItems: 'center',
                    gap: 4,
                  }}
                >
                  <Download size={10} /> {st.subtitle}
                </span>
              </div>
            </button>
          ))}
        </div>
      </section>
    </div>
  );
}
