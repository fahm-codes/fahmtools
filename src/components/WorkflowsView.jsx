import { useState } from 'react';
import { Play, ArrowRight, Plus } from 'lucide-react';
import { TOOLS, TOOL_MAP, WORKFLOW_PRESETS } from '../data/registry';
import { ToolIcon } from './ToolIcon';

export function WorkflowsView({ navigate, notify }) {
  const [step1, setStep1] = useState('strata');
  const [step2, setStep2] = useState('matte-generator');
  const [step3, setStep3] = useState('image-compressor');

  const launchCustom = () => {
    const first = [step1, step2, step3].find(Boolean);
    if (!first) return;
    notify(`Starting workflow: ${[step1, step2, step3].filter(Boolean).map((id) => TOOL_MAP[id]?.name).join(' → ')}`);
    navigate({ type: 'tool', id: first });
  };

  return (
    <div style={{ padding: 20, maxWidth: 1120, margin: '0 auto', display: 'flex', flexDirection: 'column', gap: 20 }}>
      <div>
        <h1 style={{ margin: '0 0 4px', fontSize: 30, fontWeight: 700, fontStyle: 'italic' }}>
          Workflows
        </h1>
        <p style={{ margin: 0, color: 'var(--muted-fg)', fontSize: 16 }}>
          Chain fahmtools together to finish multi-step jobs without uploading files anywhere.
        </p>
      </div>

      {/* Custom Builder */}
      <div style={{ border: '2px solid var(--primary)', background: 'var(--card)' }}>
        <div className="canon-pane-head" style={{ background: 'var(--muted)' }}>
          <span style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
            <Plus size={14} /> Custom Workflow Builder
          </span>
        </div>
        <div className="canon-pane-body">
          <div className="canon-grid-3">
            <div>
              <label className="canon-label" style={{ marginBottom: 4 }}>First,</label>
              <select className="canon-select" value={step1} onChange={(e) => setStep1(e.target.value)}>
                {TOOLS.map((t) => (
                  <option key={t.id} value={t.id}>{t.name}</option>
                ))}
              </select>
            </div>
            <div>
              <label className="canon-label" style={{ marginBottom: 4 }}>Then...</label>
              <select className="canon-select" value={step2} onChange={(e) => setStep2(e.target.value)}>
                <option value="">(Skip)</option>
                {TOOLS.map((t) => (
                  <option key={t.id} value={t.id}>{t.name}</option>
                ))}
              </select>
            </div>
            <div>
              <label className="canon-label" style={{ marginBottom: 4 }}>Finally,</label>
              <select className="canon-select" value={step3} onChange={(e) => setStep3(e.target.value)}>
                <option value="">(Skip)</option>
                {TOOLS.map((t) => (
                  <option key={t.id} value={t.id}>{t.name}</option>
                ))}
              </select>
            </div>
          </div>

          <div className="canon-row-between" style={{ paddingTop: 6, borderTop: '1px solid var(--border)' }}>
            <div className="canon-row" style={{ gap: 6 }}>
              {[step1, step2, step3].filter(Boolean).map((id, i, arr) => {
                const t = TOOL_MAP[id];
                return (
                  <span key={i} className="canon-row" style={{ gap: 6 }}>
                    <span className="canon-badge" style={{ padding: '4px 8px' }}>
                      <ToolIcon name={t.icon} size={12} /> {t.name}
                    </span>
                    {i < arr.length - 1 && <ArrowRight size={14} style={{ color: 'var(--muted-fg)' }} />}
                  </span>
                );
              })}
            </div>
            <button className="canon-btn canon-btn-primary" onClick={launchCustom}>
              <Play size={14} /> Start Workflow
            </button>
          </div>
        </div>
      </div>

      {/* Presets */}
      <section style={{ border: '1px solid var(--border)' }}>
        <div className="ft-section-head">
          <span>Curated Presets</span>
          <span className="ft-section-head-count">{WORKFLOW_PRESETS.length} sequences</span>
        </div>
        <div className="ft-grid ft-grid-2">
          {WORKFLOW_PRESETS.map((wf) => (
            <div
              key={wf.id}
              style={{ background: 'var(--card)', padding: 16, display: 'flex', flexDirection: 'column', gap: 10 }}
            >
              <div className="canon-row-between">
                <div>
                  <div style={{ fontSize: 18, fontWeight: 700 }}>{wf.title}</div>
                  <div style={{ fontSize: 12, color: 'var(--muted-fg)', textTransform: 'uppercase', letterSpacing: '0.06em' }}>
                    {wf.group}
                  </div>
                </div>
                <button
                  className="canon-btn canon-btn-primary canon-btn-sm"
                  onClick={() => navigate({ type: 'tool', id: wf.steps[0] })}
                >
                  <Play size={12} /> Start
                </button>
              </div>
              <div className="canon-row" style={{ gap: 6 }}>
                {wf.steps.map((id, i) => {
                  const t = TOOL_MAP[id];
                  if (!t) return null;
                  return (
                    <span key={id} className="canon-row" style={{ gap: 6 }}>
                      <button
                        className="canon-btn canon-btn-sm"
                        style={{ background: 'var(--bg)' }}
                        onClick={() => navigate({ type: 'tool', id: t.id })}
                      >
                        <ToolIcon name={t.icon} size={13} /> {t.name}
                      </button>
                      {i < wf.steps.length - 1 && <ArrowRight size={13} style={{ color: 'var(--muted-fg)' }} />}
                    </span>
                  );
                })}
              </div>
            </div>
          ))}
        </div>
      </section>
    </div>
  );
}
