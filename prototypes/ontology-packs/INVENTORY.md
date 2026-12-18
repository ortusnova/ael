# Architectural Pattern Pack Inventory

A researched catalog of **31 composable architectural & organizational packs** organized across **6 orthogonal axes**, all expressed in user-space KCL as a **100% additive Path 1 meta-layer directly atop AEL `0.3.0`** (`onto.Term`/`Archetype`, `onto.Play`/`Datum`/`Unit`/`Signal`, `onto.Rule`, `onto.Pipeline`/`BindPipeline`, `onto.NamingPolicy`/`Layout`/`LayoutPattern`/`Realization`).

Real systems rarely use just one style — they **compose** packs from different axes (for example: `layered_core` + `data_triad` + `di_boundaries` + `transactional_outbox`, or `modular_monolith` + `hexagonal` + `ddd_tactical` + `idempotent_inbox`, or `vertical_slice` + `cqrs` + `transactional_outbox`).

---

## Axis 1: Code Structure & Layering (`packs/structure/`)

Defines how code is partitioned inside deployables and libraries, and which way dependencies flow.

| Pack | File | Archetypes (`TermKind`) | Core Structural Laws Enforced | Code Predicates Used |
|---|---|---|---|---|
| **Invisible Core + Thin Frontends** | `packs/structure/layered_core.k` | `invisible_core` (`container`), `thin_frontend` (`container`), `core_service` (`behavior`), `frontend_controller` (`behavior`), `frontend_view` (`behavior`) | Core never imports frontends; frontends forbid owning services/mappers/disk formats and must route mutations through `core_service` (DRY). | `imports`, `calls` |
| **Hexagonal (Ports & Adapters)** | `packs/structure/hexagonal.k` | `hexagon_core` (`container`), `driving_port` (`contract`), `driven_port` (`contract`), `driving_adapter` (`behavior`), `driven_adapter` (`behavior`) | Core depends on zero adapters; adapters never import sibling adapters; every driven adapter implements a driven port. | `imports`, `implements` |
| **Clean / Onion Rings** | `packs/structure/clean_onion.k` | `ring_entities` (`container`), `ring_use_cases` (`container`), `ring_interface_adapters` (`container`), `ring_frameworks` (`container`) | Strict inward Dependency Rule across all four concentric rings. | `imports` |
| **Vertical Slice** | `packs/structure/vertical_slice.k` | `feature_slice` (`container`), `slice_request` (`signal`), `slice_validator` (`behavior`), `slice_handler` (`behavior`) | Every slice has request + validator + handler; zero cross-slice imports (`other_instance = True`); acyclic; handlers route through validators. | `exists`, `imports`, `calls` |
| **Functional Core / Imperative Shell** | `packs/structure/functional_core.k` | `functional_core` (`container`), `imperative_shell` (`container`), `effect_plan` (`signal`) | Functional Core forbids importing shell or calling IO/clock/RNG; shell loads -> pure core transition -> shell commits effects. | `imports`, `calls` |
| **Modular Monolith** | `packs/structure/modular_monolith.k` | `business_module` (`container`), `module_api` (`contract`), `module_internal` (`container`) | Every module exposes a public `module_api`; sibling modules never import `module_internal`; strictly acyclic module graph. | `exists`, `imports` |
| **Microkernel (Plug-in)** | `packs/structure/microkernel.k` | `microkernel_core` (`container`), `extension_point` (`contract`), `plugin_registry` (`behavior`), `plugin_module` (`container`) | Core never imports concrete plugins; plugins implement an extension point and never import sibling plugins. | `imports`, `implements` |

---

## Axis 2: Domain Data & Persistence (`packs/data/`)

Defines how domain concepts are modeled, separated across representations, persisted, and queried.

