# AEL Ontology & Composable Pattern Packs — Prototype Sandbox (Path 1: Additive Meta-Layer)

> **Scratch prototype only** (branch `scratch/ontology-pattern-packs`). Nothing in `crates/` or `schema/` has been modified.

This sandbox prototypes a **100% additive, zero-breaking-change architectural vocabulary & pattern meta-layer directly atop AEL `0.3.0`**. Every file in `kernel/`, `packs/`, and `examples/` imports the real `ael`, `ael.ref`, `ael.impl`, and `packs.security` schemas and compiles cleanly under AEL's embedded KCL `v0.13.3` runtime (`./verify-kcl.sh`).

---

## How Path 1 Fits Together with Existing AEL `0.3.0` (Zero Duplication)

Existing AEL `0.3.0` already nails the **concrete instance model** of a repository:
- **Intent & Reasoning:** `Requirement`, `Constraint`, `Invariant`, `Measure`, `Decision`, `Tradeoff`, `Assumption`
- **Architecture & Behavior:** `Component`, `Interface`, `State`, `Operation`, `Flow`, `Config`
- **Bindings, Security & Change Control:** `impl.Bind`, `packs.security`, `change.Change` / `change.Waiver`, `ael.pins`

This prototype adds the missing **vocabulary + type-level pattern/rule layer** on top — **never duplicating** core AEL entities:

| What you want to express | Core AEL `0.3.0` | Additive `onto` Meta-Layer |
|---|---|---|
| Containers, interfaces, stores, concrete flows | Keep `ael.Component`, `ael.Interface`, `ael.State`, `ael.Flow` untouched! | Attach roles/traits/patterns via **`onto.Play(ref.component(...))`** (same pattern as `security.Label`) |
| Canonical glossary & anti-drift (`#129`) | *(Proposed in `#129`)* | **`onto.Term`** with 6-value **`TermKind`** (`concept \| container \| data \| behavior \| contract \| signal`) + scoped `avoid` |
| Reusable building-block terms | Embryonic (`.ael/ext/*.k` `subtype`) | **`onto.Archetype`** (a reusable `Term` in any human language) + composable **`onto.Trait`** (`implies`, `requires`) |
| Fine-grained domain model (what AEL core omits) | `packs.data` spike | **`onto.Datum`** (domain data + relationships), **`onto.Unit`** (single-responsibility Service/Mapper/Controller/Handler inside a `Component`), **`onto.Signal`** (event/command/query/message) |
| Quantified architectural laws (DRY, DI, layering) | Manual per-component `ael.Forbid` | **`onto.Rule`** (`for_each`, `requires`, `allows`/`forbids`, `must_route_through`, `exclusive`, `acyclic`, linked via `per = [ref.decision(...)]`) |
| Reusable multi-stage info-flow patterns | Concrete `ael.Flow` | **`onto.Pipeline`** (template: Outbox, Inbox, Saga, CQRS, MVU) bound to a concrete `ael.Flow` via **`onto.BindPipeline(ref.flow(...))`** |
| Template-driven code & AST bindings | Manual `impl.Bind` anchors | **`onto.Realization`**, **`onto.NamingPolicy`**, **`onto.Layout`** (`#129` `Blueprint`: `slots`, `strict_tree`, `forbid_paths`, `companions`, `vocabulary`) + reusable **`onto.LayoutPattern`**s |

---

## Core Design Thesis: The Goldilocks Balance

### Layer 0: `Term` + 6 Core `TermKind` Literal Values (`kernel/term.k`)

Setting a tiny, universally recognizable 6-value taxonomy for `TermKind` gives people an immediate starting point without imposing *any* architectural religion or English-name lock-in:

| `TermKind` | What it names | Examples across different styles & languages |
|---|---|---|
| `"concept"` *(default)* | Pure glossary noun with no forced code shape (100% compatible with `#129` `ael.Term`) | `Workspace`, `Pin`, `Tenant`, `ECSEntity` |
| `"container"` | Grouping, deployment, or encapsulation boundary (attaches to `ael.Component`) | `InvisibleCore`, `ThinFrontend`, `BoundedContext`, `FeatureSlice`, `Plugin`, `NúcleoDominio`, `Supervisor` |
| `"data"` | Passive data, domain model, state, or format representation (`onto.Datum` / `ael.State`) | `DomainDatum`, `DataClass`, `WireFormat`, `DiskFormat`, `AggregateRoot`, `ValueObject`, `ReadModel`, `ECSComponent`, `MVUModel` |
| `"behavior"` | Active logic, single-responsibility unit, service, mapper, adapter, handler, or relay (`onto.Unit` / `ael.Operation`) | `CoreService`, `DataMapper`, `Controller`, `Handler`, `ECSSystem`, `Update`, `Filter`, `OutboxRelay`, `Adaptador`, `CompositionRoot` |
| `"contract"` | Abstract seam, port, channel, extension point, or DI-injectable interface (`ael.Interface` / `ael.Component`) | `DrivingPort`, `DrivenPort`, `UnitOfWork`, `MessageChannel`, `DeadLetterChannel`, `ExtensionPoint`, `PuertoEntrada`, `EventStore` |
| `"signal"` | Discrete trigger, message, command, query, intent, effect, or domain event (`onto.Signal`) | `DomainEvent`, `OutboxEvent`, `Command`, `Query`, `MVUMessage`, `EffectPlan`, `ClaimCheck`, `ActorMessage` |

