import { useEffect, useMemo, useRef, useState } from 'react';
import {
  Search, ChevronRight, ArrowLeft, Star, Sun, Moon, Menu, X,
  Workflow, Info, Settings, Shield, Shuffle, PanelLeftOpen, PanelLeftClose, Home
} from 'lucide-react';
import { CATEGORIES, SUITES, TOOLS, TOOL_MAP, SUITE_MAP } from '../data/registry';
import { MASCOT_IMG } from '../assets/images';
import { ToolIcon } from './ToolIcon';

export function Shell({
  route,
  navigate,
  mode,
  toggleMode,
  sidebarCollapsed,
  setSidebarCollapsed,
  tapeId,
  shuffleTape,
  starred,
  toggleStar,
  openModal,
  sidebarSearchRef,
  children,
}) {
  const [search, setSearch] = useState('');
  const [activeCategory, setActiveCategory] = useState(null);
  const [mobileOpen, setMobileOpen] = useState(false);

  const currentTool = route.type === 'tool' ? TOOL_MAP[route.id] : null;
  const currentSuite = route.type === 'tool' ? SUITE_MAP[route.id] : null;

  // Auto-open the matching category drawer when navigating to a tool
  useEffect(() => {
    if (currentTool && !currentTool.suite) {
      setActiveCategory(currentTool.category);
    } else if (route.type === 'home') {
      setActiveCategory(null);
    }
    setMobileOpen(false);
  }, [route.type, route.id]);

  const catCounts = useMemo(() => {
    const counts = {};
    for (const c of CATEGORIES) counts[c.id] = 0;
    for (const t of TOOLS) if (counts[t.category] !== undefined) counts[t.category]++;
    return counts;
  }, []);

  const searchResults = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q) return [];
    return TOOLS.filter(
      (t) =>
        t.name.toLowerCase().includes(q) ||
        t.desc.toLowerCase().includes(q) ||
        t.category.toLowerCase().includes(q) ||
        (t.keywords || []).some((k) => k.toLowerCase().includes(q))
    );
  }, [search]);

  const tabIcon =
    route.type === 'home' ? 'Home' : route.type === 'workflows' ? 'Workflow' : currentTool?.icon || 'Wrench';
  const tabLabel =
    route.type === 'home' ? 'Home' : route.type === 'workflows' ? 'Workflows' : currentTool?.name || 'Tool';

  const topTitle =
    route.type === 'home'
      ? 'Home'
      : route.type === 'workflows'
      ? 'Workflows'
      : currentTool?.name || 'Tool';
  const topDesc =
    route.type === 'home'
      ? ''
      : route.type === 'workflows'
      ? 'Chain local tools together into repeatable sequences'
      : currentTool?.desc || '';

  const categoryTools = activeCategory ? TOOLS.filter((t) => t.category === activeCategory) : [];
  const activeCatObj = activeCategory ? CATEGORIES.find((c) => c.id === activeCategory) : null;
  const starredTools = starred.map((id) => TOOL_MAP[id]).filter(Boolean);

  return (
    <div className="ft-app">
      {mobileOpen && (
        <div
          style={{ position: 'fixed', inset: 0, background: 'rgba(0,0,0,0.4)', zIndex: 25 }}
          onClick={() => setMobileOpen(false)}
        />
      )}

      <div className={`ft-sidebar-wrap ${mobileOpen ? 'is-mobile-open' : ''}`}>
        <aside className={`ft-sidebar ${sidebarCollapsed ? 'is-collapsed' : ''}`} aria-label="Primary navigation">
          {sidebarCollapsed ? (
            <div className={`ft-tape ft-tape-${tapeId}`}>
              <button
                className="ft-tape-btn"
                title="Expand sidebar"
                onClick={() => setSidebarCollapsed(false)}
              >
                <PanelLeftOpen size={15} />
              </button>
              <button
                className="ft-tape-btn"
                title="Shuffle tape pattern"
                onClick={shuffleTape}
              >
                <Shuffle size={14} />
              </button>
            </div>
          ) : (
            <>
              <button className="ft-brand" onClick={() => navigate({ type: 'home' })}>
                <div className="ft-brand-text">
                  <span className="ft-brand-word">fahmtools</span>
                  <span className="ft-brand-sub">indie tools · v1.0.0</span>
                </div>
                <div className="ft-brand-avatar">
                  <img src={MASCOT_IMG} alt="fahmtools owl mascot" />
                </div>
              </button>

              <div className="ft-side-search">
                <Search size={14} style={{ color: 'var(--muted-fg)', flexShrink: 0 }} />
                <input
                  ref={sidebarSearchRef}
                  id="sidebar-search-input"
                  type="text"
                  placeholder="Search tools..."
                  value={search}
                  onChange={(e) => setSearch(e.target.value)}
                  onKeyDown={(e) => {
                    if (e.key === 'Escape') setSearch('');
                    if (e.key === 'Enter' && searchResults.length > 0) {
                      navigate({ type: 'tool', id: searchResults[0].id });
                      setSearch('');
                    }
                  }}
                />
                {search ? (
                  <button onClick={() => setSearch('')} title="Clear search" style={{ color: 'var(--muted-fg)' }}>
                    <X size={14} />
                  </button>
                ) : (
                  <span className="ft-kbd">Ctrl K</span>
                )}
              </div>

              <div className="ft-side-scroll">
                {search.trim() ? (
                  <>
                    <div className="ft-side-section-label">
                      Matches · {searchResults.length}
                    </div>
                    {searchResults.length === 0 ? (
                      <div style={{ padding: '14px 12px', fontSize: 14, color: 'var(--muted-fg)' }}>
                        No tools matched "{search}".
                      </div>
                    ) : (
                      searchResults.map((tool) => (
                        <button
                          key={tool.id}
                          className={`ft-side-row ${route.type === 'tool' && route.id === tool.id ? 'is-active' : ''}`}
                          onClick={() => {
                            navigate({ type: 'tool', id: tool.id });
                            setSearch('');
                          }}
                        >
                          <span className="ft-side-row-left">
                            <span className="ft-side-row-icon">
                              <ToolIcon name={tool.icon} size={15} />
                            </span>
                            <span className="ft-side-row-title">{tool.name}</span>
                          </span>
                        </button>
                      ))
                    )}
                  </>
                ) : activeCatObj ? (
                  <>
                    <button className="ft-side-back" onClick={() => setActiveCategory(null)}>
                      <ArrowLeft size={14} />
                      <span>{activeCatObj.name}</span>
                    </button>
                    {categoryTools.map((tool) => {
                      const isActive = route.type === 'tool' && route.id === tool.id;
                      const isStar = starred.includes(tool.id);
                      return (
                        <div
                          key={tool.id}
                          className={`ft-side-row ${isActive ? 'is-active' : ''}`}
                          style={{ cursor: 'pointer' }}
                          onClick={() => navigate({ type: 'tool', id: tool.id })}
                        >
                          <span className="ft-side-row-left">
                            <span className="ft-side-row-icon">
                              <ToolIcon name={tool.icon} size={15} />
                            </span>
                            <span className="ft-side-row-title">{tool.name}</span>
                          </span>
                          <button
                            className={`ft-side-star-btn ${isStar ? 'is-starred' : ''}`}
                            title={isStar ? 'Unstar tool' : 'Star tool'}
                            onClick={(e) => {
                              e.stopPropagation();
                              toggleStar(tool.id);
                            }}
                          >
                            <Star
                              size={13}
                              fill={isStar ? (isActive ? 'currentColor' : '#c98a09') : 'none'}
                              color={isStar ? (isActive ? 'currentColor' : '#c98a09') : 'currentColor'}
                            />
                          </button>
                        </div>
                      );
                    })}
                  </>
                ) : (
                  <>
                    <button
                      className={`ft-side-row ${route.type === 'home' ? 'is-active' : ''}`}
                      onClick={() => navigate({ type: 'home' })}
                    >
                      <span className="ft-side-row-left">
                        <span className="ft-side-row-icon"><Home size={15} /></span>
                        <span className="ft-side-row-title">Home</span>
                      </span>
                    </button>

                    {starredTools.length > 0 && (
                      <>
                        <div className="ft-side-section-label">Starred</div>
                        {starredTools.map((tool) => (
                          <button
                            key={tool.id}
                            className={`ft-side-row ${route.type === 'tool' && route.id === tool.id ? 'is-active' : ''}`}
                            onClick={() => navigate({ type: 'tool', id: tool.id })}
                          >
                            <span className="ft-side-row-left">
                              <span className="ft-side-row-icon">
                                <ToolIcon name={tool.icon} size={15} />
                              </span>
                              <span className="ft-side-row-title">{tool.name}</span>
                            </span>
                            <Star size={12} fill="#c98a09" color="#c98a09" />
                          </button>
                        ))}
                      </>
                    )}

                    <div className="ft-side-section-label">Suites</div>
                    {SUITES.map((s) => {
                      const isActive = route.type === 'tool' && route.id === s.id;
                      return (
                        <button
                          key={s.id}
                          className={`ft-side-row ${isActive ? 'is-active' : ''}`}
                          onClick={() => navigate({ type: 'tool', id: s.id })}
                        >
                          <span className="ft-side-row-left">
                            <span className="ft-side-row-icon" style={{ color: isActive ? 'var(--primary-fg)' : s.color }}>
                              <ToolIcon name={s.icon} size={15} />
                            </span>
                            <span className="ft-side-row-title" style={{ fontWeight: 600 }}>{s.name}</span>
                          </span>
                          <span className="ft-side-suite-tag" style={{ color: isActive ? 'var(--primary-fg)' : s.color }}>
                            {s.tag}
                          </span>
                        </button>
                      );
                    })}

                    <div className="ft-side-section-label">Categories</div>
                    {CATEGORIES.map((cat) => (
                      <button
                        key={cat.id}
                        className="ft-side-row"
                        onClick={() => setActiveCategory(cat.id)}
                      >
                        <span className="ft-side-row-left">
                          <span className="ft-side-row-icon">
                            <ToolIcon name={cat.icon} size={15} />
                          </span>
                          <span className="ft-side-row-title">{cat.name}</span>
                        </span>
                        <span style={{ display: 'flex', alignItems: 'center', gap: 4 }}>
                          <span className="ft-side-count">{catCounts[cat.id]}</span>
                          <span className="ft-side-chev"><ChevronRight size={13} /></span>
                        </span>
                      </button>
                    ))}
                  </>
                )}
              </div>

              <div className="ft-side-footer">
                <div className="ft-side-section-label" style={{ borderTop: 'none', paddingTop: 4, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <span>fahmtools</span>
                  <button
                    onClick={() => setSidebarCollapsed(true)}
                    title="Collapse sidebar"
                    style={{ display: 'inline-flex', alignItems: 'center', gap: 3, color: 'var(--muted-fg)', fontSize: 10, fontWeight: 700 }}
                  >
                    <PanelLeftClose size={13} /> Hide
                  </button>
                </div>
                <button
                  className={`ft-side-row ${route.type === 'workflows' ? 'is-active' : ''}`}
                  onClick={() => navigate({ type: 'workflows' })}
                >
                  <span className="ft-side-row-left">
                    <span className="ft-side-row-icon"><Workflow size={15} /></span>
                    <span className="ft-side-row-title">Workflows</span>
                  </span>
                </button>
                <button className="ft-side-row" onClick={() => openModal('about')}>
                  <span className="ft-side-row-left">
                    <span className="ft-side-row-icon"><Info size={15} /></span>
                    <span className="ft-side-row-title">About</span>
                  </span>
                </button>
                <button className="ft-side-row" onClick={() => openModal('settings')}>
                  <span className="ft-side-row-left">
                    <span className="ft-side-row-icon"><Settings size={15} /></span>
                    <span className="ft-side-row-title">Settings</span>
                  </span>
                </button>
                <button className="ft-side-row" onClick={() => openModal('privacy')}>
                  <span className="ft-side-row-left">
                    <span className="ft-side-row-icon"><Shield size={15} /></span>
                    <span className="ft-side-row-title">Privacy</span>
                  </span>
                </button>
              </div>
            </>
          )}
        </aside>
      </div>

      <main className="ft-main">
        <header className="ft-topbar">
          <div className="ft-topbar-left">
            <button
              className="ft-icon-btn ft-mobile-menu-btn"
              onClick={() => setMobileOpen(true)}
              aria-label="Open navigation menu"
            >
              <Menu size={18} />
            </button>
            <span className="ft-topbar-title">
              {currentSuite && (
                <span style={{ color: currentSuite.color, display: 'inline-flex' }}>
                  <ToolIcon name={currentSuite.icon} size={18} />
                </span>
              )}
              {!currentSuite && currentTool && (
                <span style={{ color: 'var(--primary)', display: 'inline-flex' }}>
                  <ToolIcon name={currentTool.icon} size={18} />
                </span>
              )}
              {topTitle}
            </span>
            {topDesc && <span className="ft-topbar-desc">{topDesc}</span>}
          </div>

          <div className="ft-topbar-actions">
            {currentTool && (
              <button
                className={`ft-icon-btn ${starred.includes(currentTool.id) ? 'is-active' : ''}`}
                onClick={() => toggleStar(currentTool.id)}
                title={starred.includes(currentTool.id) ? `Unstar ${currentTool.name}` : `Star ${currentTool.name}`}
              >
                <Star
                  size={17}
                  fill={starred.includes(currentTool.id) ? '#c98a09' : 'none'}
                  color={starred.includes(currentTool.id) ? '#c98a09' : 'currentColor'}
                />
              </button>
            )}
            <button
              className="ft-icon-btn"
              onClick={() => openModal('settings')}
              title="Settings"
            >
              <Settings size={17} />
            </button>
            <button
              className="ft-icon-btn"
              onClick={toggleMode}
              title={`Switch to ${mode === 'dark' ? 'light' : 'dark'} theme`}
              aria-label="Toggle theme"
            >
              {mode === 'dark' ? <Sun size={18} /> : <Moon size={18} />}
            </button>
          </div>
        </header>

        <div className="ft-scroll-content" id="ft-scroll-root">
          {children}
        </div>
      </main>
    </div>
  );
}
