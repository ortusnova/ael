"""Example 1 (Path 1 — Additive Meta-Layer Atop Real AEL 0.3.0):
Invisible Core + Thin Frontends + Data Triad + DI + Transactional Outbox on `ao`.

Shows how existing AEL 0.3.0 entities (`ael.Component`, `ael.Interface`, `ael.State`,
`ael.Invariant`, `ael.Decision`, `ael.Flow`, `security.Label`, `impl.Bind`) stay 100% intact,
while the additive ontology layer (`onto.Play`, `onto.Datum`, `onto.Unit`, `onto.Signal`,
`onto.BindPipeline`, `onto.Realization`) layers vocabulary, domain relationships, DRY rules,
DI boundaries, and outbox verification right on top — with ZERO duplication!
"""
import ael
import ael.ref
import ael.impl
import packs.security as security
import onto
import arch_packs.structure.layered_core as lc
import arch_packs.data.data_triad as triad
import arch_packs.wiring.di_boundaries as di
import arch_packs.flow.transactional_outbox as outbox
import arch_packs.layout.anti_sprawl as hygiene
import arch_packs.layout.package_by_layer as pbl
import arch_packs.layout.test_pairing as test_pair

# ============================================================================
# 1. Existing AEL 0.3.0 Core Spec (100% Unchanged!)
# ============================================================================

ael.Invariant("rbac_approvals_authoritative") {
    category = "security"
    title = "RBAC Approvals & Append-Only Audit Are Authoritative"
    statement = "Only authenticated approvers may approve stories, persisted in an append-only Postgres audit log."
    scope = [ref.component("ao_core"), ref.component("api_http")]
}

ael.Decision("invisible_core_shared_by_frontends") {
    title = "Invisible Core Library Shared by Web and CLI Frontends"
    statement = "All approval validation, state transitions, and persistence live once in ao_core; web and CLI frontends are pure plumbing."
    rationale = "Prevents agents from duplicating domain validation or DB queries across HTTP routes and CLI commands."
    governs = [ref.component("ao_core"), ref.component("api_http"), ref.component("ao_cli")]
    rejected_alternatives = {
        fat_controllers = "Putting SQL or RBAC logic inside HTTP handlers forces CLI and workers to reimplement the same rules."
    }
}

ael.Interface("control_api") {
    mechanism = "api"
    title = "Control-Plane HTTP & SSE API"
    statement = "Authenticated wire boundary for operator web and CLI clients."
}

ael.Component("hatchet") {
    external = True
    title = "Hatchet Orchestrator"
    statement = "External durable workflow broker receiving relayed domain events."
}

# Core containers stay ordinary `ael.Component`s!
ael.Component("ao_core") {
    runtime = "go_library"
    title = "AO Invisible Core Library"
    statement = "Owns canonical domain data, RBAC approval services, persistence mappers, and outbox writers."
    preserves = [ref.invariant("rbac_approvals_authoritative")]
}

ael.Component("api_domain") {
    parent = ref.component("ao_core")
    visibility = "public"
    title = "Canonical Domain Data Classes"
    statement = "Pure Go runtime domain structs and invariant validation with zero SQL or HTTP imports."
}

ael.Component("api_store") {
    parent = ref.component("ao_core")
    visibility = "internal"
    title = "Postgres/SQLite Data Mappers & Outbox Store"
    statement = "Owns SQL migrations, Data Mapper repositories, UnitOfWork transactions, and OutboxWriter."
    uses = [ref.component("api_domain")]
}

ael.Component("api_http") {
    runtime = "go_binary"
    title = "Control-Plane Web & HTTP Frontend"
    statement = "Thin HTTP/JSON + Svelte plumbing translating wire DTOs <-> api_domain and calling DI-injected core services."
    implements = [ref.interface("control_api")]
    uses = [ref.component("ao_core")]
}

ael.Component("ao_cli") {
    runtime = "go_cli"
    title = "Operator CLI Frontend (ao)"
    statement = "Thin terminal flag/stdout plumbing calling DI-injected core services or control_api."
    uses = [ref.component("ao_core")]
}

ael.Component("outbox_worker") {
    runtime = "go_binary"
    title = "Outbox Relay Worker"
    statement = "Polls unpublished outbox rows and relays them idempotently to Hatchet."
    uses = [ref.component("ao_core"), ref.component("hatchet")]
}

