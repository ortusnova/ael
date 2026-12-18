// `?view=patterns`: Style Packs, Quantified Rules (+ derived edges), Archetype/DI Matrix,
// Bound Pipelines, and Component Directory Layouts (#129 Blueprints).
import { useSuspenseQuery } from '@tanstack/react-query';
import { useMemo, useState } from 'react';
import { ontologyQuery } from '../ael/api';
import type { ArchetypeMatrixCellDto } from '../ael/schema';
import { Document, DocumentRow, SubjectHeader } from '../app/document';
import { CapsLabel } from '../atoms';
import { OntoEntityLink, TermKindPill, useInspectInSpec } from './shared';

export function PatternsView({ ws }: { ws: string }) {
  const ontology = useSuspenseQuery(ontologyQuery(ws)).data;
  const inspectInSpec = useInspectInSpec();
  const [showAllCatalog, setShowAllCatalog] = useState(false);

  const visibleRules = useMemo(
    () =>
      showAllCatalog
        ? ontology.rules
        : ontology.rules.filter(
            (r) =>
              r.pack === undefined || r.matched_entities.length > 0 || r.derived_edges.length > 0,
          ),
    [ontology.rules, showAllCatalog],
  );

  const visiblePatterns = useMemo(
    () =>
      showAllCatalog
        ? ontology.patterns
        : ontology.patterns.filter((p) => p.applied_to.length > 0 || p.pack === undefined),
    [ontology.patterns, showAllCatalog],
  );

  const visibleMatrixCells = useMemo(() => {
    const activeRuleIds = new Set(visibleRules.map((r) => r.id));
    return ontology.archetype_matrix.filter((c) => activeRuleIds.has(c.rule_id));
  }, [ontology.archetype_matrix, visibleRules]);

  const pipelineById = useMemo(
    () => new Map(ontology.pipelines.map((p) => [p.id, p])),
    [ontology.pipelines],
  );

  return (
    <Document label="Patterns & Rules">
      <DocumentRow
        main={
          <div className="flex flex-col gap-8">
            <SubjectHeader title="Patterns, Quantified Rules & Layouts">
              <div className="flex flex-wrap items-center justify-between gap-3">
                <p className="t-note">
                  {visibleRules.length} active quantified rules expanding into{' '}
                  <strong className="text-ink">{ontology.derived_edges.length}</strong> derived
                  component boundary edges, {ontology.bound_pipelines.length} bound pipelines, and{' '}
                  {ontology.layouts.length} directory layouts.
                </p>
                <label className="t-note flex cursor-pointer items-center gap-1.5 text-secondary">
                  <input
                    type="checkbox"
                    checked={showAllCatalog}
                    onChange={(e) => setShowAllCatalog(e.target.checked)}
                  />
                  Show full imported pack catalog ({ontology.patterns.length} patterns,{' '}
                  {ontology.rules.length} rules)
                </label>
              </div>
            </SubjectHeader>

            {/* 1. Active Composed Style Patterns */}
            {visiblePatterns.length > 0 && (
              <section className="flex flex-col gap-3">
                <CapsLabel>Style Patterns ({visiblePatterns.length})</CapsLabel>
                <div className="grid grid-cols-1 gap-3">
                  {visiblePatterns.map((pat) => (
                    <article
                      key={pat.id}
                      className="flex min-w-0 flex-col gap-2 border border-resting bg-panel p-3.5"
                    >
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <button
                          type="button"
                          onClick={() => inspectInSpec(`pattern.${pat.id}`)}
                          className="t-subtitle cursor-pointer text-left hover:underline"
                        >
                          {pat.title}
                        </button>
                        {pat.pack !== undefined && (
                          <span className="t-mono max-w-full truncate border border-resting bg-ground px-1.5 py-0.5 text-[11px] text-secondary">
                            {pat.pack}
                          </span>
                        )}
                      </div>
                      <p className="t-body text-sm">{pat.statement}</p>
                      {pat.applied_to.length > 0 && (
                        <div className="flex flex-wrap items-center gap-1.5 text-xs text-secondary">
                          <span>Applied to:</span>
                          {pat.applied_to.map((k) => (
                            <OntoEntityLink key={k} entityKey={k} />
                          ))}
                        </div>
                      )}
                    </article>
                  ))}
                </div>
              </section>
            )}

            {/* 2. Archetype / DI Capability Matrix */}
            {visibleMatrixCells.length > 0 && (
              <section className="flex flex-col gap-3">
                <CapsLabel>Archetype / DI Boundary Matrix</CapsLabel>
                <ArchetypeMatrix cells={visibleMatrixCells} />
              </section>
            )}

            {/* 3. Quantified Rules & Derived Edges */}
            {visibleRules.length > 0 && (
              <section className="flex flex-col gap-3">
                <CapsLabel>Quantified Architectural Rules ({visibleRules.length})</CapsLabel>
                <div className="flex flex-col gap-3">
                  {visibleRules.map((rule) => (
                    <article
                      key={rule.id}
                      className="flex flex-col gap-2.5 border border-resting bg-panel p-4"
                    >
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <button
                          type="button"
                          onClick={() => inspectInSpec(`rule.${rule.id}`)}
                          className="flex cursor-pointer flex-wrap items-center gap-2 text-left hover:underline"
                        >
                          <h3 className="t-subtitle">{rule.title}</h3>
                          <span className="t-mono text-xs text-secondary">{rule.id}</span>
                        </button>
                        <div className="flex flex-wrap items-center gap-1.5">
                          {rule.derived_edges.length > 0 && (
                            <span className="t-mono border border-rose-500/40 bg-rose-500/10 px-1.5 py-0.5 text-[11px] text-rose-700 dark:text-rose-300">
                              {rule.derived_edges.length} derived edges
                            </span>
                          )}
                          {rule.acyclic && (
                            <span className="t-mono border border-blue-500/40 bg-blue-500/10 px-1.5 py-0.5 text-[11px] text-blue-700 dark:text-blue-300">
                              acyclic
                            </span>
                          )}
                          {rule.pack !== undefined && (
                            <span className="t-mono border border-resting bg-canvas px-1.5 py-0.5 text-[11px] text-secondary">
                              {rule.pack}
                            </span>
                          )}
                        </div>
                      </div>

                      <p className="t-body text-sm">{rule.statement}</p>

                      <div className="flex flex-wrap items-center gap-x-4 gap-y-1 text-xs text-secondary">
                        <span>
                          <strong className="text-ink">for_each:</strong>{' '}
                          <span className="t-mono">
                            {[...rule.for_each_archetypes, ...rule.for_each_traits].join(', ')}
                          </span>
                        </span>
                        {rule.matched_entities.length > 0 && (
                          <span className="flex flex-wrap items-center gap-1.5">
                            <strong className="text-ink">matches:</strong>
                            {rule.matched_entities.map((m) => (
                              <OntoEntityLink key={m} entityKey={m} />
                            ))}
                          </span>
                        )}
                        {rule.per.length > 0 && (
                          <span className="flex flex-wrap items-center gap-1.5">
                            <strong className="text-ink">per:</strong>
                            {rule.per.map((p) => (
                              <OntoEntityLink key={p} entityKey={p} />
                            ))}
                          </span>
                        )}
                      </div>

                      {rule.clauses.length > 0 && (
                        <ul className="flex flex-col gap-1 border-resting border-t pt-2 text-xs">
                          {rule.clauses.map((cl) => (
                            <li
                              key={`${cl.kind}:${cl.predicate}:${cl.targets.join(',')}:${cl.reason}`}
                              className="flex flex-wrap items-baseline gap-2"
                            >
                              <span
                                className={`t-mono px-1.5 py-0.5 text-[11px] uppercase ${
                                  cl.kind === 'forbids'
                                    ? 'bg-rose-500/15 text-rose-700 dark:text-rose-300'
                                    : cl.kind === 'exclusive'
                                      ? 'bg-amber-500/15 text-amber-800 dark:text-amber-300'
                                      : 'bg-emerald-500/15 text-emerald-700 dark:text-emerald-300'
                                }`}
                              >
                                {cl.kind} ({cl.predicate})
                              </span>
                              <span className="t-mono text-ink">{cl.targets.join(', ')}</span>
                              {cl.via_or_only_in.length > 0 && (
                                <span className="t-mono text-secondary">
                                  via/only_in [{cl.via_or_only_in.join(', ')}]
                                </span>
                              )}
                              <span className="text-secondary">— {cl.reason}</span>
                            </li>
                          ))}
                        </ul>
                      )}

                      {rule.derived_edges.length > 0 && (
                        <details className="border-resting border-t pt-2">
                          <summary className="t-note cursor-pointer text-secondary hover:text-ink">
                            Inspect {rule.derived_edges.length} expanded concrete component edges
                          </summary>
                          <div className="mt-2 flex flex-wrap gap-1.5">
                            {rule.derived_edges.map((e) => (
                              <span
                                key={`${e.source_key}->${e.target_key}`}
                                className="t-mono inline-flex items-center gap-1 border border-rose-500/30 bg-rose-500/5 px-2 py-0.5 text-[11px]"
                              >
                                <OntoEntityLink entityKey={e.source_key} />
                                <span className="text-rose-600 dark:text-rose-400">!</span>
                                <OntoEntityLink entityKey={e.target_key} />
                              </span>
                            ))}
                          </div>
                        </details>
                      )}
                    </article>
                  ))}
                </div>
              </section>
            )}

            {/* 4. Bound Information-Flow Pipelines */}
            {ontology.bound_pipelines.length > 0 && (
              <section className="flex flex-col gap-3">
                <CapsLabel>
                  Bound Information-Flow Pipelines ({ontology.bound_pipelines.length})
                </CapsLabel>
                <div className="flex flex-col gap-4">
                  {ontology.bound_pipelines.map((bp) => {
                    const tpl = pipelineById.get(bp.follows);
                    return (
                      <article
                        key={bp.flow_key}
                        className="flex flex-col gap-3 border border-resting bg-panel p-4"
                      >
                        <div className="flex flex-wrap items-center justify-between gap-2">
                          <div className="flex flex-wrap items-center gap-2">
                            <OntoEntityLink entityKey={bp.flow_key} label={bp.flow_id} />
                            <span className="t-note text-secondary">follows pipeline</span>
                            <button
                              type="button"
                              onClick={() => inspectInSpec(`pipeline.${bp.follows}`)}
                              className="t-mono cursor-pointer border border-layer-intent/40 bg-tint-intent px-1.5 py-0.5 text-xs text-layer-intent hover:underline"
                            >
                              {bp.follows}
                            </button>
                          </div>
                          {tpl?.pack !== undefined && (
                            <span className="t-mono text-xs text-secondary">{tpl.pack}</span>
                          )}
                        </div>

                        {tpl !== undefined && (
                          <div className="grid grid-cols-1 gap-2 md:grid-cols-3">
                            {tpl.stages.map((st, idx) => (
                              <div
                                key={st.id}
                                className="flex flex-col gap-1.5 border border-resting bg-canvas p-3"
                              >
                                <div className="flex items-center justify-between gap-1">
                                  <span className="t-mono font-semibold text-xs text-ink">
                                    {idx + 1}. {st.id}
                                  </span>
                                  {st.boundary !== undefined && (
                                    <span className="t-mono border border-amber-500/40 bg-amber-500/10 px-1 py-0.5 text-[10px] text-amber-800 dark:text-amber-300">
                                      {st.boundary}
                                    </span>
                                  )}
                                </div>
                                <div className="t-mono text-[11px] text-secondary">
                                  actor: {st.actor_archetype}
                                </div>
                                {st.must_co_occur.length > 0 && (
                                  <div className="border border-amber-500/30 bg-amber-500/5 p-1.5 text-[11px]">
                                    <div className="font-medium text-ink">
                                      Atomic co-occurrence:
                                    </div>
                                    {st.must_co_occur.map((op) => (
                                      <div key={op} className="t-mono text-secondary">
                                        • {op}
                                      </div>
                                    ))}
                                  </div>
                                )}
                                {st.guarantees !== undefined && (
                                  <p className="text-xs text-secondary">{st.guarantees}</p>
                                )}
                              </div>
                            ))}
                          </div>
                        )}

                        <div className="flex flex-wrap gap-x-4 gap-y-1 text-xs text-secondary">
                          {Object.entries(bp.bindings).map(([slotName, targetKey]) => (
                            <span key={slotName} className="inline-flex items-center gap-1">
                              <span className="t-mono text-ink">{slotName}</span>=
                              <OntoEntityLink entityKey={targetKey} />
                            </span>
                          ))}
                        </div>

                        {bp.verified_by.length > 0 && (
                          <div className="flex flex-wrap items-center gap-1.5 border-resting border-t pt-2 text-xs">
                            <span className="text-secondary">Verified by:</span>
                            {bp.verified_by.map((v) => (
                              <span
                                key={v}
                                className="t-mono border border-emerald-500/40 bg-emerald-500/10 px-1.5 py-0.5 text-[11px] text-emerald-700 dark:text-emerald-300"
                              >
                                ✓ {v}
                              </span>
                            ))}
                          </div>
                        )}
                      </article>
                    );
                  })}
                </div>
              </section>
            )}

            {/* 5. Component Directory Layouts (#129 Blueprints) */}
            {ontology.layouts.length > 0 && (
              <section className="flex flex-col gap-3">
                <CapsLabel>
                  Component Directory Layouts & Slots ({ontology.layouts.length})
                </CapsLabel>
                <div className="flex flex-col gap-3">
                  {ontology.layouts.map((layout) => (
                    <article
                      key={layout.component_key}
                      className="flex flex-col gap-2.5 border border-resting bg-panel p-4"
                    >
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <div className="flex flex-wrap items-center gap-2">
                          <OntoEntityLink entityKey={layout.component_key} />
                          <button
                            type="button"
                            onClick={() =>
                              inspectInSpec(
                                `layout.${layout.component_key.replace(/^component\./, '')}`,
                              )
                            }
                            className="t-mono cursor-pointer border border-resting bg-ground px-1.5 py-0.5 text-[11px] text-secondary hover:text-ink hover:underline"
                          >
                            .ael layout
                          </button>
                          <TermKindPill kind="container" />
                          {layout.strict_tree && (
                            <span className="t-mono border border-emerald-500/40 bg-emerald-500/10 px-1.5 py-0.5 text-[11px] text-emerald-700 dark:text-emerald-300">
                              strict_tree
                            </span>
                          )}
                          {layout.follows !== undefined && (
                            <span className="t-mono border border-resting bg-canvas px-1.5 py-0.5 text-[11px] text-secondary">
                              follows: {layout.follows}
                            </span>
                          )}
                          {layout.naming_policy !== undefined && (
                            <span className="t-mono border border-resting bg-canvas px-1.5 py-0.5 text-[11px] text-secondary">
                              naming: {layout.naming_policy}
                            </span>
                          )}
                        </div>
                      </div>

                      {layout.public_entrypoints.length > 0 && (
                        <div className="t-note text-xs">
                          Public entrypoints:{' '}
                          <span className="t-mono text-ink">
                            {layout.public_entrypoints.join(', ')}
                          </span>
                        </div>
                      )}

                      {layout.forbid_paths.length > 0 && (
                        <div className="flex flex-wrap items-center gap-1.5 text-xs">
                          <span className="text-secondary">Forbidden paths:</span>
                          {layout.forbid_paths.map((glob) => (
                            <span
                              key={glob}
                              className="t-mono border border-rose-500/35 bg-rose-500/10 px-1.5 py-0.5 text-[11px] text-rose-700 dark:text-rose-300"
                            >
                              {glob}
                            </span>
                          ))}
                        </div>
                      )}

                      {layout.slots.length > 0 && (
                        <div className="overflow-x-auto border border-resting bg-canvas">
                          <table className="w-full border-collapse text-left text-xs">
                            <thead>
                              <tr className="border-resting border-b text-secondary">
                                <th className="p-2 font-medium">Slot</th>
                                <th className="p-2 font-medium">Path Template</th>
                                <th className="p-2 font-medium">Vocab</th>
                                <th className="p-2 font-medium">Exports / Companions / Assets</th>
                              </tr>
                            </thead>
                            <tbody>
                              {layout.slots.map((slot, idx) => (
                                <tr
                                  key={slot.id ?? `${idx}`}
                                  className="border-resting border-b last:border-b-0"
                                >
                                  <td className="t-mono p-2 text-ink">
                                    {slot.id ?? `slot_${idx + 1}`}
                                  </td>
                                  <td className="t-mono p-2 text-ink">
                                    {slot.path_template ?? '—'}
                                  </td>
                                  <td className="p-2">
                                    <span className="t-mono border border-resting bg-panel px-1.5 py-0.5 text-[10px]">
                                      {slot.vocabulary}
                                    </span>
                                  </td>
                                  <td className="t-mono p-2 text-[11px] text-secondary">
                                    {[
                                      ...slot.exports.map((e) => `export ${e}`),
                                      ...slot.companions.map((c) => `companion ${c}`),
                                      ...slot.asset_globs.map((a) => `asset ${a}`),
                                    ].join(' · ') || '—'}
                                  </td>
                                </tr>
                              ))}
                            </tbody>
                          </table>
                        </div>
                      )}
                    </article>
                  ))}
                </div>
              </section>
            )}

            {/* 6. Reusable Layout Patterns (when catalog expanded) */}
            {showAllCatalog && ontology.layout_patterns.length > 0 && (
              <section className="flex flex-col gap-3">
                <CapsLabel>
                  Reusable Organizational Layout Packs ({ontology.layout_patterns.length})
                </CapsLabel>
                <div className="grid grid-cols-1 gap-3">
                  {ontology.layout_patterns.map((lp) => (
                    <article
                      key={lp.id}
                      className="flex min-w-0 flex-col gap-1.5 border border-resting bg-panel p-3.5"
                    >
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <span className="t-subtitle">{lp.title}</span>
                        {lp.pack !== undefined && (
                          <span className="t-mono text-xs text-secondary">{lp.pack}</span>
                        )}
                      </div>
                      <p className="t-body text-sm">{lp.statement}</p>
                    </article>
                  ))}
                </div>
              </section>
            )}
          </div>
        }
      />
    </Document>
  );
}

