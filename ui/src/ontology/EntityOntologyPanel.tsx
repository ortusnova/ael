// Embedded inside EntityPage (`/w/$ws/e/$key`): displays played Archetypes, active quantified
// rule edges, owned Domain Datums & Units, Directory Layout slots, and bound Pipelines.
import { useOntology } from '../ael/api';
import { CapsLabel } from '../atoms';
import { OntoEntityLink, TermKindPill } from './shared';

export function EntityOntologyPanel({ ws, entityKey }: { ws: string; entityKey: string }) {
  const ontology = useOntology(ws);
  if (ontology === undefined || !ontology.has_data) return null;

  const play = ontology.plays.find((p) => p.target_key === entityKey);
  const outgoingEdges = ontology.derived_edges.filter((e) => e.source_key === entityKey);
  const incomingEdges = ontology.derived_edges.filter((e) => e.target_key === entityKey);
  const ownedDatums = ontology.datums.filter((d) => d.owner === entityKey || d.state === entityKey);
  const units = ontology.units.filter((u) => u.in_component === entityKey);
  const layout = ontology.layouts.find((l) => l.component_key === entityKey);
  const boundPipeline = ontology.bound_pipelines.find((bp) => bp.flow_key === entityKey);

  if (
    play === undefined &&
    outgoingEdges.length === 0 &&
    incomingEdges.length === 0 &&
    ownedDatums.length === 0 &&
    units.length === 0 &&
    layout === undefined &&
    boundPipeline === undefined
  ) {
    return null;
  }

  return (
    <section
      aria-label="Ontology, Roles & Patterns"
      className="mt-6 flex flex-col gap-4 border-resting border-t pt-5"
    >
      <CapsLabel>Ontology, Archetypes & Active Patterns</CapsLabel>

      {play !== undefined && (
        <div className="flex flex-wrap items-center gap-2">
          <span className="t-note text-secondary">Plays:</span>
          {play.effective_roles.map((r) => (
            <span
              key={r}
              className="t-mono border border-blue-500/40 bg-blue-500/10 px-2 py-0.5 text-xs text-blue-700 dark:text-blue-300"
            >
              {r}
            </span>
          ))}
          {play.patterns.map((p) => (
            <span
              key={p}
              className="t-mono border border-violet-500/40 bg-violet-500/10 px-2 py-0.5 text-xs text-violet-700 dark:text-violet-300"
            >
              pattern:{p}
            </span>
          ))}
        </div>
      )}

      {outgoingEdges.length > 0 && (
        <div className="flex flex-col gap-1.5">
          <span className="t-note text-secondary">
            Rule-derived forbidden dependencies ({outgoingEdges.length}):
          </span>
          <div className="flex flex-wrap gap-1.5">
            {outgoingEdges.map((e) => (
              <span
                key={`${e.rule_id}:${e.target_key}`}
                title={`${e.rule_id}: ${e.reason}`}
                className="t-mono inline-flex items-center gap-1 border border-rose-500/35 bg-rose-500/10 px-2 py-0.5 text-xs text-rose-700 dark:text-rose-300"
              >
                <span>!</span>
                <OntoEntityLink entityKey={e.target_key} />
                <span className="text-[10px] opacity-75">({e.rule_id})</span>
              </span>
            ))}
          </div>
        </div>
      )}

      {ownedDatums.length > 0 && (
        <div className="flex flex-col gap-1.5">
          <span className="t-note text-secondary">
            Canonical Domain Data ({ownedDatums.length}):
          </span>
          <div className="flex flex-wrap gap-1.5">
            {ownedDatums.map((d) => (
              <span
                key={d.id}
                className="inline-flex items-center gap-1.5 border border-resting bg-panel px-2 py-1 text-xs"
              >
                <TermKindPill kind="data" />
                <strong className="text-ink">{d.title}</strong>
                <span className="t-mono text-secondary">{d.id}</span>
              </span>
            ))}
          </div>
        </div>
      )}

      {units.length > 0 && (
        <div className="flex flex-col gap-1.5">
          <span className="t-note text-secondary">
            Single-Responsibility Units ({units.length}):
          </span>
          <div className="flex flex-wrap gap-1.5">
            {units.map((u) => (
              <span
                key={u.id}
                className="inline-flex items-center gap-1.5 border border-resting bg-panel px-2 py-1 text-xs"
              >
                <TermKindPill kind="behavior" />
                <strong className="text-ink">{u.title}</strong>
                <span className="t-mono text-secondary">{u.roles.join(', ')}</span>
              </span>
            ))}
          </div>
        </div>
      )}

      {layout !== undefined && (
        <div className="flex flex-col gap-2 border border-resting bg-panel p-3 text-xs">
          <div className="flex flex-wrap items-center gap-2">
            <strong className="text-ink">Directory Layout Blueprint</strong>
            {layout.strict_tree && (
              <span className="t-mono border border-emerald-500/40 bg-emerald-500/10 px-1.5 py-0.5 text-[10px] text-emerald-700 dark:text-emerald-300">
                strict_tree
              </span>
            )}
            {layout.naming_policy !== undefined && (
              <span className="t-mono text-secondary">naming: {layout.naming_policy}</span>
            )}
          </div>
          {layout.forbid_paths.length > 0 && (
            <div className="text-secondary">
              Forbidden paths:{' '}
              <span className="t-mono text-rose-700 dark:text-rose-300">
                {layout.forbid_paths.join(', ')}
              </span>
            </div>
          )}
          {layout.slots.map((s, idx) => (
            <div key={s.id ?? `${idx}`} className="t-mono text-[11px] text-ink">
              • {s.id ?? `slot_${idx + 1}`}: {s.path_template ?? '—'}{' '}
              <span className="text-secondary">[{s.vocabulary}]</span>
            </div>
          ))}
        </div>
      )}

      {boundPipeline !== undefined && (
        <div className="flex flex-col gap-1.5 border border-violet-500/35 bg-violet-500/5 p-3 text-xs">
          <div>
            Conforms to pipeline{' '}
            <span className="t-mono font-semibold text-violet-700 dark:text-violet-300">
              {boundPipeline.follows}
            </span>
          </div>
          <div className="flex flex-wrap gap-3 text-secondary">
            {Object.entries(boundPipeline.bindings).map(([slot, target]) => (
              <span key={slot}>
                <span className="t-mono text-ink">{slot}</span>=
                <OntoEntityLink entityKey={target} />
              </span>
            ))}
          </div>
        </div>
      )}
    </section>
  );
}