ael.State(ref.component("api_store"), "work_and_approval_ledger") {
    form = "store"
    persistence = "replicated"
    access = "owner_only"
    concurrency = "mvcc"
    title = "Workstreams, Stories & Approval Audit Ledger"
    statement = "Authoritative CNPG Postgres store for stories, append-only approval_audit, and outbox_events."
    preserves = [ref.invariant("rbac_approvals_authoritative")]
}

ael.Flow("story_approval_outbox") {
    mode = "pipeline"
    title = "Story Approval Atomic Commit & Outbox Relay"
    statement = "Validates RBAC approval, writes Story + ApprovalRecord + OutboxEvent in one transaction, and relays to Hatchet."
    trigger = "POST /api/stories/:id/decision or `ao approve`"
    steps = [
        ael.Step(ref.component("api_http")) { action = "Decode JSON DTO into domain input and delegate to StoryApprovalService." }
        ael.Step(ref.component("api_store")) { action = "Commit Story update, append ApprovalRecord, and enqueue OutboxEvent atomically." }
        ael.Step(ref.component("outbox_worker")) { action = "Relay committed OutboxEvent to Hatchet with idempotency key." }
    ]
    preserves = [ref.invariant("rbac_approvals_authoritative")]
}

# Existing AEL security pack & verifier bindings work right alongside onto!
security.Label(ref.component("api_store")) { privilege = "privileged" }
security.Label(ref.interface("control_api")) { integrity = "untrusted" }
impl.Bind(ref.invariant("rbac_approvals_authoritative")) {
    unverified = [
        impl.Gap { reason = "Standalone prototype example; bind real Go test symbols via verified_by in repo." }
    ]
}

# ============================================================================
# 2. Path 1 Additive Layer: Attach Archetypes & Patterns to Existing AEL Entities!
#    (Zero duplicate container declarations; replaces ~50 hand-written Forbids!)
# ============================================================================

onto.Play(ref.component("ao_core")) {
    roles = [onto.arch_ref("invisible_core")]
    patterns = [onto.pat_ref("layered_core"), onto.pat_ref("di_boundaries")]
}

onto.Play(ref.component("api_domain")) {
    roles = [onto.arch_ref("data_class")]
}

onto.Play(ref.component("api_store")) {
    roles = [onto.arch_ref("disk_format"), onto.arch_ref("data_mapper"), onto.arch_ref("outbox_writer")]
    traits = [onto.trait_ref("injectable")]
}

onto.Play(ref.component("api_http")) {
    roles = [onto.arch_ref("thin_frontend"), onto.arch_ref("wire_format")]
    relates = [onto.Relation { verb = "wraps", target = ref.component("ao_core") }]
}

onto.Play(ref.component("ao_cli")) {
    roles = [onto.arch_ref("thin_frontend")]
    relates = [onto.Relation { verb = "wraps", target = ref.component("ao_core") }]
}

onto.Play(ref.component("outbox_worker")) {
    roles = [onto.arch_ref("outbox_relay")]
}

onto.Play(ref.component("hatchet")) {
    roles = [onto.arch_ref("event_broker")]
}

# Bind the concrete core `ael.Flow` to the reusable `transactional_outbox_flow` Pipeline!
onto.BindPipeline(ref.flow("story_approval_outbox")) {
    follows = onto.pipe_ref("transactional_outbox_flow")
    bindings = {
        producer = onto.unit_ref("story_approval_service")
        writer = ref.component("api_store")
        relay = ref.component("outbox_worker")
        broker = ref.component("hatchet")
    }
    preserves = [ref.invariant("rbac_approvals_authoritative")]
    verified_by = [
        impl.symbol("TestApproveStory_RollsBackOutboxOnRepoError", purpose = "Proves failed domain write commits zero outbox rows."),
    ]
}

# ============================================================================
# 3. Fine-Grained Domain Ontology (Things AEL 0.3.0 Core Intentionally Omits)
# ============================================================================

# --- Domain Data & Relationships ---

onto.Datum("epic") {
    title = "Epic"
    statement = "Top-level goal grouping a DAG of Stories delivered across one or more repositories."
    avoid = ["project_plan", "initiative"]
    owner = ref.component("api_domain")
    state = ref.component("api_store").state("work_and_approval_ledger")
    roles = [onto.arch_ref("domain_datum")]
    patterns = [onto.pat_ref("canonical_triad")]
}

