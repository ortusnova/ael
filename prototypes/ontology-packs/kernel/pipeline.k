"""Layer 1: Information-Flow Patterns (`Pipeline`, `Stage`, `BoundaryScope`).

Models multi-step behavioral and data-movement choreographies (Transactional Outbox,
Idempotent Inbox, Saga with Compensations, CQRS Projection, Pipes & Filters, MVU loop)
independently of any specific broker, database, or framework.
"""

type BoundaryKind = "same_transaction" | "async_handoff" | "pure_in_memory" | "process_boundary" | "network_hop"

schema Stage:
    """One ordered step inside an information-flow `Pipeline`."""
    id: str
    actor: ArchetypeRef # Role executing this stage (e.g. `service`, `outbox_relay`, `filter`, `update`).
    boundary?: BoundaryKind # Execution/consistency boundary governing this stage.
    consumes?: [ArchetypeRef] # Data or signal archetypes read/accepted by this stage.
    produces?: [ArchetypeRef] # Data or signal archetypes emitted/written by this stage.
    must_co_occur?: [str] # Operations that must commit atomically within `boundary` (e.g. domain write + outbox insert).
    compensation?: str # Required undo/rollback action if a later stage fails (e.g. Saga step compensation).
    guarantees?: str # Present-tense invariant established at the end of this stage.

    check:
        len(id) > 0, "Stage id must be non-empty"

schema Pipeline[slug: str]:
    """Reusable multi-stage information-flow choreography with anti-shortcut rules and verification contracts."""
    id: str = slug
    title: str
    statement: str
    participants: {str: ArchetypeRef} # Named slots bound to archetypes (overridable when composing packs).
    stages: [Stage] # Ordered pipeline stages.
    forbid_shortcuts?: [EdgeConstraint] # Direct jumps prohibited across stages (e.g. producer -> broker dual-write).
    required_verifiers?: [str] # Descriptions of mandatory tests (e.g. "rollback leaves zero outbox rows").
    pack?: str

    check:
        len(id) > 0, "Pipeline id must be non-empty"
        len(stages) >= 2, "Pipeline must declare at least two ordered stages"
        len(participants) > 0, "Pipeline must declare named participant slots"
