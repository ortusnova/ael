"""Layer 0: Canonical Vocabulary (`Term`, `TermKind`, `Archetype`, `Trait`, and typed refs).

`Term` is the foundation (compatible with ael#129). `TermKind` supplies a tiny,
architecture-neutral, language-neutral 6-value taxonomy so newcomers immediately
know what kinds of building blocks exist without imposing any architectural style
or English naming convention:

- `"concept"`   — Pure domain/glossary noun with no forced code shape (default; e.g. Workspace, Pin).
- `"container"` — Grouping, deployment, or encapsulation boundary (executable, library, module, slice, context).
- `"data"`      — Passive data, domain model, state, or format representation (memory, wire, disk, projection).
- `"behavior"`  — Active logic, single-responsibility unit, service, mapper, handler, system, reducer, or relay.
- `"contract"`  — Abstract seam, port, channel, extension point, or DI-injectable interface.
- `"signal"`    — Discrete message, command, query, intent, effect, or domain event flowing through the system.

Every `Archetype` IS a `Term` (reusable architectural building block).
Every project-specific `Subject` IS also a `Term` that plays one or more `Archetype`s.
"""

# Core 6-value architectural taxonomy for Layer 0 terms.
type TermKind = "concept" | "container" | "data" | "behavior" | "contract" | "signal"

# Reference kinds inside the ontology kernel.
type RefKind = "term" | "archetype" | "subject" | "trait" | "rule" | "pipeline" | "pattern"

schema OntoRef:
    """Typed handle to an ontology declaration."""
    kind: RefKind
    id: str

    check:
        len(id) > 0, "OntoRef id must be non-empty"

schema TermRef(OntoRef):
    kind = "term"

schema ArchetypeRef(OntoRef):
    kind = "archetype"

schema SubjectRef(OntoRef):
    kind = "subject"

schema TraitRef(OntoRef):
    kind = "trait"

schema RuleRef(OntoRef):
    kind = "rule"

schema PipelineRef(OntoRef):
    kind = "pipeline"

schema PatternRef(OntoRef):
    kind = "pattern"

# Reference builder helpers
term_ref = lambda slug: str -> TermRef { TermRef { id = slug } }
arch_ref = lambda slug: str -> ArchetypeRef { ArchetypeRef { id = slug } }
subj_ref = lambda slug: str -> SubjectRef { SubjectRef { id = slug } }
trait_ref = lambda slug: str -> TraitRef { TraitRef { id = slug } }
rule_ref = lambda slug: str -> RuleRef { RuleRef { id = slug } }
pipe_ref = lambda slug: str -> PipelineRef { PipelineRef { id = slug } }
pat_ref = lambda slug: str -> PatternRef { PatternRef { id = slug } }

schema Term[slug: str]:
    """Layer 0 canonical vocabulary entry (free of file paths; usable in any human language)."""
    id: str = slug
    term_kind: TermKind = "concept"
    title: str # Display name in any human language (e.g. "Data Mapper", "Puerto de Entrada", "リポジトリ").
    statement: str # Concise canonical definition of what this term means in this system or pack.
    description?: str # Extra nuance, boundaries, or usage guidance.
    avoid?: [str] # Synonyms to avoid for THIS concept (not global banned words).
    scope?: [str] # Optional bounded-context or container slugs limiting where `avoid` applies.
    locale?: str # Optional BCP-47 tag (e.g. "en", "es", "ja") for localized packs.

    check:
        len(id) > 0, "Term id must be non-empty"
        len(title.strip()) > 0, "Term title must be non-empty"
        len(statement.strip()) > 0, "Term statement must be non-empty"

schema Archetype[slug: str](Term):
    """Reusable architectural building-block `Term` defined by a Style Pack or repo extension.

    Examples: `deployable`, `data_class`, `wire_format`, `disk_format`, `data_mapper`,
    `puerto_entrada`, `vertical_slice`, `ecs_system`, `mvu_update`.
    """
    is_archetype: bool = True
    extends?: ArchetypeRef # Optional parent archetype (e.g. `data_mapper` extends `service`).
    default_traits?: [TraitRef] # Traits automatically attached to every subject playing this archetype.
    pack?: str # Originating pack slug for provenance and pack composition.

schema Trait[slug: str]:
    """Composable capability or structural marker attached to `Archetype`s or `Subject`s.

    Traits can imply other traits (`implies`), require prerequisite traits (`requires`),
    or attach code-level realization hints.
    """
    id: str = slug
    title: str
    statement: str
    applies_to?: [TermKind] # Optional restriction on which `TermKind`s may carry this trait.
    implies?: [TraitRef] # Transitive traits automatically activated when this trait is present.
    requires?: [TraitRef] # Prerequisite traits that must also be present (checked statically).
    pack?: str

    check:
        len(id) > 0, "Trait id must be non-empty"
        len(title.strip()) > 0, "Trait title must be non-empty"
        len(statement.strip()) > 0, "Trait statement must be non-empty"
