import { X, Shield, HardDrive, Trash2, Sparkles, Check } from 'lucide-react';
import { TAPES, THEMES, TOOLS } from '../data/registry';
import { MASCOT_IMG } from '../assets/images';

export function Modals({
  activeModal,
  closeModal,
  mode,
  setMode,
  theme,
  setTheme,
  monoFont,
  setMonoFont,
  hideHeroArt,
  setHideHeroArt,
  tapeId,
  setTapeId,
  storageEnabled,
  setStorageEnabled,
  clearAllData,
  notify,
}) {
  if (!activeModal) return null;

  return (
    <div className="ft-modal-backdrop" onClick={closeModal}>
      <div className="ft-modal" onClick={(e) => e.stopPropagation()} role="dialog" aria-modal="true">
        <div className="ft-modal-head">
          <div className="ft-modal-title">
            {activeModal === 'settings' && (
              <>Settings <span className="ft-modal-sub">Appearance & Privacy</span></>
            )}
            {activeModal === 'about' && (
              <>About <span className="ft-modal-sub">fahmtools v1.0.0</span></>
            )}
            {activeModal === 'privacy' && (
              <>Privacy <span className="ft-modal-sub">Zero data collected</span></>
            )}
            {activeModal === 'whatsnew' && (
              <>What's new? <span className="ft-modal-sub">v1.0.0 Release</span></>
            )}
          </div>
          <button className="ft-icon-btn" onClick={closeModal} aria-label="Close modal">
            <X size={18} />
          </button>
        </div>

        <div className="ft-modal-body">
          {activeModal === 'settings' && (
            <>
              <div>
                <div className="canon-label" style={{ marginBottom: 6 }}>Display Mode</div>
                <div className="canon-seg">
                  {['light', 'dark'].map((m) => (
                    <button
                      key={m}
                      className={`canon-seg-btn ${mode === m ? 'is-active' : ''}`}
                      onClick={() => setMode(m)}
                    >
                      {m === 'light' ? 'Light Paper' : 'Dark Ink'}
                    </button>
                  ))}
                </div>
              </div>

              <div>
                <div className="canon-label" style={{ marginBottom: 6 }}>Colour Palette</div>
                <div className="ft-theme-swatches">
                  {THEMES.map((th) => {
                    const preview = mode === 'dark' ? th.dark : th.light;
                    return (
                      <button
                        key={th.id}
                        className={`ft-theme-swatch ${theme === th.id ? 'is-active' : ''}`}
                        onClick={() => setTheme(th.id)}
                      >
                        <div className="ft-theme-swatch-bars">
                          {preview.map((c, i) => (
                            <span key={i} style={{ background: c }} />
                          ))}
                        </div>
                        <span>{th.name}</span>
                      </button>
                    );
                  })}
                </div>
              </div>

              <div className="canon-grid-2">
                <div>
                  <div className="canon-label" style={{ marginBottom: 6 }}>Monospace Font</div>
                  <div className="canon-seg">
                    <button
                      className={`canon-seg-btn ${monoFont === 'plex' ? 'is-active' : ''}`}
                      onClick={() => setMonoFont('plex')}
                    >
                      IBM Plex Mono
                    </button>
                    <button
                      className={`canon-seg-btn ${monoFont === 'system' ? 'is-active' : ''}`}
                      onClick={() => setMonoFont('system')}
                    >
                      System
                    </button>
                  </div>
                </div>
                <div>
                  <div className="canon-label" style={{ marginBottom: 6 }}>Hero Artwork</div>
                  <div className="canon-seg">
                    <button
                      className={`canon-seg-btn ${!hideHeroArt ? 'is-active' : ''}`}
                      onClick={() => setHideHeroArt(false)}
                    >
                      Show Art
                    </button>
                    <button
                      className={`canon-seg-btn ${hideHeroArt ? 'is-active' : ''}`}
                      onClick={() => setHideHeroArt(true)}
                    >
                      Hide Art
                    </button>
                  </div>
                </div>
              </div>

              <div>
                <div className="canon-label" style={{ marginBottom: 6 }}>Collapsed Sidebar Tape</div>
                <div className="canon-seg">
                  {TAPES.map((tp) => (
                    <button
                      key={tp.id}
                      className={`canon-seg-btn ${tapeId === tp.id ? 'is-active' : ''}`}
                      onClick={() => setTapeId(tp.id)}
                    >
                      {tp.name}
                    </button>
                  ))}
                </div>
              </div>

              <div style={{ border: '1px solid var(--border-strong)', background: 'var(--bg)', padding: 14 }}>
                <div className="canon-row-between">
                  <div>
                    <div style={{ fontWeight: 700, display: 'flex', alignItems: 'center', gap: 6 }}>
                      <HardDrive size={15} style={{ color: 'var(--primary)' }} />
                      LocalStorage ({storageEnabled ? 'On' : 'Off'})
                    </div>
                    <div style={{ fontSize: 13, color: 'var(--muted-fg)' }}>
                      Save theme, starred tools, and markdown drafts strictly inside this browser.
                    </div>
                  </div>
                  <div className="canon-row">
                    <button
                      className={`canon-btn ${storageEnabled ? '' : 'canon-btn-primary'}`}
                      onClick={() => {
                        const next = !storageEnabled;
                        setStorageEnabled(next);
                        notify(next ? 'LocalStorage enabled' : 'LocalStorage disabled');
                      }}
                    >
                      {storageEnabled ? 'Turn Off' : 'Enable'}
                    </button>
                    <button className="canon-btn canon-btn-danger" onClick={clearAllData}>
                      <Trash2 size={14} /> Clear
                    </button>
                  </div>
                </div>
              </div>
            </>
          )}

          {activeModal === 'about' && (
            <>
              <div style={{ display: 'flex', alignItems: 'center', gap: 16 }}>
                <div className="ft-brand-avatar" style={{ width: 64, height: 64 }}>
                  <img src={MASCOT_IMG} alt="fahmtools mascot" />
                </div>
                <div>
                  <h2 style={{ margin: 0, fontSize: 28, fontStyle: 'italic' }}>fahmtools</h2>
                  <p style={{ margin: '2px 0 0', color: 'var(--muted-fg)' }}>
                    {TOOLS.length} local-only browser utilities. Zero accounts, zero ads, zero servers.
                  </p>
                </div>
              </div>
              <p style={{ margin: 0, lineHeight: 1.55 }}>
                <strong>fahmtools</strong> is an indie digital toolkit inspired by{' '}
                <em>delphitools</em> — built around a sharp, high-density printshop stationery
                interface where every tool runs directly inside your browser tab using native Web APIs
                and transparent client-side libraries.
              </p>
              <div className="canon-stats">
                <div className="canon-stat">
                  <span className="canon-stat-label">Working Tools</span>
                  <span className="canon-stat-val">{TOOLS.length}</span>
                </div>
                <div className="canon-stat">
                  <span className="canon-stat-label">Backend Uploads</span>
                  <span className="canon-stat-val">0 bytes</span>
                </div>
                <div className="canon-stat">
                  <span className="canon-stat-label">Trackers</span>
                  <span className="canon-stat-val">None</span>
                </div>
                <div className="canon-stat">
                  <span className="canon-stat-label">Libraries</span>
                  <span className="canon-stat-val" style={{ fontSize: 13 }}>React · pdf-lib · QRCode · JsBarcode</span>
                </div>
              </div>
            </>
          )}

          {activeModal === 'privacy' && (
            <>
              <div style={{ display: 'flex', alignItems: 'center', gap: 10, color: 'var(--primary)' }}>
                <Shield size={26} />
                <h2 style={{ margin: 0, fontSize: 24 }}>Privacy Policy: Nothing leaves your device.</h2>
              </div>
              <ul style={{ margin: 0, paddingLeft: 20, display: 'flex', flexDirection: 'column', gap: 8, lineHeight: 1.5 }}>
                <li>Every image, PDF, JSON document, password, JWT, and file is processed strictly in your browser memory.</li>
                <li>There are no accounts, no cookies, no analytics beacons, and no telemetry.</li>
                <li>Preferences and starred tools are saved locally via opt-in <code>localStorage</code>. You can clear everything in one click inside Settings.</li>
                <li>External font stylesheets (Google Fonts) may be loaded by your browser; all tool computation works offline once loaded.</li>
              </ul>
            </>
          )}

          {activeModal === 'whatsnew' && (
            <>
              <div style={{ display: 'flex', alignItems: 'center', gap: 8, color: 'var(--primary)' }}>
                <Sparkles size={20} />
                <strong style={{ fontSize: 18 }}>fahmtools v1.0.0 — Opening Day!</strong>
              </div>
              <div className="canon-stack" style={{ border: '1px solid var(--border)' }}>
                {[
                  ['3 Full Suites', 'Strata (Canvas Image Editor), Folio (PDF Studio with pdf-lib), and Forma (Universal Converter, Hex & Checksums).'],
                  ['52 Utility Tools', 'Every single card on the homepage works 100% locally — colour, images, social, typography, PDF, dev tools, codes, security, calculators, and nerd tools.'],
                  ['Canon Stationery UI', '5 colour palettes, Light & Dark modes, collapsible tape sidebar, smart file-drop omnibox, Ctrl+K quick search, and downloadable PNG stickers.'],
                  ['Workflows', 'Chain multi-step tools together with curated presets and a custom First → Then → Finally builder.'],
                ].map(([title, desc]) => (
                  <div key={title} className="canon-block" style={{ padding: '10px 14px' }}>
                    <div style={{ fontWeight: 700, display: 'flex', alignItems: 'center', gap: 6 }}>
                      <Check size={14} style={{ color: 'var(--primary)' }} /> {title}
                    </div>
                    <div style={{ fontSize: 14, color: 'var(--muted-fg)' }}>{desc}</div>
                  </div>
                ))}
              </div>
            </>
          )}
        </div>

        <div className="ft-modal-foot">
          <button className="canon-btn canon-btn-primary" onClick={closeModal}>
            Done
          </button>
        </div>
      </div>
    </div>
  );
}
