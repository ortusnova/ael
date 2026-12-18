// `?view=domain`: Interactive Domain ER Graph, Representation Triad Matrix, and Behavioral Units.
import { useSuspenseQuery } from '@tanstack/react-query';
import { ontologyQuery } from '../ael/api';
import type { OntologyReport } from '../ael/schema';
import { Document, DocumentRow, SubjectHeader } from '../app/document';
import { CapsLabel } from '../atoms';
import { AvoidChips, OntoEntityLink, TermKindPill } from './shared';

export function DomainView({ ws }: { ws: string }) {
  const ontology = useSuspenseQuery(ontologyQuery(ws)).data;

  return (
    <Document label="Domain Model">
      <DocumentRow
        main={
          <div className="flex flex-col gap-8">
            <SubjectHeader title="Domain Model, Triad & Units">
              <p className="t-note">
                Canonical domain data ({ontology.datums.length} datums, {ontology.signals.length}{' '}
                signals), entity relationships, representation triad matrix, and
                single-responsibility behavioral units ({ontology.units.length}).
              </p>
            </SubjectHeader>

            {/* 1. Domain Entity-Relationship Diagram */}
            {ontology.datums.length > 0 && (
              <section className="flex flex-col gap-3">
                <CapsLabel>Domain Entity-Relationship Graph</CapsLabel>
                <DomainErDiagram ontology={ontology} />
              </section>
            )}

            {/* 2. Representation Triad Matrix */}
            {ontology.triad_matrix.length > 0 && (
              <section className="flex flex-col gap-3">
                <CapsLabel>Representation Triad Matrix (Memory / Wire / Disk / Mapper)</CapsLabel>
                <div className="overflow-x-auto border border-resting bg-panel">
                  <table className="w-full border-collapse text-left text-xs">
                    <thead>
                      <tr className="border-resting border-b bg-canvas text-secondary">
                        <th className="p-2.5 font-medium">Domain Datum</th>
                        <th className="p-2.5 font-medium">Owner</th>
                        <th className="p-2.5 text-center font-medium">DataClass (Mem)</th>
                        <th className="p-2.5 text-center font-medium">WireFormat (DTO)</th>
                        <th className="p-2.5 text-center font-medium">DiskFormat (DB)</th>
                        <th className="p-2.5 text-center font-medium">DataMapper</th>
                        <th className="p-2.5 text-center font-medium">AppendOnly</th>
                        <th className="p-2.5 font-medium">Overrides / Traits</th>
                      </tr>
                    </thead>
                    <tbody>
                      {ontology.triad_matrix.map((row) => (
                        <tr
                          key={row.datum_id}
                          className="border-resting border-b last:border-b-0 hover:bg-selection/40"
                        >
                          <td className="p-2.5">
                            <div className="font-medium text-ink">{row.title}</div>
                            <div className="t-mono text-[11px] text-secondary">{row.datum_id}</div>
                          </td>
                          <td className="p-2.5">
                            {row.owner != null ? (
                              <OntoEntityLink entityKey={row.owner} />
                            ) : (
                              <span className="text-secondary">—</span>
                            )}
                          </td>
                          <TriadCell active={row.has_data_class} />
                          <TriadCell active={row.has_wire_format} />
                          <TriadCell active={row.has_disk_format} />
                          <TriadCell active={row.has_data_mapper} />
                          <TriadCell active={row.append_only} accent="amber" />
                          <td className="p-2.5 text-secondary">
                            {[...row.other_traits, ...row.override_notes].join(' · ') || '—'}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              </section>
            )}

            {/* 3. Domain Datum Cards with Relationships & Avoid Lists */}
            {ontology.datums.length > 0 && (
              <section className="flex flex-col gap-3">
                <CapsLabel>Domain Data Catalog ({ontology.datums.length})</CapsLabel>
                <div className="grid grid-cols-1 gap-3 md:grid-cols-2">
                  {ontology.datums.map((d) => (
                    <article
                      key={d.id}
                      className="flex flex-col gap-2 border border-resting bg-panel p-3.5"
                    >
                      <div className="flex items-center justify-between gap-2">
                        <div>
                          <span className="t-subtitle">{d.title}</span>{' '}
                          <span className="t-mono text-xs text-secondary">{d.id}</span>
                        </div>
                        <TermKindPill kind="data" />
                      </div>
                      <p className="t-body text-sm">{d.statement}</p>
                      <AvoidChips avoid={d.avoid} />
                      {d.relates.length > 0 && (
                        <ul className="flex flex-col gap-1 border-resting border-t pt-2 text-xs">
                          {d.relates.map((rel) => (
                            <li
                              key={`${rel.verb}:${rel.target_key}`}
                              className="flex flex-wrap items-center gap-1.5"
                            >
                              <span className="t-mono text-emerald-700 dark:text-emerald-300">
                                —{rel.verb}
                                {rel.cardinality !== undefined ? ` (${rel.cardinality})` : ''}→
                              </span>
                              <OntoEntityLink entityKey={rel.target_key} />
                            </li>
                          ))}
                        </ul>
                      )}
                      <div className="flex flex-wrap gap-x-4 gap-y-1 text-xs text-secondary">
                        {d.owner != null && (
                          <span>
                            Owner: <OntoEntityLink entityKey={d.owner} />
                          </span>
                        )}
                        {d.state != null && (
                          <span>
                            State: <OntoEntityLink entityKey={d.state} />
                          </span>
                        )}
                      </div>
                    </article>
                  ))}
                </div>
              </section>
            )}

            {/* 4. Single-Responsibility Behavioral Units */}
            {ontology.units.length > 0 && (
              <section className="flex flex-col gap-3">
                <CapsLabel>
                  Single-Responsibility Behavioral Units ({ontology.units.length})
                </CapsLabel>
                <div className="grid grid-cols-1 gap-3 md:grid-cols-2">
                  {ontology.units.map((u) => (
                    <article
                      key={u.id}
                      className="flex flex-col gap-2 border border-resting bg-panel p-3.5"
                    >
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <div>
                          <span className="t-subtitle">{u.title}</span>{' '}
                          <span className="t-mono text-xs text-secondary">{u.id}</span>
                        </div>
                        <div className="flex flex-wrap gap-1">
                          {u.roles.map((r) => (
                            <span
                              key={r}
                              className="t-mono border border-amber-500/40 bg-amber-500/10 px-1.5 py-0.5 text-[11px] text-amber-800 dark:text-amber-300"
                            >
                              {r}
                            </span>
                          ))}
                        </div>
                      </div>
                      <p className="t-body text-sm">{u.statement}</p>
                      <div className="flex flex-wrap gap-x-4 gap-y-1 text-xs text-secondary">
                        <span>
                          Component: <OntoEntityLink entityKey={u.in_component} />
                        </span>
                        {u.operations.length > 0 && (
                          <span className="flex flex-wrap items-center gap-1.5">
                            Ops:
                            {u.operations.map((op) => (
                              <OntoEntityLink key={op} entityKey={op} />
                            ))}
                          </span>
                        )}
                        {u.preserves.length > 0 && (
                          <span className="flex flex-wrap items-center gap-1.5">
                            Preserves:
                            {u.preserves.map((inv) => (
                              <OntoEntityLink key={inv} entityKey={inv} />
                            ))}
                          </span>
                        )}
                      </div>
                      {u.code.length > 0 && (
                        <div className="flex flex-wrap gap-1.5 pt-1">
                          {u.code.map((sym) => (
                            <span
                              key={sym}
                              className="t-mono border border-resting bg-canvas px-1.5 py-0.5 text-[11px]"
                            >
                              {sym}
                            </span>
                          ))}
                        </div>
                      )}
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

function TriadCell({
  active,
  accent = 'emerald',
}: {
  active: boolean;
  accent?: 'emerald' | 'amber';
}) {
  return (
    <td className="p-2.5 text-center">
      {active ? (
        <span
          className={`inline-flex h-5 w-5 items-center justify-center border font-semibold text-xs ${
            accent === 'amber'
              ? 'border-amber-500/40 bg-amber-500/15 text-amber-700 dark:text-amber-300'
              : 'border-emerald-500/40 bg-emerald-500/15 text-emerald-700 dark:text-emerald-300'
          }`}
        >
          ✓
        </span>
      ) : (
        <span className="text-secondary">—</span>
      )}
    </td>
  );
}

/** Deterministic grid-based ER diagram showing Datum & Signal nodes and typed Relation arrows. */
function DomainErDiagram({ ontology }: { ontology: OntologyReport }) {
  const nodes = [
    ...ontology.datums.map((d) => ({
      key: `datum.${d.id}`,
      id: d.id,
      title: d.title,
      kind: 'data' as const,
      owner: d.owner,
      relates: d.relates,
    })),
    ...ontology.signals.map((s) => ({
      key: `signal.${s.id}`,
      id: s.id,
      title: s.title,
      kind: 'signal' as const,
      owner: s.owner,
      relates: [
        ...s.relates,
        ...(s.payload !== undefined
          ? [
              {
                verb: 'carries',
                target_kind: 'datum',
                target_id: s.payload,
                target_key: `datum.${s.payload}`,
                cardinality: '1',
              },
            ]
          : []),
      ],
    })),
  ];

  const cols = Math.min(3, Math.max(1, nodes.length));
  const cardW = 220;
  const cardH = 66;
  const gapX = 76;
  const gapY = 58;
  const pad = 24;

  const pos = new Map<string, { x: number; y: number }>();
  nodes.forEach((node, idx) => {
    const col = idx % cols;
    const row = Math.floor(idx / cols);
    pos.set(node.key, {
      x: pad + col * (cardW + gapX),
      y: pad + row * (cardH + gapY),
    });
  });

  const rows = Math.ceil(nodes.length / cols);
  const width = pad * 2 + cols * cardW + Math.max(0, cols - 1) * gapX;
  const height = pad * 2 + rows * cardH + Math.max(0, rows - 1) * gapY;

  const edges: { from: string; to: string; label: string }[] = [];
  for (const node of nodes) {
    for (const rel of node.relates) {
      if (pos.has(rel.target_key)) {
        edges.push({
          from: node.key,
          to: rel.target_key,
          label: `${rel.verb}${rel.cardinality !== undefined ? ` (${rel.cardinality})` : ''}`,
        });
      }
    }
  }

  return (
    <div className="overflow-x-auto border border-resting bg-canvas p-2">
      <svg
        width={width}
        height={height}
        viewBox={`0 0 ${width} ${height}`}
        className="block max-w-none"
        role="img"
        aria-label="Domain Entity-Relationship Diagram"
      >
        <defs>
          <marker
            id="onto-arrow"
            viewBox="0 0 10 10"
            refX="9"
            refY="5"
            markerWidth="6"
            markerHeight="6"
            orient="auto-start-reverse"
          >
            <path d="M 0 1 L 10 5 L 0 9 z" className="fill-emerald-600 dark:fill-emerald-400" />
          </marker>
        </defs>

        {edges.map((e) => {
          const a = pos.get(e.from);
          const b = pos.get(e.to);
          if (!a || !b) return null;
          const x1 = a.x + cardW / 2;
          const y1 = a.y + cardH / 2;
          const x2 = b.x + cardW / 2;
          const y2 = b.y + cardH / 2;
          const dx = x2 - x1;
          const dy = y2 - y1;
          const dist = Math.hypot(dx, dy) || 1;
          const ux = dx / dist;
          const uy = dy / dist;
          const sx = x1 + ux * (cardW * 0.42);
          const sy = y1 + uy * (cardH * 0.45);
          const ex = x2 - ux * (cardW * 0.46);
          const ey = y2 - uy * (cardH * 0.48);
          const mx = (sx + ex) / 2;
          const my = (sy + ey) / 2 - 6;
          return (
            <g key={`${e.from}->${e.to}:${e.label}`}>
              <line
                x1={sx}
                y1={sy}
                x2={ex}
                y2={ey}
                strokeWidth="1.5"
                markerEnd="url(#onto-arrow)"
                className="stroke-emerald-600/70 dark:stroke-emerald-400/70"
              />
              <text
                x={mx}
                y={my}
                textAnchor="middle"
                className="fill-secondary font-mono text-[10px]"
              >
                {e.label}
              </text>
            </g>
          );
        })}

        {nodes.map((node) => {
          const p = pos.get(node.key);
          if (!p) return null;
          const isSignal = node.kind === 'signal';
          return (
            <g key={node.key} transform={`translate(${p.x}, ${p.y})`}>
              <rect
                width={cardW}
                height={cardH}
                rx="3"
                className="fill-panel stroke-resting"
                strokeWidth="1.25"
              />
              <rect
                width="4"
                height={cardH}
                rx="1"
                className={isSignal ? 'fill-rose-500' : 'fill-emerald-500'}
              />
              <text x="14" y="25" className="fill-ink font-semibold text-[13px]">
                {node.title}
              </text>
              <text x="14" y="42" className="fill-secondary font-mono text-[10.5px]">
                {node.id}
              </text>
              {node.owner != null && (
                <text x="14" y="57" className="fill-secondary text-[10px]">
                  owner: {node.owner.replace(/^component\./, '')}
                </text>
              )}
            </g>
          );
        })}
      </svg>
    </div>
  );
}