| Pack | File | Archetypes (`TermKind`) | Core Structural Laws Enforced | Code Predicates Used |
|---|---|---|---|---|
| **Canonical Data Triad** | `packs/data/data_triad.k` | `domain_datum` (`data`), `data_class` (`data`), `wire_format` (`data`), `disk_format` (`data`), `data_mapper` (`behavior`), `unit_of_work` (`contract`) | Every `disk_format` requires a `data_mapper`; `data_class` forbids wire/disk imports & DB tags; `wire_format` never touches `disk_format`; `append_only` trait forbids `Update*`/`Delete*`. | `exists`, `imports`, `annotations`, `naming` |
| **DDD Tactical** | `packs/data/ddd_tactical.k` | `bounded_context` (`container`), `aggregate_root` (`data`), `ddd_entity` (`data`), `value_object` (`data`), `identifier` (`data`), `ddd_repository` (`contract`), `domain_service` (`behavior`), `domain_event` (`signal`) | jMolecules-style laws: every Aggregate Root has a typed Identifier + Repository; Value Objects never reference Entities/Aggregates; cross-aggregate references strictly by Identifier. | `exists`, `imports` |
| **Active Record** *(pragmatic contrast)* | `packs/data/active_record.k` | `active_record_model` (`data`), `ar_controller` (`behavior`), `ar_workflow` (`behavior`) | Allows unified model+table without Data Mapper ceremony, while still forbidding raw SQL calls inside controllers. | `calls` |
| **CQRS** | `packs/data/cqrs.k` | `command_signal` (`signal`), `query_signal` (`signal`), `command_handler` (`behavior`), `query_handler` (`behavior`), `write_model` (`data`), `read_model` (`data`), `projector` (`behavior`) | Query Handlers never import/mutate Write Models or Command Handlers; Command Handlers never depend on stale Read Models; explicit write -> project -> read pipeline. | `imports` |
| **Event Sourcing** | `packs/data/event_sourcing.k` | `es_event` (`signal`), `event_store` (`contract`), `decider` (`behavior`), `projection_checkpoint` (`data`) | Event Store forbids Update/Delete/Truncate; pure Decider (`decide`/`evolve`) forbids importing concrete Event Store IO; optimistic append pipeline + replay verifier. | `imports`, `naming` |

---

## Axis 3: Dependency Injection & Wiring (`packs/wiring/`)

Defines how services, repositories, and ports are constructed and supplied across layers.

| Pack | File | Archetypes & Traits | Core Structural Laws Enforced | Code Predicates Used |
|---|---|---|---|---|
| **DI Boundaries & Composition Root** | `packs/wiring/di_boundaries.k` | `composition_root` (`behavior`), `di_port` (`contract`), `injectable` (`Trait`) | Exclusive capability: ONLY `composition_root` may `constructs` concrete `injectable` types (Services, Data Mappers, UnitOfWork, Ports); `composition_root` itself never calls Data Mappers directly. | `constructs`, `accepts`, `calls` |

---

## Axis 4: Information Flow, Messaging & Distributed Consistency (`packs/flow/`)

Defines *how information moves* across transactions, async relays, external seams, and legacy migrations.

| Pack | File | Archetypes (`TermKind`) | Core Structural Laws Enforced | Code Predicates Used |
|---|---|---|---|---|
| **Transactional Outbox** | `packs/flow/transactional_outbox.k` | `outbox_event` (`signal`), `outbox_writer` (`contract`), `outbox_relay` (`behavior`), `event_broker` (`contract`) | Kills dual-writes statically: ONLY `outbox_relay` may inject or call `event_broker`; producers commit domain write + `outbox_writer.enqueue` in `same_transaction`; requires rollback verifier. | `accepts`, `calls` |
| **Idempotent Inbox** | `packs/flow/idempotent_inbox.k` | `inbox_consumer` (`behavior`), `inbox_store` (`contract`) | Every at-least-once consumer requires an `inbox_store` and routes mutations through `inbox_store.try_record(message.id)` in `same_transaction`; requires duplicate-delivery verifier. | `exists`, `calls` |
| **Distributed Saga** | `packs/flow/saga.k` | `saga_orchestrator` (`behavior`), `saga_step` (`behavior`), `compensation_action` (`behavior`), `saga_log` (`data`) | Every reversible `saga_step` MUST declare a paired idempotent `compensation_action`; forward + reverse-compensation pipeline with failure-injection verifiers. | `exists` |
| **Pipes & Filters** | `packs/flow/pipes_and_filters.k` | `pipe_source` (`behavior`), `pipe_filter` (`behavior`), `pipe_channel` (`data`), `pipe_sink` (`behavior`) | Independent transformation passes: Filters never import sibling Filters; strictly acyclic Source -> Filter -> Sink chain. | `imports` |
| **Enterprise Integration Patterns (EIP)** | `packs/flow/eip_messaging.k` | `message_channel` (`contract`), `dead_letter_channel` (`contract`), `message_router` (`behavior`), `message_translator` (`behavior`), `claim_check` (`signal`) | Every production `message_channel` requires a paired `dead_letter_channel`; explicit format translation & Claim Check for large blobs. | `exists` |
| **Anti-Corruption Layer (ACL)** | `packs/flow/anti_corruption_layer.k` | `external_upstream` (`data`), `acl_translator` (`behavior`) | Exclusive import quarantine: ONLY `acl_translator` may import external/legacy upstream models. | `imports` |
| **Strangler Fig Migration** | `packs/flow/strangler_fig.k` | `strangler_facade` (`behavior`), `legacy_system` (`container`), `replacement_service` (`container`) | Replacement services never import legacy host internals (must survive legacy deletion). | `imports` |