### Tier 1: The Additive Kernel (`kernel/`)
1. **`kernel/term.k`** — `Term`, `TermKind`, `Archetype`, `Trait`, typed refs (scoped by real `ael.ComponentRef`).
2. **`kernel/attach.k`** — `Play` (attaches roles/patterns to real `ael.*` entities), `Datum`, `Unit`, `Signal`, `Relation` (links any `ael.Ref` or `OntoRef`), `Pattern`.
3. **`kernel/rules.k`** — `Rule` (`for_each`, `requires`, `allows`/`forbids`, `must_route_through`, `exclusive`, `acyclic`, `per = [ref.decision(...)]`) backed by **7 universal code predicates** (`exists`, `imports`, `naming`, `annotations`, `implements`/`accepts`, `constructs`, `calls`).
4. **`kernel/pipeline.k`** — `Pipeline` templates + `BindPipeline(ref.flow(...))` binding concrete `ael.Flow`s + `impl.symbol` verifiers.
5. **`kernel/realization.k`** — `NamingPolicy` (bridges `Term.avoid` to identifier/file stems), `Slot` (`path_template`, `exports`, `companions`, `vocabulary = "exact" | "compound" | "open"`), `Realization`, `Layout` (`#129` `Blueprint`: `strict_tree`, `forbid_paths`, `public_entrypoints`), and reusable `LayoutPattern`s.

### Tier 2: 31 Composable Style & Layout Packs (`packs/`, package `arch_packs`)
See [`INVENTORY.md`](./INVENTORY.md) for the complete catalog across 6 orthogonal axes:
- `packs/structure/` (7): `layered_core`, `hexagonal`, `clean_onion`, `vertical_slice`, `functional_core`, `modular_monolith`, `microkernel`
- `packs/data/` (5): `data_triad`, `ddd_tactical`, `active_record`, `cqrs`, `event_sourcing`
- `packs/wiring/` (1): `di_boundaries`
- `packs/flow/` (7): `transactional_outbox`, `idempotent_inbox`, `saga`, `pipes_and_filters`, `eip_messaging`, `anti_corruption_layer`, `strangler_fig`
- `packs/client_runtime/` (5): `mvu_udf`, `mvvm`, `bff`, `ecs`, `actor_supervision`
- `packs/layout/` (6): `anti_sprawl`, `package_by_layer`, `package_by_feature`, `modular_tree`, `hexagonal_tree`, `test_pairing` (`test_colocated` & `test_mirror`)

### Tier 3: Real AEL `0.3.0` + Path 1 End-to-End Proofs (`examples/`)
Every example compiles as a complete AEL `0.3.0` workspace (`ael.Component`, `ael.Interface`, `ael.State`, `ael.Flow`, `ael.Decision`, `ael.Invariant`, `packs.security`) with our additive ontology layered on top:
1. [`examples/ao_layered_outbox.k`](./examples/ao_layered_outbox.k) — `ao` slice: Invisible Core + Web/CLI Thin Frontends + Data Triad + DI + Transactional Outbox + `packs.security` + Go Realizations.
2. [`examples/spanish_hexagonal.k`](./examples/spanish_hexagonal.k) — Native Spanish Hexagonal Architecture (`ael.Component` + `ael.Interface` + `onto.Play` + Spanish `Archetype`s & `Rule`s).
3. [`examples/vertical_slice_cqrs.k`](./examples/vertical_slice_cqrs.k) — Vertical Slice (`ael.Component` per slice) + CQRS + Outbox + Inbox + Python Realizations (zero shared Service layer).

---

## Verifying KCL Compilation

Run `./verify-kcl.sh` to compile the kernel, all 25 packs, and each of the 3 full AEL `0.3.0` example workspaces against AEL's embedded KCL `v0.13.3` compiler:

```bash
./verify-kcl.sh
```