onto.Datum("story") {
    title = "Story"
    statement = "Reviewable unit of engineering work within an Epic dispatched to a worker."
    avoid = ["ticket", "task", "issue"]
    owner = ref.component("api_domain")
    state = ref.component("api_store").state("work_and_approval_ledger")
    roles = [onto.arch_ref("domain_datum")]
    patterns = [onto.pat_ref("canonical_triad")]
    relates = [
        onto.Relation { verb = "belongs_to", target = onto.datum_ref("epic"), cardinality = "1" }
        onto.Relation { verb = "has_many", target = onto.datum_ref("approval_record"), cardinality = "0..*" }
    ]
}

onto.Datum("approval_record") {
    title = "Approval Record"
    statement = "Immutable RBAC-authenticated human decision approving or rejecting a Story or HITL gate."
    avoid = ["signoff", "decision_row"]
    owner = ref.component("api_domain")
    state = ref.component("api_store").state("work_and_approval_ledger")
    roles = [onto.arch_ref("domain_datum")]
    patterns = [onto.pat_ref("canonical_triad")]
    traits = [onto.trait_ref("append_only")]
    relates = [
        onto.Relation { verb = "decided_by", target = onto.datum_ref("principal"), cardinality = "1" }
        onto.Relation { verb = "approves", target = onto.datum_ref("story"), cardinality = "0..1" }
    ]
    overrides = { has_disk_format = { table = "approval_audit" } }
}

onto.Datum("principal") {
    title = "Principal"
    statement = "Authenticated human or service identity carrying RBAC roles and MFA claims (no DB table)."
    avoid = ["user_account", "caller_bag"]
    owner = ref.component("api_domain")
    roles = [onto.arch_ref("domain_datum")]
    traits = [onto.trait_ref("has_data_class"), onto.trait_ref("has_wire_format")]
}

# --- Single-Responsibility Behavioral Units (Core Services, Mappers, Thin Controllers) ---

onto.Unit("story_repository") {
    title = "Story Data Mapper Repository"
    statement = "Bridges Story DataClass <-> Postgres/SQLite stories table."
    in_component = ref.component("api_store")
    roles = [onto.arch_ref("data_mapper")]
    traits = [onto.trait_ref("injectable")]
    relates = [onto.Relation { verb = "maps", target = onto.datum_ref("story") }]
}

onto.Unit("approval_repository") {
    title = "Approval Record Data Mapper Repository"
    statement = "Append-only mapper writing immutable ApprovalRecord rows into approval_audit."
    in_component = ref.component("api_store")
    roles = [onto.arch_ref("data_mapper")]
    traits = [onto.trait_ref("injectable")]
    relates = [onto.Relation { verb = "maps", target = onto.datum_ref("approval_record") }]
}

onto.Unit("story_approval_service") {
    title = "Story Approval Service"
    statement = "Single owner of RBAC/MFA approval validation, Story transition, audit append, and outbox enqueue."
    in_component = ref.component("ao_core")
    roles = [onto.arch_ref("core_service")]
    traits = [onto.trait_ref("injectable")]
    patterns = [onto.pat_ref("transactional_outbox")]
    preserves = [ref.invariant("rbac_approvals_authoritative")]
    relates = [
        onto.Relation { verb = "injects", target = onto.unit_ref("story_repository") }
        onto.Relation { verb = "injects", target = onto.unit_ref("approval_repository") }
        onto.Relation { verb = "emits", target = onto.signal_ref("story_approved") }
    ]
}

onto.Signal("story_approved") {
    title = "Story Approved Event"
    statement = "Outbox event emitted when an Approver commits a valid ApprovalRecord."
    owner = ref.component("ao_core")
    roles = [onto.arch_ref("outbox_event")]
    payload = onto.datum_ref("approval_record")
}

# Both Web and CLI thin frontends delegate to the EXACT SAME Core Service Unit!
onto.Unit("approve_story_http") {
    title = "Stories HTTP Approval Controller"
    statement = "Decodes HTTP JSON DTO, calls DI-injected StoryApprovalService, and renders JSON response."
    in_component = ref.component("api_http")
    roles = [onto.arch_ref("frontend_controller")]
    relates = [onto.Relation { verb = "delegates_to", target = onto.unit_ref("story_approval_service") }]
    code = [impl.symbol("StoriesHandler::handleStoryDecision", file = "control-plane/internal/api/http/stories.go")]
}

onto.Unit("approve_story_cli") {
    title = "ao approve CLI Command"
    statement = "Parses CLI flags, calls DI-injected StoryApprovalService, and prints terminal status."
    in_component = ref.component("ao_cli")
    roles = [onto.arch_ref("frontend_controller")]
    relates = [onto.Relation { verb = "delegates_to", target = onto.unit_ref("story_approval_service") }]
}

