// Shared styling helpers and entity-link primitives for the Path 1 Ontology Workbench views.
import { Link } from '@tanstack/react-router';
import { carried, shellSearch } from '../ael/search';
import { useSetSearch } from '../app/document';
import { useScope } from '../atoms';

export const TERM_KINDS = [
  'concept',
  'container',
  'data',
  'behavior',
  'contract',
  'signal',
] as const;

export type TermKind = (typeof TERM_KINDS)[number];

export const TERM_KIND_LABEL: Record<string, string> = {
  concept: 'Concept',
  container: 'Container',
  data: 'Data',
  behavior: 'Behavior',
  contract: 'Contract',
  signal: 'Signal',
};

export const TERM_KIND_BADGE: Record<string, string> = {
  concept: 'border-resting bg-ground text-ink',
  container: 'border-layer-architecture/40 bg-tint-architecture text-layer-architecture',
  data: 'border-layer-behavior/40 bg-tint-behavior text-layer-behavior',
  behavior: 'border-layer-reasoning/40 bg-tint-reasoning text-layer-reasoning',
  contract: 'border-layer-intent/40 bg-tint-intent text-layer-intent',
  signal: 'border-field/40 bg-forbid-tint text-field',
};

export function TermKindPill({ kind }: { kind: string }) {
  const cls = TERM_KIND_BADGE[kind] ?? 'border-resting bg-ground text-secondary';
  return (
    <span
      className={`t-label inline-flex items-center border px-1.5 py-0.5 text-[11px] uppercase tracking-wider ${cls}`}
    >
      {TERM_KIND_LABEL[kind] ?? kind}
    </span>
  );
}

const CORE_KINDS = new Set([
  'requirement',
  'constraint',
  'invariant',
  'measure',
  'component',
  'interface',
  'state',
  'operation',
  'flow',
  'config',
  'decision',
  'tradeoff',
  'assumption',
]);

/** Focus an entity (core or additive ontology) in the docked right-hand `.ael` sidebar. */
export function useInspectInSpec(): (key: string | undefined) => void {
  const setSearch = useSetSearch();
  return (key) => {
    setSearch(key === undefined ? { at: undefined } : { at: key, spec: undefined });
  };
}

/** Link to a core AEL entity or focus an ontology entity in the docked `.ael` spec sidebar. */
export function OntoEntityLink({ entityKey, label }: { entityKey: string; label?: string }) {
  const { ws } = useScope();
  const inspectInSpec = useInspectInSpec();
  const dot = entityKey.indexOf('.');
  const kind = dot > 0 ? entityKey.slice(0, dot) : '';
  const text = label ?? (dot > 0 ? entityKey.slice(dot + 1) : entityKey);
  if (CORE_KINDS.has(kind)) {
    return (
      <Link
        to="/w/$ws/e/$key"
        params={{ ws, key: entityKey }}
        search={(prev) => carried(shellSearch.parse(prev))}
        className="t-mono underline decoration-resting underline-offset-2 hover:text-ink hover:decoration-ink"
      >
        {text}
      </Link>
    );
  }
  return (
    <button
      type="button"
      onClick={(ev) => {
        ev.stopPropagation();
        inspectInSpec(entityKey);
      }}
      className="t-mono cursor-pointer text-secondary underline decoration-resting underline-offset-2 hover:text-ink hover:decoration-ink"
    >
      {text}
    </button>
  );
}

export function AvoidChips({
  avoid,
  stems,
}: {
  avoid: readonly string[];
  stems?: readonly string[];
}) {
  if (avoid.length === 0) return null;
  return (
    <div className="flex flex-wrap items-center gap-1.5">
      <span className="t-note text-secondary">Avoid:</span>
      {avoid.map((word) => (
        <span
          key={word}
          className="t-mono border border-forbid/40 bg-forbid-tint px-1.5 py-0.5 text-[11px] text-forbid line-through"
        >
          {word}
        </span>
      ))}
      {stems !== undefined && stems.length > 0 && (
        <span className="t-note text-secondary">
          (stems: <span className="t-mono">{stems.slice(0, 4).join(', ')}</span>
          {stems.length > 4 ? ` +${stems.length - 4}` : ''})
        </span>
      )}
    </div>
  );
}