---

## Axis 5: Client, UI, Concurrency & Runtime (`packs/client_runtime/`)

Defines client-side presentation, reactive state loops, game/simulation data-oriented design, and actor concurrency.

| Pack | File | Archetypes (`TermKind`) | Core Structural Laws Enforced | Code Predicates Used |
|---|---|---|---|---|
| **MVU / Elm / MVI / Flux** | `packs/client_runtime/mvu_udf.k` | `mvu_model` (`data`), `mvu_message` (`signal`), `mvu_effect` (`signal`), `mvu_update` (`behavior`), `mvu_view` (`behavior`), `mvu_effect_runner` (`behavior`) | Strict unidirectional data flow: Views never import Effect Runners or mutate state; Update never imports Views or runs effects directly. | `imports` |
| **MVVM** | `packs/client_runtime/mvvm.k` | `mvvm_model` (`data`), `mvvm_viewmodel` (`behavior`), `mvvm_view` (`behavior`) | Views bind only to ViewModels (never bypass to Models/Services); ViewModels never import Views/UI toolkits. | `imports` |
| **Backend for Frontend (BFF)** | `packs/client_runtime/bff.k` | `bff_surface` (`container`), `downstream_api` (`contract`) | BFFs never import sibling BFFs and never bypass downstream APIs to access databases/mappers directly. | `imports` |
| **Entity-Component-System (ECS)** | `packs/client_runtime/ecs.k` | `ecs_entity` (`concept`), `ecs_component` (`data`), `ecs_system` (`behavior`), `ecs_resource` (`data`), `ecs_event` (`signal`) | Components are pure data (forbid System imports); Systems never call sibling Systems directly (communicate only via Components or Events). | `imports`, `calls` |
| **Actor Model & Supervision Trees** | `packs/client_runtime/actor_supervision.k` | `actor_unit` (`behavior`), `actor_message` (`signal`), `supervisor_node` (`container`) | Every Actor has a typed Message protocol and belongs to a Supervisor; Actors forbid direct method calls on sibling Actors (mailbox-only). | `exists`, `calls` |

---

## Axis 6: Directory Organization, Naming & Test-Pairing Layouts (`packs/layout/`)

Orthogonal to architectural style packs: governs how files, folders, exports, companion tests, and forbidden dumping grounds are arranged inside `impl.Bind.owns` territories (from `ael#129` `Blueprint`/`Slot`/`Naming`).

| Pack | File | Primitives Used | Core Organizational Laws Enforced | Code Predicates Used |
|---|---|---|---|---|
| **Anti-Sprawl Hygiene** | `packs/layout/anti_sprawl.k` | `NamingPolicy`, `LayoutPattern` | Zero-ceremony starter mixin: blocks `utils/`, `helpers/`, `misc/`, `common/` dumping grounds and auto-derives forbidden code stems from `Term.avoid`. | `naming`, `exists` |
| **Package by Layer** | `packs/layout/package_by_layer.k` | `LayoutPattern`, `Slot` | Horizontal folders by archetype (`domain/`, `store/`, `services/`, `http/`); `strict_tree = True`; `vocabulary = "exact"` on domain data slots. | `exists`, `naming` |
| **Package by Feature** | `packs/layout/package_by_feature.k` | `LayoutPattern`, `Slot` | Vertical folders per slice (`slices/{slice}/request,validator,handler`); forbids horizontal `controllers/` and `services/` catch-all dirs. | `exists`, `naming` |
| **Modular Monolith Tree** | `packs/layout/modular_tree.k` | `LayoutPattern`, `Slot` | Top-level `modules/{module}/api.*` sole public entrypoint + private `internal/{layer}/...` subtrees. | `exists`, `imports`, `naming` |
| **Hexagonal Directory Tree** | `packs/layout/hexagonal_tree.k` | `LayoutPattern`, `Slot` | Disk layout mirroring `structure.hexagonal`: `core/{domain,ports}/`, `adapters/{in,out}/`, `bootstrap/`. | `exists`, `naming` |
| **Companion Test Pairing** | `packs/layout/test_pairing.k` | `LayoutPattern`, `Slot` | `test_colocated` (`{dir}/{name}_test.*` — Go/Rust/Vitest) and `test_mirror` (`tests/{rel_dir}/test_{name}.*` — Python/Java) companion checks. | `exists` |

