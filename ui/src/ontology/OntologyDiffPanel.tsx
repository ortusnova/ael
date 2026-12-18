// Embedded inside Revision diff (`/w/$ws/change`): proves whether removing explicit
// `Component.forbids` during a refactor to quantified `onto.Rule`s lost zero effective boundaries.
import { useQuery } from '@tanstack/react-query';
import { ontologyDiffQuery } from '../ael/api';
import { CapsLabel } from '../atoms';
import { OntoEntityLink } from './shared';

export function OntologyDiffPanel({ ws, base, head }: { ws: string; base: string; head?: string }) {
  const { data } = useQuery({
    ...ontologyDiffQuery(ws, base, head),
    retry: false,
  });

  if (data === undefined || !data.has_changes) return null;

  const lossless = data.dropped_effective_forbids.length === 0 && data.rehomed_forbids.length > 0;

  return (
    <section
      aria-label="Effective-Boundary Ontology Diff"
      className="flex flex-col gap-4 border border-resting bg-panel p-4"
    >
      <div className="flex flex-wrap items-center justify-between gap-2">
        <CapsLabel>Effective-Boundary & Ontology Diff</CapsLabel>
        <span
          className={`t-mono border px-2 py-0.5 text-xs font-semibold ${
            data.dropped_effective_forbids.length > 0
              ? 'border-rose-500/50 bg-rose-500/15 text-rose-700 dark:text-rose-300'
              : 'border-emerald-500/50 bg-emerald-500/15 text-emerald-700 dark:text-emerald-300'
          }`}
        >
          {data.dropped_effective_forbids.length > 0
            ? `${data.dropped_effective_forbids.length} EFFECTIVE BOUNDARY DROPPED`
            : lossless
              ? `LOSSLESS REFACTOR (${data.rehomed_forbids.length}/${data.base_explicit_forbids} RE-HOMED)`
              : '0 EFFECTIVE BOUNDARIES LOST'}
        </span>
      </div>

      {/* Headline numbers */}
      <div className="grid grid-cols-2 gap-2 text-xs sm:grid-cols-4">
        <StatBox
          label="Base explicit forbids"
          value={data.base_explicit_forbids}
          sub="manual Component.forbids"
        />
        <StatBox
          label="Head explicit / rule"
          value={`${data.head_explicit_forbids} / ${data.head_rule_derived_forbids}`}
          sub="explicit / quantified rules"
        />
        <StatBox
          label="Re-homed to rules"
          value={data.rehomed_forbids.length}
          sub="preserved equivalently"
          tone="emerald"
        />
        <StatBox
          label="Dropped / Added"
          value={`${data.dropped_effective_forbids.length} / +${data.added_effective_forbids.length}`}
          sub="effective boundary delta"
          tone={data.dropped_effective_forbids.length > 0 ? 'rose' : 'emerald'}
        />
      </div>

      {/* Dropped effective forbids (real breaking losses) */}
      {data.dropped_effective_forbids.length > 0 && (
        <div className="flex flex-col gap-1.5 border border-rose-500/40 bg-rose-500/10 p-3 text-xs">
          <strong className="text-rose-700 dark:text-rose-300">
            Dropped effective boundaries ({data.dropped_effective_forbids.length}):
          </strong>
          <div className="flex flex-wrap gap-1.5">
            {data.dropped_effective_forbids.map((e) => (
              <span
                key={`${e.source_key}->${e.target_key}`}
                className="t-mono border border-rose-500/40 bg-canvas px-1.5 py-0.5 text-[11px]"
              >
                {e.source_key} ! {e.target_key}
              </span>
            ))}
          </div>
        </div>
      )}

      {/* Re-homed explicit forbids -> quantified rules */}
      {data.rehomed_forbids.length > 0 && (
        <details className="border-resting border-t pt-2">
          <summary className="t-note cursor-pointer text-ink">
            Inspect all {data.rehomed_forbids.length} explicit forbids cleanly re-homed into
            quantified <span className="t-mono">onto.Rule</span>s
          </summary>
          <div className="mt-2 overflow-x-auto border border-resting bg-canvas">
            <table className="w-full border-collapse text-left text-xs">
              <thead>
                <tr className="border-resting border-b text-secondary">
                  <th className="p-2 font-medium">Boundary Edge</th>
                  <th className="p-2 font-medium">Before</th>
                  <th className="p-2 font-medium">After (Quantified Rule)</th>
                </tr>
              </thead>
              <tbody>
                {data.rehomed_forbids.map((rf) => (
                  <tr
                    key={`${rf.source_key}->${rf.target_key}`}
                    className="border-resting border-b last:border-b-0"
                  >
                    <td className="t-mono p-2">
                      <OntoEntityLink entityKey={rf.source_key} />{' '}
                      <span className="text-rose-600 dark:text-rose-400">!</span>{' '}
                      <OntoEntityLink entityKey={rf.target_key} />
                    </td>
                    <td className="t-mono p-2 text-secondary">{rf.from_origin}</td>
                    <td className="t-mono p-2 text-emerald-700 dark:text-emerald-300">
                      rule.{rf.to_rule_id}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </details>
      )}

      {/* Added / Removed Ontology Declarations */}
      {data.entries.length > 0 && (
        <details className="border-resting border-t pt-2">
          <summary className="t-note cursor-pointer text-secondary hover:text-ink">
            Ontology declarations delta ({data.entries.length} added/removed items)
          </summary>
          <div className="mt-2 flex flex-wrap gap-1.5">
            {data.entries.slice(0, 60).map((entry) => (
              <span
                key={`${entry.change}:${entry.kind}:${entry.id}`}
                className={`t-mono border px-1.5 py-0.5 text-[11px] ${
                  entry.change === 'added'
                    ? 'border-emerald-500/35 bg-emerald-500/10 text-emerald-700 dark:text-emerald-300'
                    : 'border-rose-500/35 bg-rose-500/10 text-rose-700 dark:text-rose-300'
                }`}
              >
                {entry.change === 'added' ? '+' : '−'} {entry.kind}.{entry.id}
              </span>
            ))}
            {data.entries.length > 60 && (
              <span className="t-note text-secondary">+{data.entries.length - 60} more</span>
            )}
          </div>
        </details>
      )}
    </section>
  );
}

function StatBox({
  label,
  value,
  sub,
  tone,
}: {
  label: string;
  value: number | string;
  sub: string;
  tone?: 'emerald' | 'rose';
}) {
  const valCls =
    tone === 'emerald'
      ? 'text-emerald-700 dark:text-emerald-300'
      : tone === 'rose'
        ? 'text-rose-700 dark:text-rose-300'
        : 'text-ink';
  return (
    <div className="border border-resting bg-canvas p-2.5">
      <div className="text-[11px] text-secondary">{label}</div>
      <div className={`t-mono mt-0.5 font-semibold text-base ${valCls}`}>{value}</div>
      <div className="text-[10px] text-secondary">{sub}</div>
    </div>
  );
}
