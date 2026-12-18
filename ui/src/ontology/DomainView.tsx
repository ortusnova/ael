// `?view=domain`: Interactive ELK-laid-out Domain ER Graph, Representation Triad Matrix, and Behavioral Units.
import { useSuspenseQuery } from '@tanstack/react-query';
import { useSearch } from '@tanstack/react-router';
import { type PointerEvent, useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { ontologyQuery } from '../ael/api';
import type { OntologyReport } from '../ael/schema';
import { shellSearch } from '../ael/search';
import { Document, DocumentRow, SubjectHeader } from '../app/document';
import { type LabeledGraphGeometry, layoutLabeledGraph } from '../atlas/elk';
import { CapsLabel } from '../atoms';
import type { Box, Point } from '../diagrams/geometry';
import { AvoidChips, OntoEntityLink, TermKindPill, useInspectInSpec } from './shared';

export function DomainView({ ws }: { ws: string }) {
  const ontology = useSuspenseQuery(ontologyQuery(ws)).data;
  const rawSearch = useSearch({ strict: false });
  const at = shellSearch.parse(rawSearch).at;
  const inspectInSpec = useInspectInSpec();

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
                <DomainErDiagram ontology={ontology} activeAt={at} onInspect={inspectInSpec} />
              </section>
            )}

            {/* 2. Representation Triad Matrix */}
            {ontology.triad_matrix.length > 0 && (
              <section className="flex flex-col gap-3">
                <CapsLabel>Representation Triad Matrix (Memory / Wire / Disk / Mapper)</CapsLabel>
                <div className="overflow-x-auto border border-resting bg-panel">
                  <table className="w-full border-collapse text-left text-xs">
                    <thead>
                      <tr className="border-resting border-b bg-ground text-secondary">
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
                      {ontology.triad_matrix.map((row) => {
                        const rowKey = `datum.${row.datum_id}`;
                        const activeRow = at === rowKey;
                        return (
                          <tr
                            key={row.datum_id}
                            className={`border-resting border-b last:border-b-0 ${
                              activeRow ? 'bg-selection/70' : 'hover:bg-selection/40'
                            }`}
                          >
                            <td className="p-2.5">
                              <button
                                type="button"
                                onClick={() => inspectInSpec(rowKey)}
                                className="cursor-pointer text-left hover:underline"
                              >
                                <div className="font-medium text-ink">{row.title}</div>
                                <div className="t-mono text-[11px] text-secondary">
                                  {row.datum_id}
                                </div>
                              </button>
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
                            <TriadCell active={row.append_only} accent="reasoning" />
                            <td className="p-2.5 text-secondary">
                              {[...row.other_traits, ...row.override_notes].join(' · ') || '—'}
                            </td>
                          </tr>
                        );
                      })}
                    </tbody>
                  </table>
                </div>
              </section>
            )}

            {/* 3. Domain Datum Cards with Relationships & Avoid Lists */}
            {ontology.datums.length > 0 && (
              <section className="flex flex-col gap-3">
                <CapsLabel>Domain Data Catalog ({ontology.datums.length})</CapsLabel>
                <div className="grid grid-cols-1 gap-3">
                  {ontology.datums.map((d) => {
                    const datumKey = `datum.${d.id}`;
                    return (
                      <article
                        key={d.id}
                        className={`flex min-w-0 flex-col gap-2 border p-3.5 ${
                          at === datumKey
                            ? 'border-accent bg-selection/40'
                            : 'border-resting bg-panel'
                        }`}
                      >
                        <div className="flex flex-wrap items-center justify-between gap-2">
                          <button
                            type="button"
                            onClick={() => inspectInSpec(datumKey)}
                            className="cursor-pointer text-left hover:underline"
                          >
                            <span className="t-subtitle">{d.title}</span>{' '}
                            <span className="t-mono text-xs text-secondary">{d.id}</span>
                          </button>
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
                                <span className="t-mono text-layer-behavior">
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
                    );
                  })}
                </div>
              </section>
            )}

            {/* 4. Single-Responsibility Behavioral Units */}
            {ontology.units.length > 0 && (
              <section className="flex flex-col gap-3">
                <CapsLabel>
                  Single-Responsibility Behavioral Units ({ontology.units.length})
                </CapsLabel>
                <div className="grid grid-cols-1 gap-3">
                  {ontology.units.map((u) => {
                    const unitKey = `unit.${u.id}`;
                    return (
                      <article
                        key={u.id}
                        className={`flex min-w-0 flex-col gap-2 border p-3.5 ${
                          at === unitKey
                            ? 'border-accent bg-selection/40'
                            : 'border-resting bg-panel'
                        }`}
                      >
                        <div className="flex flex-wrap items-center justify-between gap-2">
                          <button
                            type="button"
                            onClick={() => inspectInSpec(unitKey)}
                            className="cursor-pointer text-left hover:underline"
                          >
                            <span className="t-subtitle">{u.title}</span>{' '}
                            <span className="t-mono text-xs text-secondary">{u.id}</span>
                          </button>
                          <div className="flex flex-wrap gap-1">
                            {u.roles.map((r) => (
                              <span
                                key={r}
                                className="t-mono border border-layer-reasoning/40 bg-tint-reasoning px-1.5 py-0.5 text-[11px] text-layer-reasoning"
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
                                className="t-mono border border-resting bg-ground px-1.5 py-0.5 text-[11px]"
                              >
                                {sym}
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
          </div>
        }
      />
    </Document>
  );
}

function TriadCell({
  active,
  accent = 'behavior',
}: {
  active: boolean;
  accent?: 'behavior' | 'reasoning';
}) {
  return (
    <td className="p-2.5 text-center">
      {active ? (
        <span
          className={`inline-flex h-5 w-5 items-center justify-center border font-semibold text-xs ${
            accent === 'reasoning'
              ? 'border-layer-reasoning/40 bg-tint-reasoning text-layer-reasoning'
              : 'border-layer-behavior/40 bg-tint-behavior text-layer-behavior'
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

interface ErNode {
  key: string;
  id: string;
  title: string;
  statement: string;
  kind: 'data' | 'signal';
  owner?: string;
  state?: string;
  traits: readonly string[];
  relates: {
    verb: string;
    target_key: string;
    cardinality?: string;
  }[];
}

interface ErEdge {
  id: string;
  src: string;
  dst: string;
  upper: string;
  /** Short pill label rendered on the diagram (kept compact to eliminate label clutter). */
  label: string;
  /** Full relation description shown in the inspector bar and tooltips. */
  detail: string;
  reciprocal: boolean;
  isHubEdge: boolean;
  hubKey?: string;
}

interface Viewport {
  x: number;
  y: number;
  k: number;
}

const CARD_W = 240;
const CARD_H = 74;
const LABEL_H = 20;
const HUB_INDEGREE_THRESHOLD = 6;
const MIN_ZOOM = 0.35;
const MAX_ZOOM = 2.25;
const MIN_INITIAL_READABLE_ZOOM = 0.8;

const CHILD_TO_PARENT_VERBS = new Set([
  'belongs_to',
  'follows_flow',
  'tracks_epic',
  'tracks_story',
  'tracks_goal',
  'decided_by',
  'owned_by',
  'approves',
  'references',
  'compiled_from',
  'derived_from',
]);

function truncateText(text: string, maxChars: number): string {
  if (text.length <= maxChars) return text;
  return `${text.slice(0, maxChars - 1)}…`;
}

function estimateLabelWidth(text: string): number {
  return Math.max(58, Math.ceil(text.length * 6.5) + 16);
}

function polylinePath(points: readonly Point[]): string {
  if (points.length === 0) return '';
  return points
    .map((p, i) => `${i === 0 ? 'M' : 'L'} ${p.x.toFixed(1)} ${p.y.toFixed(1)}`)
    .join(' ');
}

function fallbackLabelBox(points: readonly Point[], w: number, h: number): Box {
  const first = points[0];
  if (!first) return { x: 0, y: 0, w, h };
  const second = points[1];
  if (!second) return { x: first.x - w / 2, y: first.y - h / 2, w, h };
  let bestLen = -1;
  let cx = (first.x + second.x) / 2;
  let cy = (first.y + second.y) / 2;
  for (let i = 0; i < points.length - 1; i++) {
    const a = points[i];
    const b = points[i + 1];
    if (!a || !b) continue;
    const len = Math.hypot(b.x - a.x, b.y - a.y);
    if (len > bestLen) {
      bestLen = len;
      cx = (a.x + b.x) / 2;
      cy = (a.y + b.y) / 2;
    }
  }
  return { x: cx - w / 2, y: cy - h / 2, w, h };
}

function clampZoom(k: number): number {
  return Math.min(MAX_ZOOM, Math.max(MIN_ZOOM, k));
}

/** Interactive ELK-laid-out ER diagram with drag-pan, wheel-zoom, non-overlapping labels, and spec sidebar sync. */
function DomainErDiagram({
  ontology,
  activeAt,
  onInspect,
}: {
  ontology: OntologyReport;
  activeAt: string | undefined;
  onInspect: (key: string | undefined) => void;
}) {
  const [showHubEdges, setShowHubEdges] = useState(false);
  const [expanded, setExpanded] = useState(false);
  const [hoveredKey, setHoveredKey] = useState<string | null>(null);
  const [view, setView] = useState<Viewport>({ x: 24, y: 24, k: 1 });
  const [dragging, setDragging] = useState(false);

  const stageRef = useRef<HTMLDivElement | null>(null);
  const dragRef = useRef<{
    pointerId: number;
    startX: number;
    startY: number;
    origX: number;
    origY: number;
    moved: boolean;
  } | null>(null);
  const suppressNextClickRef = useRef(false);

  const { nodes, nodeByKey, allEdges, hubTargets, collapsedHubByNode, selfLoopsByNode } =
    useMemo(() => {
      const list: ErNode[] = [
        ...ontology.datums.map((d) => ({
          key: `datum.${d.id}`,
          id: d.id,
          title: d.title,
          statement: d.statement,
          kind: 'data' as const,
          owner: d.owner ?? undefined,
          state: d.state ?? undefined,
          traits: d.effective_traits,
          relates: d.relates.map((r) => ({
            verb: r.verb,
            target_key: r.target_key,
            cardinality: r.cardinality ?? undefined,
          })),
        })),
        ...ontology.signals.map((s) => ({
          key: `signal.${s.id}`,
          id: s.id,
          title: s.title,
          statement: s.statement,
          kind: 'signal' as const,
          owner: s.owner ?? undefined,
          traits: s.traits,
          relates: [
            ...s.relates.map((r) => ({
              verb: r.verb,
              target_key: r.target_key,
              cardinality: r.cardinality ?? undefined,
            })),
            ...(s.payload !== undefined
              ? [
                  {
                    verb: 'carries',
                    target_key: `datum.${s.payload}`,
                    cardinality: '1',
                  },
                ]
              : []),
          ],
        })),
      ];

      const byKey = new Map(list.map((n) => [n.key, n]));

      const belongsInCount = new Map<string, number>();
      for (const n of list) {
        for (const rel of n.relates) {
          if (rel.verb === 'belongs_to' && byKey.has(rel.target_key)) {
            belongsInCount.set(rel.target_key, (belongsInCount.get(rel.target_key) ?? 0) + 1);
          }
        }
      }
      const hubs = new Map<string, { title: string; id: string; count: number }>();
      for (const [k, count] of belongsInCount) {
        if (count >= HUB_INDEGREE_THRESHOLD) {
          const n = byKey.get(k);
          if (n) hubs.set(k, { title: n.title, id: n.id, count });
        }
      }

      type RawRel = { from: string; to: string; verb: string; cardinality?: string };
      const rawRels: RawRel[] = [];
      const selfLoops = new Map<string, string[]>();
      for (const n of list) {
        for (const rel of n.relates) {
          if (!byKey.has(rel.target_key)) continue;
          if (rel.target_key === n.key) {
            const text = `${rel.verb}${rel.cardinality !== undefined ? ` (${rel.cardinality})` : ''}`;
            const prev = selfLoops.get(n.key) ?? [];
            if (!prev.includes(text)) prev.push(text);
            selfLoops.set(n.key, prev);
            continue;
          }
          rawRels.push({
            from: n.key,
            to: rel.target_key,
            verb: rel.verb,
            cardinality: rel.cardinality,
          });
        }
      }

      const fmtRel = (r: RawRel) =>
        `${r.verb}${r.cardinality !== undefined ? ` (${r.cardinality})` : ''}`;

      const consumed = new Set<number>();
      const edges: ErEdge[] = [];
      const hubMap = new Map<string, string[]>();

      for (let i = 0; i < rawRels.length; i++) {
        if (consumed.has(i)) continue;
        const a = rawRels[i];
        if (!a) continue;
        const isHub = a.verb === 'belongs_to' && hubs.has(a.to);
        if (isHub) {
          const hub = hubs.get(a.to);
          if (hub) {
            const prev = hubMap.get(a.from) ?? [];
            if (!prev.includes(hub.id)) prev.push(hub.id);
            hubMap.set(a.from, prev);
          }
        }

        let reciprocal: RawRel | undefined;
        for (let j = i + 1; j < rawRels.length; j++) {
          if (consumed.has(j)) continue;
          const cand = rawRels[j];
          if (cand && cand.from === a.to && cand.to === a.from) {
            consumed.add(j);
            reciprocal = cand;
            break;
          }
        }

        if (reciprocal) {
          const aIsChildToParent = CHILD_TO_PARENT_VERBS.has(a.verb);
          const parent = aIsChildToParent ? a.to : a.from;
          const child = aIsChildToParent ? a.from : a.to;
          const topRel = aIsChildToParent ? reciprocal : a;
          const botRel = aIsChildToParent ? a : reciprocal;
          const cardPair =
            botRel.cardinality !== undefined && topRel.cardinality !== undefined
              ? `${botRel.cardinality}:${topRel.cardinality}`
              : (topRel.cardinality ?? botRel.cardinality);
          edges.push({
            id: `${parent}<->${child}:${topRel.verb}`,
            src: parent,
            dst: child,
            upper: parent,
            label: cardPair !== undefined ? `${topRel.verb} (${cardPair})` : topRel.verb,
            detail: `${fmtRel(topRel)} · ${fmtRel(botRel)}`,
            reciprocal: true,
            isHubEdge: false,
          });
        } else {
          const upper = CHILD_TO_PARENT_VERBS.has(a.verb) ? a.to : a.from;
          edges.push({
            id: `${a.from}->${a.to}:${a.verb}`,
            src: a.from,
            dst: a.to,
            upper,
            label: fmtRel(a),
            detail: fmtRel(a),
            reciprocal: false,
            isHubEdge: isHub,
            hubKey: isHub ? a.to : undefined,
          });
        }
      }

      return {
        nodes: list,
        nodeByKey: byKey,
        allEdges: edges,
        hubTargets: hubs,
        collapsedHubByNode: hubMap,
        selfLoopsByNode: selfLoops,
      };
    }, [ontology]);

  const visibleEdges = useMemo(
    () => (showHubEdges ? allEdges : allEdges.filter((e) => !e.isHubEdge)),
    [allEdges, showHubEdges],
  );

  // Keep the ER canvas focused on connected entities; show standalone entities cleanly below
  // so disconnected nodes don't bloat the layout width and crush font sizes on laptops.
  const { canvasNodes, standaloneNodes } = useMemo(() => {
    if (visibleEdges.length === 0) {
      return { canvasNodes: nodes, standaloneNodes: [] as ErNode[] };
    }
    const connected = new Set<string>();
    for (const e of visibleEdges) {
      connected.add(e.src);
      connected.add(e.dst);
    }
    return {
      canvasNodes: nodes.filter((n) => connected.has(n.key)),
      standaloneNodes: nodes.filter((n) => !connected.has(n.key)),
    };
  }, [nodes, visibleEdges]);

  const [geometry, setGeometry] = useState<LabeledGraphGeometry | null>(null);

  useEffect(() => {
    let cancelled = false;
    const boxes = canvasNodes.map((n) => ({ key: n.key, w: CARD_W, h: CARD_H }));
    const links = visibleEdges.map((e) => ({
      id: e.id,
      src: e.src,
      dst: e.dst,
      upper: e.upper,
      label: e.label,
      labelW: estimateLabelWidth(e.label),
      labelH: LABEL_H,
    }));
    layoutLabeledGraph({ nodes: boxes, links })
      .then((geo) => {
        if (!cancelled) setGeometry(geo);
      })
      .catch(() => {
        // Fallback handled by null geometry state
      });
    return () => {
      cancelled = true;
    };
  }, [canvasNodes, visibleEdges]);

  const fitViewport = useCallback(
    (respectReadableFloor: boolean) => {
      const el = stageRef.current;
      if (!el || !geometry || geometry.width <= 0 || geometry.height <= 0) return;
      const rect = el.getBoundingClientRect();
      const pad = 28;
      const availW = Math.max(200, rect.width - pad * 2);
      const availH = Math.max(200, rect.height - pad * 2);
      const fitK = Math.min(availW / geometry.width, availH / geometry.height, 1.05);
      const k = clampZoom(respectReadableFloor ? Math.max(MIN_INITIAL_READABLE_ZOOM, fitK) : fitK);
      const renderedW = geometry.width * k;
      const renderedH = geometry.height * k;
      const x = renderedW < rect.width ? (rect.width - renderedW) / 2 : pad;
      const y = renderedH < rect.height ? (rect.height - renderedH) / 2 : pad;
      setView({ x, y, k });
    },
    [geometry],
  );

  // Auto-position at a readable scale whenever layout geometry changes.
  useEffect(() => {
    if (geometry !== null) {
      fitViewport(true);
    }
  }, [geometry, fitViewport]);

  // Ctrl/Cmd + wheel zooms toward cursor; plain wheel scrolls the page normally.
  useEffect(() => {
    const el = stageRef.current;
    if (!el) return;
    const onWheel = (ev: WheelEvent) => {
      if (!ev.ctrlKey && !ev.metaKey) return;
      ev.preventDefault();
      const rect = el.getBoundingClientRect();
      const cx = ev.clientX - rect.left;
      const cy = ev.clientY - rect.top;
      const factor = Math.exp(-ev.deltaY * 0.0025);
      setView((prev) => {
        const nextK = clampZoom(prev.k * factor);
        const ratio = nextK / prev.k;
        return {
          k: nextK,
          x: cx - (cx - prev.x) * ratio,
          y: cy - (cy - prev.y) * ratio,
        };
      });
    };
    el.addEventListener('wheel', onWheel, { passive: false });
    return () => el.removeEventListener('wheel', onWheel);
  }, []);

  const zoomBy = (factor: number) => {
    const el = stageRef.current;
    if (!el) return;
    const rect = el.getBoundingClientRect();
    const cx = rect.width / 2;
    const cy = rect.height / 2;
    setView((prev) => {
      const nextK = clampZoom(prev.k * factor);
      const ratio = nextK / prev.k;
      return {
        k: nextK,
        x: cx - (cx - prev.x) * ratio,
        y: cy - (cy - prev.y) * ratio,
      };
    });
  };

  const resetTo100 = () => {
    const el = stageRef.current;
    if (!el || !geometry) {
      setView({ x: 24, y: 24, k: 1 });
      return;
    }
    const rect = el.getBoundingClientRect();
    const x = geometry.width < rect.width ? (rect.width - geometry.width) / 2 : 24;
    const y = geometry.height < rect.height ? (rect.height - geometry.height) / 2 : 24;
    setView({ x, y, k: 1 });
  };

  const onPointerDown = (ev: PointerEvent<HTMLDivElement>) => {
    if (ev.button !== 0) return;
    suppressNextClickRef.current = false;
    dragRef.current = {
      pointerId: ev.pointerId,
      startX: ev.clientX,
      startY: ev.clientY,
      origX: view.x,
      origY: view.y,
      moved: false,
    };
  };

  const onPointerMove = (ev: PointerEvent<HTMLDivElement>) => {
    const d = dragRef.current;
    if (!d || d.pointerId !== ev.pointerId) return;
    const dx = ev.clientX - d.startX;
    const dy = ev.clientY - d.startY;
    if (!d.moved && Math.hypot(dx, dy) >= 4) {
      d.moved = true;
      suppressNextClickRef.current = true;
      ev.currentTarget.setPointerCapture(ev.pointerId);
      setDragging(true);
    }
    if (d.moved) {
      setView((prev) => ({ ...prev, x: d.origX + dx, y: d.origY + dy }));
    }
  };

  const onPointerUp = (ev: PointerEvent<HTMLDivElement>) => {
    const d = dragRef.current;
    if (!d || d.pointerId !== ev.pointerId) return;
    if (d.moved && ev.currentTarget.hasPointerCapture(ev.pointerId)) {
      ev.currentTarget.releasePointerCapture(ev.pointerId);
    }
    dragRef.current = null;
    setDragging(false);
    if (!d.moved && ev.target === ev.currentTarget) {
      onInspect(undefined);
    }
  };

  const selectedKey = activeAt !== undefined && nodeByKey.has(activeAt) ? activeAt : null;
  const activeKey = selectedKey ?? hoveredKey;

  const { activeEdgeIds, activeNodeKeys } = useMemo(() => {
    if (!activeKey) return { activeEdgeIds: null, activeNodeKeys: null };
    const edgeSet = new Set<string>();
    const nodeSet = new Set<string>([activeKey]);
    for (const e of visibleEdges) {
      if (e.src === activeKey || e.dst === activeKey) {
        edgeSet.add(e.id);
        nodeSet.add(e.src);
        nodeSet.add(e.dst);
      }
    }
    return { activeEdgeIds: edgeSet, activeNodeKeys: nodeSet };
  }, [activeKey, visibleEdges]);

  const edgeById = useMemo(() => new Map(visibleEdges.map((e) => [e.id, e])), [visibleEdges]);

  const selectedNode = selectedKey ? nodeByKey.get(selectedKey) : undefined;
  const selectedRelations = useMemo(() => {
    if (!selectedKey) return { outgoing: [] as ErEdge[], incoming: [] as ErEdge[] };
    return {
      outgoing: allEdges.filter((e) => e.src === selectedKey),
      incoming: allEdges.filter((e) => e.dst === selectedKey),
    };
  }, [selectedKey, allEdges]);

  const hubSummary = [...hubTargets.values()];

  return (
    <div className="flex flex-col border border-resting bg-ground">
      {/* Toolbar */}
      <div className="flex flex-wrap items-center justify-between gap-2 border-resting border-b bg-panel px-3 py-2 text-xs">
        <div className="flex flex-wrap items-center gap-2.5">
          <span className="t-note text-secondary">
            {canvasNodes.length} graphed · {visibleEdges.length}
            {visibleEdges.length !== allEdges.length ? ` / ${allEdges.length}` : ''} links
          </span>
          {hubSummary.length > 0 && (
            <button
              type="button"
              onClick={() => setShowHubEdges((v) => !v)}
              className={`border px-2 py-0.5 text-[11px] transition-colors ${
                showHubEdges
                  ? 'border-accent bg-selection text-ink'
                  : 'border-resting bg-raised text-secondary hover:text-ink'
              }`}
            >
              {showHubEdges ? 'Hide' : 'Show'}{' '}
              {hubSummary.map((h) => `${h.title} (${h.count})`).join(', ')} ownership edges
            </button>
          )}
          {selectedKey !== null && (
            <button
              type="button"
              onClick={() => onInspect(undefined)}
              className="border border-resting bg-raised px-2 py-0.5 text-[11px] text-secondary hover:text-ink"
            >
              Clear selection
            </button>
          )}
        </div>

        <div className="flex items-center gap-1">
          <span className="mr-2 hidden text-[11px] text-secondary xl:inline">
            Drag to pan · Ctrl+scroll to zoom
          </span>
          <button
            type="button"
            onClick={() => fitViewport(false)}
            className="border border-resting bg-raised px-2 py-0.5 text-[11px] text-secondary hover:text-ink"
          >
            Fit all
          </button>
          <button
            type="button"
            onClick={resetTo100}
            className="border border-resting bg-raised px-2 py-0.5 text-[11px] text-secondary hover:text-ink"
          >
            100%
          </button>
          <button
            type="button"
            onClick={() => zoomBy(1 / 1.2)}
            className="border border-resting bg-raised px-1.5 py-0.5 text-[11px] text-secondary hover:text-ink"
            aria-label="Zoom out"
          >
            −
          </button>
          <span className="t-mono w-10 text-center text-[11px] text-secondary">
            {Math.round(view.k * 100)}%
          </span>
          <button
            type="button"
            onClick={() => zoomBy(1.2)}
            className="border border-resting bg-raised px-1.5 py-0.5 text-[11px] text-secondary hover:text-ink"
            aria-label="Zoom in"
          >
            +
          </button>
          <button
            type="button"
            onClick={() => setExpanded((v) => !v)}
            className="ml-1 border border-resting bg-raised px-2 py-0.5 text-[11px] text-secondary hover:text-ink"
          >
            {expanded ? 'Compact' : 'Expand'}
          </button>
        </div>
      </div>

      {/* Interactive Pan/Zoom Stage */}
      <div
        ref={stageRef}
        onPointerDown={onPointerDown}
        onPointerMove={onPointerMove}
        onPointerUp={onPointerUp}
        onPointerCancel={onPointerUp}
        className={`relative select-none overflow-hidden bg-ground ${
          expanded ? 'h-[78vh]' : 'h-[540px]'
        } ${dragging ? 'cursor-grabbing' : 'cursor-grab'}`}
      >
        {geometry === null ? (
          <div className="flex h-full items-center justify-center text-secondary text-xs">
            Laying out domain graph…
          </div>
        ) : (
          <div
            style={{
              transform: `translate(${view.x}px, ${view.y}px) scale(${view.k})`,
              transformOrigin: '0 0',
              width: geometry.width,
              height: geometry.height,
            }}
            className="pointer-events-none"
          >
            <svg
              width={geometry.width}
              height={geometry.height}
              viewBox={`0 0 ${geometry.width} ${geometry.height}`}
              className="pointer-events-auto block overflow-visible"
              role="img"
              aria-label="Domain Entity-Relationship Diagram"
              onClick={(ev) => {
                if (suppressNextClickRef.current) {
                  suppressNextClickRef.current = false;
                  return;
                }
                if (ev.target === ev.currentTarget) {
                  onInspect(undefined);
                }
              }}
              onKeyDown={(ev) => {
                if (ev.key === 'Escape') onInspect(undefined);
              }}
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
                  <path d="M 0 1 L 10 5 L 0 9 z" className="fill-layer-behavior" />
                </marker>
                <marker
                  id="onto-arrow-accent"
                  viewBox="0 0 10 10"
                  refX="9"
                  refY="5"
                  markerWidth="6"
                  markerHeight="6"
                  orient="auto-start-reverse"
                >
                  <path d="M 0 1 L 10 5 L 0 9 z" className="fill-accent" />
                </marker>
                {geometry.nodes.map((pn) => (
                  <clipPath
                    key={`clip-${pn.key}`}
                    id={`er-clip-${pn.key.replace(/[^a-zA-Z0-9_-]/g, '_')}`}
                  >
                    <rect x="0" y="0" width={pn.box.w - 8} height={pn.box.h} />
                  </clipPath>
                ))}
              </defs>

              {/* 1. Orthogonal Routed Edges */}
              {geometry.edges.map((re) => {
                const meta = edgeById.get(re.id);
                if (!meta || re.points.length < 2) return null;
                const isHighlighted = activeEdgeIds?.has(re.id) ?? false;
                const isDimmed = activeEdgeIds !== null && !isHighlighted;
                const d = polylinePath(re.points);
                return (
                  <path
                    key={re.id}
                    d={d}
                    fill="none"
                    strokeWidth={isHighlighted ? 2.2 : 1.4}
                    strokeOpacity={isDimmed ? 0.14 : isHighlighted ? 1 : 0.78}
                    markerEnd={isHighlighted ? 'url(#onto-arrow-accent)' : 'url(#onto-arrow)'}
                    markerStart={
                      meta.reciprocal
                        ? isHighlighted
                          ? 'url(#onto-arrow-accent)'
                          : 'url(#onto-arrow)'
                        : undefined
                    }
                    className={isHighlighted ? 'stroke-accent' : 'stroke-layer-behavior'}
                  />
                );
              })}

              {/* 2. Node Cards */}
              {geometry.nodes.map((pn) => {
                const node = nodeByKey.get(pn.key);
                if (!node) return null;
                const isSignal = node.kind === 'signal';
                const isSelected = selectedKey === node.key;
                const isDimmed = activeNodeKeys !== null && !activeNodeKeys.has(node.key);
                const collapsedHubs = !showHubEdges ? (collapsedHubByNode.get(node.key) ?? []) : [];
                const selfLoops = selfLoopsByNode.get(node.key) ?? [];
                const clipId = `er-clip-${pn.key.replace(/[^a-zA-Z0-9_-]/g, '_')}`;

                return (
                  // biome-ignore lint/a11y/useSemanticElements: <button> is not a valid SVG child element
                  <g
                    key={node.key}
                    role="button"
                    tabIndex={0}
                    aria-pressed={isSelected}
                    aria-label={`${node.title} (${node.id})`}
                    transform={`translate(${pn.box.x}, ${pn.box.y})`}
                    opacity={isDimmed ? 0.25 : 1}
                    className="cursor-pointer outline-none"
                    onClick={(ev) => {
                      ev.stopPropagation();
                      if (suppressNextClickRef.current) {
                        suppressNextClickRef.current = false;
                        return;
                      }
                      onInspect(node.key);
                    }}
                    onKeyDown={(ev) => {
                      if (ev.key === 'Enter' || ev.key === ' ') {
                        ev.preventDefault();
                        onInspect(node.key);
                      } else if (ev.key === 'Escape') {
                        onInspect(undefined);
                      }
                    }}
                    onMouseEnter={() => setHoveredKey(node.key)}
                    onMouseLeave={() => setHoveredKey((prev) => (prev === node.key ? null : prev))}
                  >
                    <title>{`${node.title} (${node.id})\n${node.statement}`}</title>
                    <rect
                      width={pn.box.w}
                      height={pn.box.h}
                      className={
                        isSelected ? 'fill-selection stroke-accent' : 'fill-raised stroke-resting'
                      }
                      strokeWidth={isSelected ? 1.8 : 1.2}
                    />
                    <rect
                      width="4"
                      height={pn.box.h}
                      className={isSignal ? 'fill-field' : 'fill-layer-behavior'}
                    />
                    <g clipPath={`url(#${clipId})`}>
                      <text x="13" y="24" className="fill-ink font-semibold text-[13px]">
                        {truncateText(node.title, 28)}
                      </text>
                      <text x="13" y="42" className="fill-secondary font-mono text-[11px]">
                        {truncateText(node.id, 30)}
                      </text>
                      <text x="13" y="60" className="fill-secondary text-[10.5px]">
                        {node.owner != null
                          ? `owner: ${node.owner.replace(/^component\./, '')}`
                          : ''}
                        {collapsedHubs.length > 0 ? ` · ↳ ${collapsedHubs.join(', ')}` : ''}
                      </text>
                    </g>
                    {selfLoops.length > 0 && (
                      <g transform={`translate(${pn.box.w - 8}, -9)`}>
                        <rect
                          x={-Math.max(76, selfLoops.join(', ').length * 6.2 + 20)}
                          y="0"
                          width={Math.max(76, selfLoops.join(', ').length * 6.2 + 20)}
                          height="18"
                          className="fill-tint-behavior stroke-layer-behavior"
                          strokeWidth="1"
                        />
                        <text
                          x={-Math.max(76, selfLoops.join(', ').length * 6.2 + 20) / 2}
                          y="12.5"
                          textAnchor="middle"
                          className="fill-layer-behavior font-mono text-[9.5px] font-medium"
                        >
                          ↻ {selfLoops.join(', ')}
                        </text>
                      </g>
                    )}
                  </g>
                );
              })}

              {/* 3. ELK-Placed Non-Overlapping Edge Label Pills */}
              {geometry.edges.map((re) => {
                const meta = edgeById.get(re.id);
                if (!meta || re.points.length < 2) return null;
                const isHighlighted = activeEdgeIds?.has(re.id) ?? false;
                const isDimmed = activeEdgeIds !== null && !isHighlighted;
                if (isDimmed) return null;
                const pillW = estimateLabelWidth(meta.label);
                const box = re.labelBox ?? fallbackLabelBox(re.points, pillW, LABEL_H);
                const cx = box.x + box.w / 2;
                const cy = box.y + box.h / 2;
                return (
                  <g
                    key={`lbl-${re.id}`}
                    transform={`translate(${cx}, ${cy})`}
                    className="pointer-events-none"
                  >
                    <rect
                      x={-box.w / 2}
                      y={-box.h / 2}
                      width={box.w}
                      height={box.h}
                      className={
                        isHighlighted
                          ? 'fill-selection stroke-accent'
                          : 'fill-raised stroke-resting'
                      }
                      strokeWidth="1"
                    />
                    <text
                      x="0"
                      y="3.5"
                      textAnchor="middle"
                      className={`font-mono text-[10px] ${
                        isHighlighted ? 'fill-ink font-medium' : 'fill-secondary'
                      }`}
                    >
                      {meta.label}
                    </text>
                  </g>
                );
              })}
            </svg>
          </div>
        )}
      </div>

      {/* Standalone Entities Strip (entities with no visible entity-to-entity links) */}
      {standaloneNodes.length > 0 && (
        <div className="flex flex-wrap items-center gap-1.5 border-resting border-t bg-panel/70 px-3 py-2 text-xs">
          <span className="t-note mr-1 text-secondary">
            Standalone ({standaloneNodes.length}
            {!showHubEdges && hubSummary.length > 0 ? ', tenant-scoped only' : ''}):
          </span>
          {standaloneNodes.map((n) => {
            const isSelected = selectedKey === n.key;
            const hubs = collapsedHubByNode.get(n.key) ?? [];
            return (
              <button
                key={n.key}
                type="button"
                onClick={() => onInspect(n.key)}
                className={`border px-2 py-0.5 text-[11px] transition-colors ${
                  isSelected
                    ? 'border-accent bg-selection text-ink'
                    : 'border-resting bg-raised text-secondary hover:text-ink'
                }`}
              >
                <span className="font-medium text-ink">{n.title}</span>
                {hubs.length > 0 && (
                  <span className="t-mono ml-1 text-[10px] text-secondary">
                    ↳ {hubs.join(', ')}
                  </span>
                )}
              </button>
            );
          })}
        </div>
      )}

      {/* Focused Entity Inspector Bar */}
      {selectedNode !== undefined && (
        <div className="flex flex-col gap-2 border-resting border-t bg-panel px-3.5 py-2.5 text-xs">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div className="flex flex-wrap items-center gap-2">
              <span className="font-semibold text-ink">{selectedNode.title}</span>
              <span className="t-mono text-secondary">{selectedNode.id}</span>
              <TermKindPill kind={selectedNode.kind} />
            </div>
            <div className="flex flex-wrap items-center gap-3 text-secondary">
              {selectedNode.owner !== undefined && (
                <span>
                  Owner: <OntoEntityLink entityKey={selectedNode.owner} />
                </span>
              )}
              {selectedNode.state !== undefined && (
                <span>
                  State: <OntoEntityLink entityKey={selectedNode.state} />
                </span>
              )}
            </div>
          </div>
          <p className="text-secondary">{selectedNode.statement}</p>
          {(selectedRelations.outgoing.length > 0 || selectedRelations.incoming.length > 0) && (
            <div className="flex flex-wrap gap-x-5 gap-y-1 pt-0.5">
              {selectedRelations.outgoing.map((e) => {
                const target = nodeByKey.get(e.dst);
                return (
                  <button
                    key={e.id}
                    type="button"
                    onClick={() => onInspect(e.dst)}
                    className="t-mono text-left text-layer-behavior hover:underline"
                  >
                    —{e.detail}→ {target?.title ?? e.dst}
                  </button>
                );
              })}
              {selectedRelations.incoming.map((e) => {
                const source = nodeByKey.get(e.src);
                return (
                  <button
                    key={e.id}
                    type="button"
                    onClick={() => onInspect(e.src)}
                    className="t-mono text-left text-secondary hover:text-ink hover:underline"
                  >
                    ←{e.detail}— {source?.title ?? e.src}
                  </button>
                );
              })}
            </div>
          )}
        </div>
      )}
    </div>
  );
}
