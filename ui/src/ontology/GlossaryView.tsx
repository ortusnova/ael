// `?view=glossary`: Layer 0 Canonical Vocabulary, TermKind taxonomy, avoid-stems, and NamingPolicies.
import { useSuspenseQuery } from '@tanstack/react-query';
import { useMemo, useState } from 'react';
import { ontologyQuery } from '../ael/api';
import { Document, DocumentRow, SubjectHeader } from '../app/document';
import { CapsLabel } from '../atoms';
import {
  AvoidChips,
  OntoEntityLink,
  TERM_KIND_LABEL,
  TERM_KINDS,
  TermKindPill,
  useInspectInSpec,
} from './shared';

export function GlossaryView({ ws }: { ws: string }) {
  const ontology = useSuspenseQuery(ontologyQuery(ws)).data;
  const inspectInSpec = useInspectInSpec();
  const [kindFilter, setKindFilter] = useState<string>('all');
  const [showAllPacks, setShowAllPacks] = useState(false);
  const [queryText, setQueryText] = useState('');

  const usedArchetypeIds = useMemo(() => {
    const ids = new Set<string>();
    for (const a of ontology.archetypes) {
      if (a.pack === undefined || a.played_by.length > 0) ids.add(a.id);
    }
    return ids;
  }, [ontology.archetypes]);

  const scopedTerms = useMemo(() => {
    return ontology.terms.filter((t) => {
      if (!showAllPacks && t.origin === 'archetype' && !usedArchetypeIds.has(t.id)) {
        return false;
      }
      return true;
    });
  }, [ontology.terms, showAllPacks, usedArchetypeIds]);

  const countsByKind = useMemo(() => {
    const map = new Map<string, number>();
    for (const t of scopedTerms) {
      map.set(t.term_kind, (map.get(t.term_kind) ?? 0) + 1);
    }
    return map;
  }, [scopedTerms]);

  const filtered = useMemo(() => {
    const needle = queryText.trim().toLowerCase();
    return scopedTerms.filter((t) => {
      if (kindFilter !== 'all' && t.term_kind !== kindFilter) return false;
      if (needle.length === 0) return true;
      return (
        t.id.toLowerCase().includes(needle) ||
        t.title.toLowerCase().includes(needle) ||
        t.statement.toLowerCase().includes(needle) ||
        t.avoid.some((a) => a.toLowerCase().includes(needle)) ||
        (t.pack?.toLowerCase().includes(needle) ?? false)
      );
    });
  }, [scopedTerms, kindFilter, queryText]);

  return (
    <Document label="Glossary">
      <DocumentRow
        main={
          <div className="flex flex-col gap-6">
            <SubjectHeader title="Canonical Glossary & Vocabulary">
              <p className="t-note">
                Layer 0 canonical vocabulary ({scopedTerms.length} active terms across 6 core{' '}
                <span className="t-mono">TermKind</span> categories) guarding code, designs, and
                agent sessions against naming drift.
              </p>
            </SubjectHeader>

            {/* Filter controls */}
            <div className="flex flex-wrap items-center gap-2 border-resting border-b pb-3">
              <button
                type="button"
                onClick={() => setKindFilter('all')}
                className={`t-label border px-2.5 py-1 ${
                  kindFilter === 'all'
                    ? 'border-ink bg-invert text-on-invert'
                    : 'border-resting bg-panel text-secondary hover:text-ink'
                }`}
              >
                All ({scopedTerms.length})
              </button>
              {TERM_KINDS.map((k) => {
                const count = countsByKind.get(k) ?? 0;
                return (
                  <button
                    key={k}
                    type="button"
                    onClick={() => setKindFilter(k)}
                    className={`t-label border px-2.5 py-1 ${
                      kindFilter === k
                        ? 'border-ink bg-invert text-on-invert'
                        : 'border-resting bg-panel text-secondary hover:text-ink'
                    }`}
                  >
                    {TERM_KIND_LABEL[k]} ({count})
                  </button>
                );
              })}

              <div className="ml-auto flex flex-wrap items-center gap-2">
                <input
                  type="search"
                  value={queryText}
                  onChange={(e) => setQueryText(e.target.value)}
                  placeholder="Filter terms or avoid words…"
                  className="t-note border border-resting bg-canvas px-2.5 py-1 text-ink focus:border-ink focus:outline-none"
                />
                <label className="t-note flex cursor-pointer items-center gap-1.5 text-secondary">
                  <input
                    type="checkbox"
                    checked={showAllPacks}
                    onChange={(e) => setShowAllPacks(e.target.checked)}
                  />
                  Include unused pack archetypes ({ontology.terms.length})
                </label>
              </div>
            </div>

            {/* Glossary Cards */}
            <div className="grid grid-cols-1 gap-3">
              {filtered.map((term) => (
                <article
                  key={`${term.origin}:${term.id}`}
                  className="flex flex-col gap-2 border border-resting bg-panel p-3.5"
                >
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <button
                      type="button"
                      onClick={() => inspectInSpec(`${term.origin}.${term.id}`)}
                      className="flex cursor-pointer flex-wrap items-center gap-2 text-left hover:underline"
                    >
                      <h3 className="t-subtitle text-ink">{term.title}</h3>
                      <span className="t-mono text-secondary text-xs">{term.id}</span>
                    </button>
                    <div className="flex items-center gap-1.5">
                      <span className="t-label border border-resting bg-canvas px-1.5 py-0.5 text-[10px] text-secondary uppercase">
                        {term.origin}
                      </span>
                      <TermKindPill kind={term.term_kind} />
                    </div>
                  </div>

                  <p className="t-body text-sm">{term.statement}</p>

                  <AvoidChips avoid={term.avoid} stems={term.derived_avoid_stems} />

                  <div className="flex flex-wrap items-center gap-x-4 gap-y-1 pt-1 text-xs text-secondary">
                    {term.scope.length > 0 && (
                      <span className="flex flex-wrap items-center gap-1.5">
                        <span>Scope:</span>
                        {term.scope.map((s) => (
                          <OntoEntityLink key={s} entityKey={s} />
                        ))}
                      </span>
                    )}
                    {term.pack !== undefined && (
                      <span>
                        Pack: <span className="t-mono">{term.pack}</span>
                      </span>
                    )}
                    {term.locale !== undefined && (
                      <span>
                        Locale: <span className="t-mono">{term.locale}</span>
                      </span>
                    )}
                  </div>
                </article>
              ))}
              {filtered.length === 0 && (
                <p className="t-note col-span-full py-6 text-center text-secondary">
                  No glossary terms match the current filter.
                </p>
              )}
            </div>

            {/* Active Naming Policies */}
            {ontology.naming_policies.length > 0 && (
              <section className="flex flex-col gap-3 border-resting border-t pt-5">
                <CapsLabel>Naming Policies ({ontology.naming_policies.length})</CapsLabel>
                <div className="grid grid-cols-1 gap-3">
                  {ontology.naming_policies.map((np) => (
                    <div
                      key={np.id}
                      className="flex min-w-0 flex-col gap-2 border border-resting bg-panel p-3.5"
                    >
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <button
                          type="button"
                          onClick={() => inspectInSpec(`naming_policy.${np.id}`)}
                          className="t-subtitle cursor-pointer text-left hover:underline"
                        >
                          {np.title ?? np.id}
                        </button>
                        <span className="t-mono border border-resting bg-ground px-1.5 py-0.5 text-xs">
                          {np.stack}
                        </span>
                      </div>
                      {np.statement !== undefined && (
                        <p className="t-note text-ink">{np.statement}</p>
                      )}
                      <div className="flex flex-wrap gap-3 text-xs text-secondary">
                        <span>
                          Auto-derive from <span className="t-mono">Term.avoid</span>:{' '}
                          <strong className="text-ink">
                            {np.derive_from_avoid ? 'ON' : 'OFF'}
                          </strong>
                        </span>
                        <span>
                          Targets: <span className="t-mono">{np.check_targets.join(', ')}</span>
                        </span>
                      </div>
                      {np.forbid_stems.length > 0 && <AvoidChips avoid={np.forbid_stems} />}
                      {np.allow_stems.length > 0 && (
                        <div className="t-note text-xs">
                          Exempt stems: <span className="t-mono">{np.allow_stems.join(', ')}</span>
                        </div>
                      )}
                    </div>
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