# ============================================================================
# 4. Layer 2: Naming Policy, Component Layouts (#129 Blueprints) & Go Realizations
# ============================================================================

onto.NamingPolicy("ao_go_naming") {
    stack = "go"
    title = "AO Control-Plane Canonical Naming Policy"
    statement = "Auto-derives forbidden code stems from Term.avoid within each Term's scope and blocks generic dumping-ground names."
    derive_from_avoid = True
    check_targets = ["filename", "dir", "type_decl", "func_decl"]
    allow_stems = ["HttpClient"]
    forbid_stems = ["Util", "Helper", "Misc", "Common", "Manager"]
    case_rules = {
        filename = "snake_case"
        type_decl = "PascalCase"
    }
}

# Refines `impl.Bind.owns` of `api_http` with strict_tree, exact datum vocab, and colocated tests
onto.Layout(ref.component("api_http")) {
    follows = "package_by_layer"
    naming_policy = "ao_go_naming"
    strict_tree = True
    forbid_paths = ["**/utils/**", "**/helpers/**", "**/misc/**", "**/common/**"]
    public_entrypoints = ["control-plane/internal/api/http/routes.go"]
    slots = [
        onto.Slot {
            id = "wire_resource_handler"
            archetypes = [onto.arch_ref("frontend_controller"), onto.arch_ref("wire_format")]
            path_template = "control-plane/internal/api/http/{datum:snake_plural}.go"
            exports = ["{datum:pascal}DTO", "To{datum:pascal}DTO"]
            vocabulary = "exact"
            companions = ["control-plane/internal/api/http/{datum:snake_plural}_test.go"]
        }
        onto.Slot {
            id = "http_infrastructure"
            path_template = "control-plane/internal/api/http/{name:snake}.go"
            vocabulary = "open"
        }
    ]
}

onto.Layout(ref.component("api_domain")) {
    follows = "package_by_layer"
    naming_policy = "ao_go_naming"
    strict_tree = True
    forbid_paths = ["**/utils/**", "**/helpers/**"]
    slots = [
        onto.Slot {
            id = "domain_data_classes"
            archetypes = [onto.arch_ref("data_class")]
            path_template = "control-plane/internal/api/domain/{group:snake}.go"
            exports = ["{datum:pascal}"]
            vocabulary = "exact"
            forbid_annotations = ["db:"]
            forbid_imports = ["database/sql", "github.com/jackc/pgx/*", "net/http"]
        }
    ]
}

onto.Layout(ref.component("api_store")) {
    follows = "package_by_layer"
    naming_policy = "ao_go_naming"
    strict_tree = True
    forbid_paths = ["**/utils/**", "**/helpers/**"]
    slots = [
        onto.Slot {
            id = "data_mapper_store"
            archetypes = [onto.arch_ref("data_mapper"), onto.arch_ref("disk_format")]
            path_template = "control-plane/internal/api/store/{group:snake}.go"
            symbol_templates = ["Store::*{datum:pascal}*", "{datum:pascal}Repository"]
            vocabulary = "compound"
            companions = ["control-plane/internal/api/store/store_test.go"]
            asset_globs = ["control-plane/internal/api/store/migrations/postgres/*.sql"]
        }
    ]
}

onto.Realization("go_ao_data_class") {
    stack = "go"
    target_archetype = onto.arch_ref("data_class")
    in_component = ref.component("api_domain")
    slot = onto.Slot {
        path_template = "control-plane/internal/api/domain/{group:snake}.go"
        symbol_templates = ["{name:pascal}"]
        forbid_annotations = ["db:"]
        forbid_imports = ["database/sql", "github.com/jackc/pgx/*", "net/http"]
    }
}

onto.Realization("go_ao_wire_format") {
    stack = "go"
    target_archetype = onto.arch_ref("wire_format")
    in_component = ref.component("api_http")
    slot = onto.Slot {
        path_template = "control-plane/internal/api/http/{name:snake_plural}.go"
        symbol_templates = ["{name:pascal}DTO", "To{name:pascal}DTO"]
    }
}

onto.Realization("go_ao_data_mapper") {
    stack = "go"
    target_archetype = onto.arch_ref("data_mapper")
    in_component = ref.component("api_store")
    slot = onto.Slot {
        path_template = "control-plane/internal/api/store/{group:snake}.go"
        symbol_templates = ["Store::*{name:pascal}*", "{name:pascal}Repository"]
        asset_globs = ["control-plane/internal/api/store/migrations/postgres/*.sql"]
    }
}
