"""Layer 1: Project-Specific Domain Graph (`Subject`, `Relation`, `Cardinality`, `Pattern`).

`Subject` represents a concrete concept in *this* system (a domain datum like `Story`,
a service like `StoryApprovalService`, a container like `core_lib`, or a signal like
`StoryApproved`). It inherits `Term` (so it carries `title`, `statement`, `avoid`) and
declares which `Archetype`s, `Trait`s, `Pattern`s, and typed `Relation`s apply to it.
"""

type Cardinality = "1" | "0..1" | "0..*" | "1..*" | "n..m"

schema Relation:
    """User-named directed relationship from one `Subject` to another."""
    verb: str # Open vocabulary verb (e.g. "belongs_to", "delegates_to", "emits", "owns", "maps_between").
    target: SubjectRef | ArchetypeRef
    cardinality?: Cardinality
    via?: str # Optional intermediate role, key, or contract mediating this relation.
    note?: str

    check:
        len(verb.strip()) > 0, "Relation verb must be non-empty"

schema Subject[slug: str](Term):
    """Project-specific domain concept, container, service, contract, or signal."""
    plays: [ArchetypeRef] # One or more building-block archetypes this subject realizes.
    in_container?: SubjectRef # Enclosing container subject (e.g. `core_lib`, `web_server`, `api_store`).
    traits?: [TraitRef] # Explicit traits attached to this subject.
    patterns?: [PatternRef] # Composite patterns applied to this subject (e.g. `canonical_triad`).
    relates?: [Relation] # Typed edges to other subjects (e.g. `belongs_to`, `delegates_to`, `emits`).
    overrides?: {str: {str: any}} # Pragmatic per-trait/per-rule escape hatches (e.g. custom table/path).

    check:
        len(plays) > 0, "Subject must play at least one Archetype"

schema Pattern[slug: str]:
    """Named composable bundle of `Trait`s, `Rule`s, and/or `Pipeline`s.

    Allows a pack or project to give a single name to a recurring choreography
    (e.g. `canonical_triad`, `thin_frontend`, `web_endpoint`, `event_sourced_aggregate`).
    """
    id: str = slug
    title: str
    statement: str
    applies_to?: [TermKind]
    composes_traits?: [TraitRef]
    enforces_rules?: [RuleRef]
    enforces_pipelines?: [PipelineRef]
    pack?: str

    check:
        len(id) > 0, "Pattern id must be non-empty"
        len(title.strip()) > 0, "Pattern title must be non-empty"
        len(statement.strip()) > 0, "Pattern statement must be non-empty"
        (composes_traits and len(composes_traits) > 0) or (enforces_rules and len(enforces_rules) > 0) or (enforces_pipelines and len(enforces_pipelines) > 0), "Pattern must compose at least one trait, rule, or pipeline"
