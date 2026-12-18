// Far-left Projects Inventory sidebar: lists the active target project (`self` plus any custom
// `--workspace` repos) alongside the 25 architectural pattern samples & showcases in crisp,
// human-readable typography (13px labels, grouped by architectural axis, with instant filter).
import { FolderSimpleIcon, MagnifyingGlassIcon } from '@phosphor-icons/react';
import { useMemo, useState } from 'react';
import { workspaceLabel } from '../ael/github';

interface SampleMeta {
  label: string;
  group:
    | 'Showcases'
    | 'Structure'
    | 'Data & Persistence'
    | 'Wiring'
    | 'Flow & Messaging'
    | 'Client & Runtime';
}

const SAMPLE_CATALOG: Record<string, SampleMeta> = {
  // Multi-pack showcases
  'showcase-ao-layered-outbox': { label: 'AO Layered + Outbox', group: 'Showcases' },
  'showcase-spanish-hexagonal': { label: 'Hexagonal (Español)', group: 'Showcases' },
  'showcase-vertical-slice-cqrs': { label: 'Vertical Slice + CQRS', group: 'Showcases' },

  // Axis 1: Structure (7)
  'layered-core': { label: 'Layered Core', group: 'Structure' },
  hexagonal: { label: 'Hexagonal (Ports)', group: 'Structure' },
  'clean-onion': { label: 'Clean / Onion', group: 'Structure' },
  'vertical-slice': { label: 'Vertical Slice', group: 'Structure' },
  'functional-core': { label: 'Functional Core', group: 'Structure' },
  'modular-monolith': { label: 'Modular Monolith', group: 'Structure' },
  microkernel: { label: 'Microkernel (Plugins)', group: 'Structure' },

  // Axis 2: Data & Persistence (5)
  'data-triad': { label: 'Data Triad', group: 'Data & Persistence' },
  'ddd-tactical': { label: 'DDD Tactical', group: 'Data & Persistence' },
  'active-record': { label: 'Active Record', group: 'Data & Persistence' },
  cqrs: { label: 'CQRS', group: 'Data & Persistence' },
  'event-sourcing': { label: 'Event Sourcing', group: 'Data & Persistence' },

  // Axis 3: Wiring (1)
  'di-boundaries': { label: 'DI Boundaries', group: 'Wiring' },

  // Axis 4: Flow & Messaging (7)
  'transactional-outbox': { label: 'Transactional Outbox', group: 'Flow & Messaging' },
  'idempotent-inbox': { label: 'Idempotent Inbox', group: 'Flow & Messaging' },
  saga: { label: 'Distributed Saga', group: 'Flow & Messaging' },
  'pipes-and-filters': { label: 'Pipes & Filters', group: 'Flow & Messaging' },
  'eip-messaging': { label: 'EIP Messaging', group: 'Flow & Messaging' },
  'anti-corruption-layer': { label: 'Anti-Corruption Layer', group: 'Flow & Messaging' },
  'strangler-fig': { label: 'Strangler Fig', group: 'Flow & Messaging' },

  // Axis 5: Client & Runtime (5)
  'mvu-udf': { label: 'MVU / Elm / MVI', group: 'Client & Runtime' },
  mvvm: { label: 'MVVM', group: 'Client & Runtime' },
  bff: { label: 'Backend for Frontend', group: 'Client & Runtime' },
  ecs: { label: 'ECS (Entity-Comp-Sys)', group: 'Client & Runtime' },
  'actor-supervision': { label: 'Actor Supervision', group: 'Client & Runtime' },
};

const GROUP_ORDER = [
  'Target Project',
  'Showcases',
  'Structure',
  'Data & Persistence',
  'Wiring',
  'Flow & Messaging',
  'Client & Runtime',
] as const;

interface ProjectEntry {
  id: string;
  label: string;
  badge?: string;
  group: (typeof GROUP_ORDER)[number];
}

function classifyWorkspaces(workspaces: readonly string[]): ProjectEntry[] {
  const entries: ProjectEntry[] = [];
  for (const ws of workspaces) {
    const sample = SAMPLE_CATALOG[ws];
    if (sample !== undefined) {
      entries.push({ id: ws, label: sample.label, group: sample.group });
    } else if (ws === 'self') {
      entries.push({
        id: ws,
        label: 'Current Project',
        badge: 'target',
        group: 'Target Project',
      });
    } else {
      entries.push({
        id: ws,
        label: workspaceLabel(ws),
        badge: 'repo',
        group: 'Target Project',
      });
    }
  }
  return entries;
}