---

## Gaps & Potential Future Packs (Not Yet Prototyped)

A few additional families worth considering if we expand this inventory later:
- **Resilience (`packs/resilience/`):** Circuit Breaker, Bulkhead, Timeout + Jitter Retry (every outbound network port must wrap calls with timeout + breaker).
- **Data Engineering (`packs/data_eng/`):** Medallion Architecture (Bronze raw -> Silver conformed -> Gold curated; forbids Gold reading Bronze directly or Bronze containing aggregations).
- **Local-First / Offline Sync (`packs/client_runtime/`):** Local Store + Sync Engine + CRDT/Mutation Queue (UI reads/writes local store only; network calls isolated to Sync Engine).
- **Security / Zero-Trust Boundaries:** Already covered natively by AEL's built-in `packs.security` (`privilege`, `integrity`, `confidentiality`, `sanitizes`).

---

## Sources & References Used

- **Architectural Styles & Taxonomy:**
  - LazyCoder — *Architectural Principles & Map of Styles*: https://lazycoder.net/architectural-principles/00-start-here
  - ArchPatterns — *Software Architecture Patterns Catalog*: https://archpatterns.io/domains/software
  - ArchBoard — *25 Software Architecture Patterns*: https://getarchboard.com/architectures
  - Deply — *Architecture Styles & Decomposition Recipes*: https://vashkatsi.github.io/deply/doc/architectures.html
  - *Be Software Architecture Wise* (Chapter 5: Monoliths, Modular Designs, Vertical Slice): https://bewiseapps.com/software-architecture-wise/pdf/monolithic-styles.pdf
- **Enterprise Application & Persistence Patterns:**
  - Martin Fowler — *Catalog of Patterns of Enterprise Application Architecture (PoEAA)*: https://martinfowler.com/eaaCatalog
  - Martin Fowler — *Repository*: https://martinfowler.com/eaaCatalog/repository.html
- **DDD Stereotypes & Static Architecture Verification:**
  - jMolecules — *Architectural Abstractions & DDD Stereotypes*: https://jmolecules.org
  - jMolecules Research Paper (*Architecturally Evident Code*): https://xmolecules.org/aea-paper.pdf
  - jMolecules ArchUnit Integrations: https://github.com/xmolecules/jmolecules-integrations/tree/main/jmolecules-archunit
  - ContextMapper ArchUnit Extension: https://contextmapper.org/docs/architecture-validation-with-archunit
  - ArchUnit User Guide (Layered, Onion/Hexagonal, Slices): https://archunit.org/userguide/html/000_Index.html
  - Enforcing Module Boundaries with ArchUnit / Deptrac / import-linter / dependency-cruiser: https://devstudioonline.com/articles/architecture/enforcing-module-boundaries-with-architecture-tests
- **Distributed, Messaging & Integration Patterns:**
  - Enterprise Integration Patterns (Gregor Hohpe & Bobby Woolf): https://architecturecompass.com/architectures/integration/enterprise-integration-patterns
  - Microservices Architecture Patterns (Outbox, Inbox, Saga, CQRS, ACL, BFF, Strangler Fig): https://bool.dev/blog/detail/38-microservices-patterns-cheat-sheet
  - Shardcraft — *Distributed Patterns (Saga, Outbox, Inbox, Strangler Fig)*: https://shardcraft.dev/distributed-patterns/recap-and-quiz
  - AWS Prescriptive Guidance — *Cloud Design Patterns*: https://docs.aws.amazon.com/pdfs/prescriptive-guidance/latest/cloud-design-patterns/cloud-design-patterns.pdf
- **Functional, Client UI, Game & Concurrency Patterns:**
  - Functional Core, Imperative Shell: https://kennethlange.com/functional-core-imperative-shell and https://wagoe.org/docs/architecture/fc-is.html
  - Model-View-Update (MVU / Elm / MVI / Flux): https://deltatango.games/decisions/004-platform-adapter-architecture
  - Entity-Component-System (ECS) Formal Model: https://arxiv.org/pdf/2508.15264
  - Typed Actor Supervision Trees: https://arxiv.org/pdf/2512.05224v1
- **AEL Context:**
  - AEL RFC #129 (`ael.Term`): https://github.com/0xff-ai/ael/issues/129
  - AEL `feat/data-pack-prototype` (`schema/packs/data/data.k` on `upstream/feat/data-pack-prototype`)