/** Interactive Archetype × Archetype capability matrix (forbids / allows / exclusive / requires). */
export function ArchetypeMatrix({ cells }: { cells: readonly ArchetypeMatrixCellDto[] }) {
  const rows = [...new Set(cells.map((c) => c.from_archetype))].sort();
  const cols = [...new Set(cells.map((c) => c.to_archetype))].sort();
  const lookup = new Map<string, ArchetypeMatrixCellDto>();
  for (const c of cells) {
    lookup.set(`${c.from_archetype}|${c.to_archetype}`, c);
  }

  return (
    <div className="overflow-x-auto border border-resting bg-panel">
      <table className="w-full border-collapse text-left text-xs">
        <thead>
          <tr className="border-resting border-b bg-canvas text-secondary">
            <th className="p-2 font-medium">From Archetype ↓ / To →</th>
            {cols.map((col) => (
              <th key={col} className="t-mono p-2 text-center font-medium text-[11px]">
                {col}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((row) => (
            <tr key={row} className="border-resting border-b last:border-b-0">
              <th className="t-mono bg-canvas p-2 font-medium text-[11px] text-ink">{row}</th>
              {cols.map((col) => {
                const cell = lookup.get(`${row}|${col}`);
                if (!cell) {
                  return (
                    <td key={col} className="p-2 text-center text-secondary/40">
                      ·
                    </td>
                  );
                }
                const style =
                  cell.relation === 'forbid'
                    ? 'bg-rose-500/15 text-rose-700 dark:text-rose-300'
                    : cell.relation === 'exclusive'
                      ? 'bg-amber-500/15 text-amber-800 dark:text-amber-300'
                      : cell.relation === 'require'
                        ? 'bg-blue-500/15 text-blue-700 dark:text-blue-300'
                        : 'bg-emerald-500/15 text-emerald-700 dark:text-emerald-300';
                const symbol =
                  cell.relation === 'forbid'
                    ? '✕'
                    : cell.relation === 'exclusive'
                      ? '★'
                      : cell.relation === 'require'
                        ? '◆'
                        : '✓';
                return (
                  <td
                    key={col}
                    title={`${cell.relation} (${cell.predicate}) via ${cell.rule_id}: ${cell.reason}`}
                    className={`t-mono p-2 text-center font-semibold ${style}`}
                  >
                    {symbol}
                  </td>
                );
              })}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