export function ProjectsSidebar({
  active,
  workspaces,
  onSelect,
}: {
  active: string;
  workspaces: readonly string[];
  onSelect: (ws: string) => void;
}) {
  const [filter, setFilter] = useState('');

  const grouped = useMemo(() => {
    const entries = classifyWorkspaces(workspaces);
    const needle = filter.trim().toLowerCase();
    const filtered =
      needle.length === 0
        ? entries
        : entries.filter(
            (e) =>
              e.label.toLowerCase().includes(needle) ||
              e.id.toLowerCase().includes(needle) ||
              e.group.toLowerCase().includes(needle),
          );
    const byGroup = new Map<string, ProjectEntry[]>();
    for (const g of GROUP_ORDER) byGroup.set(g, []);
    for (const item of filtered) {
      byGroup.get(item.group)?.push(item);
    }
    return GROUP_ORDER.map((g) => ({ group: g, items: byGroup.get(g) ?? [] })).filter(
      (s) => s.items.length > 0,
    );
  }, [workspaces, filter]);

  return (
    <aside
      aria-label="Projects"
      className="flex h-full min-w-0 flex-col bg-canvas text-ink select-none"
    >
      {/* Sidebar Header */}
      <div className="flex h-10 shrink-0 items-center justify-between border-resting border-b px-3">
        <div className="flex items-center gap-2">
          <FolderSimpleIcon
            size={16}
            weight="bold"
            className="shrink-0 text-secondary"
            aria-hidden
          />
          <h2 className="font-semibold text-[13px] tracking-tight text-ink">Projects</h2>
        </div>
        <span className="t-mono rounded bg-panel px-1.5 py-0.5 text-[11px] text-secondary tabular-nums">
          {workspaces.length}
        </span>
      </div>

      {/* Filter box */}
      <div className="shrink-0 border-resting border-b p-2">
        <div className="relative flex items-center">
          <MagnifyingGlassIcon
            size={14}
            className="pointer-events-none absolute left-2.5 text-secondary"
            aria-hidden
          />
          <input
            type="search"
            value={filter}
            onChange={(e) => setFilter(e.target.value)}
            placeholder="Filter projects…"
            aria-label="Filter projects"
            className="w-full border border-resting bg-panel py-1.5 pr-2 pl-8 text-[13px] text-ink placeholder:text-secondary focus:border-ink focus:outline-none"
          />
        </div>
      </div>

      {/* Scrollable project inventory */}
      <nav aria-label="Project inventory" className="min-h-0 flex-1 overflow-y-auto px-2 py-2">
        {grouped.map(({ group, items }) => (
          <div key={group} className="mb-3 last:mb-0">
            <div className="mb-1 flex items-center justify-between px-2 font-semibold text-[11px] text-secondary uppercase tracking-wider">
              <span>{group}</span>
              <span className="t-mono text-[10px] tabular-nums">{items.length}</span>
            </div>
            <ul className="flex flex-col gap-0.5">
              {items.map((item) => {
                const isCurrent = item.id === active;
                return (
                  <li key={item.id}>
                    <button
                      type="button"
                      onClick={() => onSelect(item.id)}
                      aria-current={isCurrent ? 'page' : undefined}
                      title={`${item.label} (${item.id})`}
                      className={`flex w-full items-center justify-between gap-2 rounded-sm px-2.5 py-1.5 text-left text-[13px] leading-snug transition-colors focus-inset ${
                        isCurrent
                          ? 'bg-invert font-medium text-on-invert'
                          : 'text-ink hover:bg-selection'
                      }`}
                    >
                      <span className="min-w-0 truncate">{item.label}</span>
                      {item.badge !== undefined && (
                        <span
                          className={`t-mono shrink-0 px-1 py-0.5 text-[10px] uppercase ${
                            isCurrent
                              ? 'bg-on-invert/15 text-on-invert'
                              : 'border border-resting bg-panel text-secondary'
                          }`}
                        >
                          {item.badge}
                        </span>
                      )}
                    </button>
                  </li>
                );
              })}
            </ul>
          </div>
        ))}
        {grouped.length === 0 && (
          <p className="px-2 py-4 text-center text-[13px] text-secondary">No matching projects.</p>
        )}
      </nav>
    </aside>
  );
}
