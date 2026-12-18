// `/w/$ws` with no view: the system at a glance. The check and its coverage, root components with
// the code they own, then the boundary matrix. The system map below it carries the rules.
import { Link } from '@tanstack/react-router';
import type { ReactNode } from 'react';
import { useOntology } from '../ael/api';
import type { Graph } from '../ael/graph';
import { keyOf, LAYER_ORDER, type Layer, layerOf } from '../ael/keys';
import type { CheckReport, MapComponent, MapReport } from '../ael/schema';
import { atDocument, carried, shellSearch } from '../ael/search';
import { CapsLabel, FileLink, useScope } from '../atoms';
import { BoundaryMatrix } from '../diagrams';
import { TONE } from '../reading/tone';
import { CoverageMeter, StatusPlate } from '../review';
import { StubRow } from './StubRow';

const FACET_LABEL: Record<Layer, string> = {
  intent: 'Intent',
  architecture: 'Architecture',
  behavior: 'Behavior',
  reasoning: 'Reasoning',
};

export function Overview({
  graph,
  map,
  check,
}: {
  graph: Graph;
  map: MapReport;
  /** Absent while loading. */
  check?: CheckReport;
}) {
  const roots = map.components.filter((c) => c.parent == null);
  const stubs = (components: readonly MapComponent[]) =>
    components.flatMap((c) => {
      const key = `component.${c.id}`;
      const detail = graph.get(key);
      if (detail === undefined) return [];
      const owns = c.owns ?? [];
      return [
        <StubRow key={key} detail={detail}>
          {owns.length > 0 && (
            <span className="flex min-w-0 flex-wrap gap-x-3 pl-6 sm:pl-0">
              {owns.map((glob) => (
                <FileLink key={glob} path={glob} />
              ))}
            </span>
          )}
        </StubRow>,
      ];
    });
  return (
    <div className="flex flex-col gap-6">
      {check !== undefined && (
        <div className="flex flex-col gap-3">
          <StatusPlate check={check} />
          {check.status === 'evaluated' && (
            <CoverageMeter coverage={check.coverage} label={check.coverage_label} />
          )}
        </div>
      )}
      <FacetLegend graph={graph} />
      <OntologyStrip />
      {roots.length > 0 && <Group label="Root components">{stubs(roots)}</Group>}
      <BoundaryMatrix graph={graph} action={<GraphLink />} />
    </div>
  );
}

/** Summary strip linking directly to the Path 1 Glossary, Domain, and Patterns perspectives. */
function OntologyStrip() {
  const { ws } = useScope();
  const ontology = useOntology(ws);
  if (ontology === undefined || !ontology.has_data) return null;

  const activeRules = ontology.rules.filter(
    (r) => r.pack === undefined || r.matched_entities.length > 0 || r.derived_edges.length > 0,
  );

  const items: { label: string; count: number; view: 'glossary' | 'domain' | 'patterns' }[] = [
    { label: 'Glossary Terms', count: ontology.terms.length, view: 'glossary' },
    { label: 'Domain Datums', count: ontology.datums.length, view: 'domain' },
    { label: 'Units', count: ontology.units.length, view: 'domain' },
    { label: 'Active Rules', count: activeRules.length, view: 'patterns' },
    { label: 'Derived Edges', count: ontology.derived_edges.length, view: 'patterns' },
    { label: 'Layouts', count: ontology.layouts.length, view: 'patterns' },
  ];

  return (
    <section
      aria-label="Ontology & Pattern Packs"
      className="flex flex-col gap-2 border border-resting bg-panel p-3.5"
    >
      <CapsLabel>Ontology, Patterns & Layouts</CapsLabel>
      <div className="flex flex-wrap gap-2">
        {items.map((it) => (
          <Link
            key={it.label}
            to="/w/$ws"
            params={{ ws }}
            search={(prev) => ({ ...carried(shellSearch.parse(prev)), view: it.view })}
            className="inline-flex items-center gap-1.5 border border-resting bg-canvas px-2.5 py-1 text-xs hover:border-ink"
          >
            <span className="t-mono font-semibold text-ink tabular-nums">{it.count}</span>
            <span className="text-secondary">{it.label}</span>
          </Link>
        ))}
      </div>
    </section>
  );
}

/** The four facets with their counts and colour swatches: teaches the palette at a glance. */
function FacetLegend({ graph }: { graph: Graph }) {
  const { ws } = useScope();
  const counts = new Map<Layer, { count: number; first?: string }>();
  for (const layer of LAYER_ORDER) counts.set(layer, { count: 0 });
  for (const d of graph.all) {
    const layer = layerOf(d.entity.key.kind);
    const entry = counts.get(layer);
    if (entry === undefined) continue;
    entry.count++;
    if (entry.first === undefined) entry.first = keyOf(d.entity.key);
  }
  const active = LAYER_ORDER.map((layer) => ({
    layer,
    ...(counts.get(layer) ?? { count: 0 }),
  })).filter((item) => item.count > 0);
  if (active.length === 0) return null;
  return (
    <nav
      aria-label="Spec facets"
      className="flex flex-wrap items-center gap-x-5 gap-y-2 border-resting border-y py-2.5"
    >
      {active.map(({ layer, count, first }) =>
        first !== undefined ? (
          <Link
            key={layer}
            to="/w/$ws"
            params={{ ws }}
            search={(prev) => atDocument(shellSearch.parse(prev), first)}
            className="inline-flex items-center gap-1.5 text-ink hover:underline hover:underline-offset-2"
          >
            <span aria-hidden className={`size-[7px] shrink-0 ${TONE[layer].bg}`} />
            <span className="t-label text-ink">{FACET_LABEL[layer]}</span>
            <span className="t-note tabular-nums text-secondary">{count}</span>
          </Link>
        ) : null,
      )}
    </nav>
  );
}

/** To the atlas, where the same boundaries are drawn as edges. */
function GraphLink() {
  const { ws } = useScope();
  return (
    <Link
      to="/w/$ws"
      params={{ ws }}
      search={(prev) => ({ ...carried(shellSearch.parse(prev)), view: 'graph' as const })}
      className="t-label underline decoration-accent decoration-[1.5px] underline-offset-[3px]"
    >
      Graph
    </Link>
  );
}

function Group({ label, children }: { label: string; children: ReactNode }) {
  return (
    <section className="flex flex-col gap-1.5">
      <h2>
        <CapsLabel>{label}</CapsLabel>
      </h2>
      <div className="flex flex-col divide-y divide-resting/40">{children}</div>
    </section>
  );
}
