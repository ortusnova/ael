# AEL Ontology & Composable Pattern Packs — Prototype Sandbox

> **Scratch prototype only** (branch `scratch/ontology-pattern-packs`). Nothing in `crates/` or `schema/` has been modified.

This sandbox explores a **3-tier, opinion-free architectural vocabulary & pattern framework** built atop `ael.Term` (`0xff-ai/ael#129`) and complementary to `packs.data` (`upstream/feat/data-pack-prototype`).

---

## Core Design Thesis: The Goldilocks Balance

How do you build a framework that:
1. Lets **you** express *your* exact architecture (Invisible Core Library, Thin Frontends, DataClass / WireFormat / DiskFormat Triad, ORM → DataMapper, DI CompositionRoot, Transactional Outbox) using *your* names;
2. Lets **anyone else** express *their* architecture (Hexagonal, Vertical Slice, Active Record, MVU, ECS, Actor Supervision, or non-English vocabularies in Spanish/Japanese/German) without kernel lock-in; and
3. Is **NOT so abstract/low-level** that newcomers stare at a blank screen wondering what building blocks to even create?

### Answer: Layer 0 `Term` + a 6-Value Core `TermKind` + 5 Kernel Primitives + Shipped Style Packs

#### Layer 0: `Term` + 6 Core `TermKind` Literal Values (`kernel/term.k`)

Setting a tiny, universally recognizable 6-value taxonomy for `TermKind` gives people an immediate mental scaffold without imposing *any* architectural religion or English-name lock-in:

| `TermKind` | What it names | Examples across different styles & languages |
|---|---|---|
| `"concept"` *(default)* | Pure glossary noun with no forced code shape (100% compatible with `#129` `ael.Term`) | `Workspace`, `Pin`, `Tenant`, `ECSEntity` |
| `"container"` | Grouping, deployment, or encapsulation boundary | `InvisibleCore`, `ThinFrontend`, `BoundedContext`, `FeatureSlice`, `Plugin`, `NúcleoDominio`, `Supervisor` |
| `"data"` | Passive data, domain model, state, or format representation | `DomainDatum`, `DataClass`, `WireFormat`, `DiskFormat`, `AggregateRoot`, `ValueObject`, `ReadModel`, `ECSComponent`, `MVUModel` |
| `"behavior"` | Active logic, single-responsibility unit, service, mapper, adapter, handler, or relay | `CoreService`, `DataMapper`, `Controller`, `Handler`, `ECSSystem`, `Update`, `Filter`, `OutboxRelay`, `Adaptador`, `CompositionRoot` |
| `"contract"` | Abstract seam, port, channel, extension point, or DI-injectable interface | `DrivingPort`, `DrivenPort`, `UnitOfWork`, `MessageChannel`, `DeadLetterChannel`, `ExtensionPoint`, `PuertoEntrada`, `EventStore` |
| `"signal"` | Discrete trigger, message, command, query, intent, effect, or domain event | `DomainEvent`, `OutboxEvent`, `Command`, `Query`, `MVUMessage`, `EffectPlan`, `ClaimCheck`, `ActorMessage` |

Every reusable building block (`Archetype`) **is a `Term`**. Every project-specific concept (`Subject` like `Story`, `Pedido`, `PlaceOrderHandler`) **is also a `Term`** that plays one or more `Archetype`s!

#### Tier 1: The 5 Kernel Primitives (`kernel/`)
1. `Term` / `Archetype` / `Trait` (`kernel/term.k`) — Canonical vocabulary + `avoid` synonyms + composable markers (`implies`, `requires`).
2. `Subject` / `Relation` / `Pattern` (`kernel/graph.k`) — Project-specific graph + named pattern bundles.
3. `Rule` (`kernel/rules.k`) — Quantified architectural laws (`for_each`, `requires`, `allows`, `forbids`, `must_route_through`, `exclusive`, `acyclic`) backed by **7 universal code predicates** (`exists`, `imports`, `constructs`, `implements`/`accepts`, `calls`, `annotations`, `naming`).
4. `Pipeline` (`kernel/pipeline.k`) — Multi-stage information-flow choreographies with boundary scopes (`same_transaction`, `async_handoff`, `pure_in_memory`), forbidden shortcuts, and verifier requirements.
5. `Realization` (`kernel/realization.k`) — Stack-specific code bindings (Go, Python, Rust, TypeScript, Java, C#) mapping abstract archetypes to paths, symbols, annotations/tags, and non-AST assets.

#### Tier 2: 25 Composable Style Packs (`packs/`)
See [`INVENTORY.md`](./INVENTORY.md) for the full catalog across 5 axes:
- `packs/structure/` (7 packs): `layered_core`, `hexagonal`, `clean_onion`, `vertical_slice`, `functional_core`, `modular_monolith`, `microkernel`
- `packs/data/` (5 packs): `data_triad`, `ddd_tactical`, `active_record`, `cqrs`, `event_sourcing`
- `packs/wiring/` (1 pack): `di_boundaries`
- `packs/flow/` (7 packs): `transactional_outbox`, `idempotent_inbox`, `saga`, `pipes_and_filters`, `eip_messaging`, `anti_corruption_layer`, `strangler_fig`
- `packs/client_runtime/` (5 packs): `mvu_udf`, `mvvm`, `bff`, `ecs`, `actor_supervision`

#### Tier 3: End-to-End Proofs (`examples/`)
Three deliberately contrasting examples proving the kernel handles totally different philosophies and human languages equally cleanly:
1. [`examples/ao_layered_outbox.k`](./examples/ao_layered_outbox.k) — Invisible Core + Web/CLI Thin Frontends + Data Triad + DI + Transactional Outbox + Go Realizations (modeled on `agentic-orchestration`).
2. [`examples/spanish_hexagonal.k`](./examples/spanish_hexagonal.k) — Native Spanish Hexagonal Architecture (`Núcleo de Dominio`, `Puerto de Entrada`, `Adaptador`, `Raíz de Composición`) with zero English architectural nouns.
3. [`examples/vertical_slice_cqrs.k`](./examples/vertical_slice_cqrs.k) — Vertical Slice + CQRS + Outbox + Inbox with zero horizontal Service layer + Python Realizations.

---

## How This Relates to Upstream AEL (`#129` + `packs.data`)

- **`ael#129` (`ael.Term`):** Layer 0 `Term` (defaulting to `term_kind = "concept"`) is a clean superset of `raulk`'s `ael.Term`. Projects that only want a canonical glossary and post-compaction guardrails stop at Layer 0.
- **`upstream/feat/data-pack-prototype` (`packs.data`):** `packs.data` models `Entity`, `Representation(layer, format, source)`, and `Relationship`. Notice how `packs/data/data_triad.k` generalizes that idea: instead of hardcoding `Layer = "wire" | "domain" | "orm" | "storage" | "event"`, projects choose or define *which* representation archetypes and coupling rules govern their domain data, while still reusing tree-sitter AST extraction (like `crates/ael-ast/src/fields.rs`) at the `Realization` layer!
