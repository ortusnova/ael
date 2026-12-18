// Shared styling helpers and entity-link primitives for the Path 1 Ontology Workbench views.
import { Link } from '@tanstack/react-router';
import { carried, shellSearch } from '../ael/search';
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
  concept: 'border-resting bg-canvas text-ink',
  container: 'border-blue-500/40 bg-blue-500/10 text-blue-700 dark:text-blue-300',
  data: 'border-emerald-500/40 bg-emerald-500/10 text-emerald-700 dark:text-emerald-300',
  behavior: 'border-amber-500/40 bg-amber-500/10 text-amber-700 dark:text-amber-300',
  contract: 'border-violet-500/40 bg-violet-500/10 text-violet-700 dark:text-violet-300',
  signal: 'border-rose-500/40 bg-rose-500/10 text-rose-700 dark:text-rose-300',
};

export function TermKindPill({ kind }: { kind: string }) {
  const cls = TERM_KIND_BADGE[kind] ?? 'border-resting bg-canvas text-secondary';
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

/** Link to a core AEL entity when `entityKey` belongs to one of the 13 core kinds, else render mono text. */
export function OntoEntityLink({ entityKey, label }: { entityKey: string; label?: string }) {
  const { ws } = useScope();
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
  return <span className="t-mono text-secondary">{text}</span>;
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
          className="t-mono border border-rose-500/35 bg-rose-500/10 px-1.5 py-0.5 text-[11px] text-rose-700 line-through dark:text-rose-300"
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
