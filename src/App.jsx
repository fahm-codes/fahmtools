import { useCallback, useEffect, useRef, useState } from 'react';
import { HERO_ARTS, TAPES, TOOL_MAP } from './data/registry';
import { Shell } from './components/Shell';
import { HomeView } from './components/HomeView';
import { WorkflowsView } from './components/WorkflowsView';
import { Modals } from './components/Modals';
import { ToolHost } from './tools/ToolHost';

const STORAGE_KEY = 'fahmtools_prefs_v1';

function parseHash() {
  const raw = window.location.hash.replace(/^#\/?/, '').trim();
  if (!raw) return { type: 'home' };
  if (raw === 'workflows') return { type: 'workflows' };
  if (raw.startsWith('tools/')) {
    const id = raw.slice(6);
    if (TOOL_MAP[id]) return { type: 'tool', id };
  }
  return { type: 'home' };
}

function loadPrefs() {
  try {
    const enabled = localStorage.getItem('fahmtools_storage_on') === '1';
    if (!enabled) return { storageEnabled: false };
    const saved = JSON.parse(localStorage.getItem(STORAGE_KEY) || '{}');
    return { storageEnabled: true, ...saved };
  } catch {
    return { storageEnabled: false };
  }
}

export default function App() {
  const initial = loadPrefs();
  const [route, setRoute] = useState(parseHash);
  const [mode, setMode] = useState(initial.mode || 'light');
  const [theme, setTheme] = useState(initial.theme || 'forest');
  const [monoFont, setMonoFont] = useState(initial.monoFont || 'plex');
  const [hideHeroArt, setHideHeroArt] = useState(Boolean(initial.hideHeroArt));
  const [heroArtIndex, setHeroArtIndex] = useState(0);
  const [tapeId, setTapeId] = useState(initial.tapeId || 'stripes');
  const [sidebarCollapsed, setSidebarCollapsed] = useState(false);
  const [starred, setStarred] = useState(Array.isArray(initial.starred) ? initial.starred : []);
  const [storageEnabled, setStorageEnabled] = useState(Boolean(initial.storageEnabled));
  const [activeModal, setActiveModal] = useState(null);
  const [toast, setToast] = useState(null);

  // Handoff state when dropping files/text from homepage omnibox
  const [handoffFile, setHandoffFile] = useState(null);
  const [handoffText, setHandoffText] = useState('');

  const sidebarSearchRef = useRef(null);
  const heroSearchRef = useRef(null);
  const toastTimer = useRef(null);

  const notify = useCallback((msg) => {
    setToast(msg);
    if (toastTimer.current) clearTimeout(toastTimer.current);
    toastTimer.current = setTimeout(() => setToast(null), 2600);
  }, []);

  // Apply theme classes to <html>
  useEffect(() => {
    const html = document.documentElement;
    html.classList.remove('light', 'dark');
    html.classList.add(mode);
    html.setAttribute('data-theme', theme);
    html.setAttribute('data-mono', monoFont);
  }, [mode, theme, monoFont]);

  // Persist prefs only if opted in
  useEffect(() => {
    try {
      if (storageEnabled) {
        localStorage.setItem('fahmtools_storage_on', '1');
        localStorage.setItem(
          STORAGE_KEY,
          JSON.stringify({ mode, theme, monoFont, hideHeroArt, tapeId, starred })
        );
      } else {
        localStorage.removeItem('fahmtools_storage_on');
      }
    } catch {
      // Ignore storage errors in private contexts
    }
  }, [storageEnabled, mode, theme, monoFont, hideHeroArt, tapeId, starred]);

  // Hash routing sync
  useEffect(() => {
    const onHash = () => setRoute(parseHash());
    window.addEventListener('hashchange', onHash);
    return () => window.removeEventListener('hashchange', onHash);
  }, []);

  const navigate = useCallback((next) => {
    const hash =
      next.type === 'home'
        ? '#/'
        : next.type === 'workflows'
        ? '#/workflows'
        : `#/tools/${next.id}`;
    window.location.hash = hash;
    setRoute(next);
    document.getElementById('ft-scroll-root')?.scrollTo({ top: 0, behavior: 'instant' });
  }, []);

  // Update page title dynamically
  useEffect(() => {
    if (route.type === 'home') document.title = 'fahmtools — indie digital toolkit';
    else if (route.type === 'workflows') document.title = 'Workflows | fahmtools';
    else document.title = `${TOOL_MAP[route.id]?.name || 'Tool'} | fahmtools`;
  }, [route]);

  // Ctrl+K focuses hero omnibox on home, or sidebar search on tool pages (matching delphi.tools!)
  useEffect(() => {
    const onKey = (e) => {
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        if (route.type === 'home' && heroSearchRef.current) {
          document.getElementById('ft-scroll-root')?.scrollTo({ top: 0, behavior: 'smooth' });
          heroSearchRef.current.focus();
          heroSearchRef.current.select();
        } else {
          setSidebarCollapsed(false);
          setTimeout(() => {
            sidebarSearchRef.current?.focus();
            sidebarSearchRef.current?.select();
          }, 30);
        }
      } else if (e.key === 'Escape' && activeModal) {
        setActiveModal(null);
      }
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [route.type, activeModal]);

  const toggleStar = (id) => {
    setStarred((prev) =>
      prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id]
    );
  };

  const shuffleTape = () => {
    const idx = TAPES.findIndex((t) => t.id === tapeId);
    const next = TAPES[(idx + 1) % TAPES.length];
    setTapeId(next.id);
    notify(`Tape: ${next.name}`);
  };

  const clearAllData = () => {
    try {
      localStorage.removeItem(STORAGE_KEY);
      localStorage.removeItem('fahmtools_storage_on');
    } catch { /* ignore */ }
    setStorageEnabled(false);
    setStarred([]);
    setMode('light');
    setTheme('forest');
    setMonoFont('plex');
    setHideHeroArt(false);
    notify('Cleared local settings & starred tools');
  };

  return (
    <>
      <Shell
        route={route}
        navigate={navigate}
        mode={mode}
        toggleMode={() => setMode((m) => (m === 'dark' ? 'light' : 'dark'))}
        sidebarCollapsed={sidebarCollapsed}
        setSidebarCollapsed={setSidebarCollapsed}
        tapeId={tapeId}
        shuffleTape={shuffleTape}
        starred={starred}
        toggleStar={toggleStar}
        openModal={setActiveModal}
        sidebarSearchRef={sidebarSearchRef}
      >
        {route.type === 'home' && (
          <HomeView
            navigate={navigate}
            starred={starred}
            toggleStar={toggleStar}
            heroArtIndex={heroArtIndex}
            shuffleHeroArt={() => setHeroArtIndex((i) => (i + 1) % HERO_ARTS.length)}
            hideHeroArt={hideHeroArt}
            onFileHandoff={(file, text = '') => {
              setHandoffFile(file || null);
              setHandoffText(text || '');
            }}
            openModal={setActiveModal}
            notify={notify}
            heroSearchRef={heroSearchRef}
          />
        )}
        {route.type === 'workflows' && (
          <WorkflowsView navigate={navigate} notify={notify} />
        )}
        {route.type === 'tool' && (
          <ToolHost
            id={route.id}
            handoffFile={handoffFile}
            handoffText={handoffText}
            notify={notify}
            navigate={navigate}
          />
        )}
      </Shell>

      <Modals
        activeModal={activeModal}
        closeModal={() => setActiveModal(null)}
        mode={mode}
        setMode={setMode}
        theme={theme}
        setTheme={setTheme}
        monoFont={monoFont}
        setMonoFont={setMonoFont}
        hideHeroArt={hideHeroArt}
        setHideHeroArt={setHideHeroArt}
        tapeId={tapeId}
        setTapeId={setTapeId}
        storageEnabled={storageEnabled}
        setStorageEnabled={setStorageEnabled}
        clearAllData={clearAllData}
        notify={notify}
      />

      {toast && <div className="ft-toast" role="status">{toast}</div>}
    </>
  );
}
