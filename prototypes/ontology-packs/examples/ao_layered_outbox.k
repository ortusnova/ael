"""Example 1: Invisible Core + Thin Frontends + Data Triad + DI + Transactional Outbox.

Demonstrates composing FOUR independent Style Packs cleanly on a concrete slice of
`agentic-orchestration`:
  1. `packs.structure.layered_core`    (Invisible Core Library + Web/CLI Thin Frontends)
  2. `packs.data.data_triad`           (DataClass / WireFormat / DiskFormat + DataMapper + AppendOnly)
  3. `packs.wiring.di_boundaries`      (Injectable Services & DataMappers + CompositionRoot)
  4. `packs.flow.transactional_outbox` (Atomic Story+Approval+Outbox commit + Async Relay -> Hatchet)
"""
import onto
import packs.structure.layered_core as lc
import packs.data.data_triad as triad
import packs.wiring.di_boundaries as di
import packs.flow.transactional_outbox as outbox

# --- 1. Containers (Invisible Core + Two Thin Frontends) ---

core_lib = onto.Subject("core_lib") {
    term_kind = "container"
    title = "AO Core Library"
    statement = "Single source of truth for canonical domain data, approval/dispatch services, data mappers, and outbox writers."
    plays = [onto.arch_ref("invisible_core")]
    patterns = [onto.pat_ref("layered_core"), onto.pat_ref("di_boundaries")]
}

web_server = onto.Subject("web_server") {
    term_kind = "container"
    title = "Control-Plane Web & API Server"
    statement = "Thin HTTP/JSON + Svelte frontend plumbing atop core_lib."
    plays = [onto.arch_ref("thin_frontend")]
    relates = [onto.Relation { verb = "wraps", target = onto.subj_ref("core_lib") }]
}

cli_app = onto.Subject("cli_app") {
    term_kind = "container"
    title = "Operator CLI (ao)"
    statement = "Thin terminal flag/stdout plumbing atop core_lib."
    plays = [onto.arch_ref("thin_frontend")]
    relates = [onto.Relation { verb = "wraps", target = onto.subj_ref("core_lib") }]
}

# --- 2. Project-Specific Domain Data & Relationships ---

epic = onto.Subject("epic") {
    term_kind = "data"
    title = "Epic"
    statement = "Top-level goal grouping a DAG of Stories delivered across one or more repositories."
    avoid = ["project_plan", "initiative"]
    in_container = onto.subj_ref("core_lib")
    plays = [onto.arch_ref("domain_datum")]
    patterns = [onto.pat_ref("canonical_triad")]
}

story = onto.Subject("story") {
    term_kind = "data"
    title = "Story"
    statement = "Reviewable unit of engineering work within an Epic dispatched to a worker."
    avoid = ["ticket", "task", "issue"]
    in_container = onto.subj_ref("core_lib")
    plays = [onto.arch_ref("domain_datum")]
    patterns = [onto.pat_ref("canonical_triad")]
    relates = [
        onto.Relation { verb = "belongs_to", target = onto.subj_ref("epic"), cardinality = "1" }
        onto.Relation { verb = "has_many", target = onto.subj_ref("approval_record"), cardinality = "0..*" }
    ]
}

approval_record = onto.Subject("approval_record") {
    term_kind = "data"
    title = "Approval Record"
    statement = "Immutable RBAC-authenticated human decision approving or rejecting a Story or HITL gate."
    avoid = ["signoff", "decision_row"]
    in_container = onto.subj_ref("core_lib")
    plays = [onto.arch_ref("domain_datum")]
    patterns = [onto.pat_ref("canonical_triad")]
    traits = [onto.trait_ref("append_only")]
    relates = [
        onto.Relation { verb = "decided_by", target = onto.subj_ref("principal"), cardinality = "1" }
        onto.Relation { verb = "approves", target = onto.subj_ref("story"), cardinality = "0..1" }
    ]
    overrides = {
        has_disk_format = { table = "approval_audit" }
    }
}

principal = onto.Subject("principal") {
    term_kind = "data"
    title = "Principal"
    statement = "Authenticated human or service identity carrying RBAC roles and MFA claims (not persisted in DB)."
    avoid = ["user_account", "caller_bag"]
    in_container = onto.subj_ref("core_lib")
    plays = [onto.arch_ref("domain_datum")]
    # Composable traits: Memory + Wire only (NO DiskFormat / SQL table!)
    traits = [onto.trait_ref("has_data_class"), onto.trait_ref("has_wire_format")]
}

# --- 3. DI-Injectable Repositories & Business Logic Services (Single Owner in Core) ---

story_repo = onto.Subject("story_repository") {
    term_kind = "behavior"
    title = "Story Data Mapper Repository"
    statement = "Bridges Story DataClass <-> Postgres/SQLite stories table."
    in_container = onto.subj_ref("core_lib")
    plays = [onto.arch_ref("data_mapper")]
    traits = [onto.trait_ref("injectable")]
    relates = [onto.Relation { verb = "maps", target = onto.subj_ref("story") }]
}

approval_repo = onto.Subject("approval_repository") {
    term_kind = "behavior"
    title = "Approval Record Data Mapper Repository"
    statement = "Append-only mapper writing immutable ApprovalRecord rows into approval_audit."
    in_container = onto.subj_ref("core_lib")
    plays = [onto.arch_ref("data_mapper")]
    traits = [onto.trait_ref("injectable")]
    relates = [onto.Relation { verb = "maps", target = onto.subj_ref("approval_record") }]
}

story_approval_service = onto.Subject("story_approval_service") {
    term_kind = "behavior"
    title = "Story Approval Service"
    statement = "Single owner of RBAC/MFA approval validation, Story transition, audit append, and outbox enqueue."
    in_container = onto.subj_ref("core_lib")
    plays = [onto.arch_ref("core_service")]
    traits = [onto.trait_ref("injectable")]
    patterns = [onto.pat_ref("transactional_outbox")]
    relates = [
        onto.Relation { verb = "injects", target = onto.subj_ref("story_repository") }
        onto.Relation { verb = "injects", target = onto.subj_ref("approval_repository") }
        onto.Relation { verb = "emits", target = onto.subj_ref("story_approved_event") }
    ]
}

story_approved_event = onto.Subject("story_approved_event") {
    term_kind = "signal"
    title = "Story Approved Event"
    statement = "Outbox event published after an Approver commits a valid ApprovalRecord."
    in_container = onto.subj_ref("core_lib")
    plays = [onto.arch_ref("outbox_event")]
    relates = [onto.Relation { verb = "carries", target = onto.subj_ref("approval_record") }]
}

# --- 4. Thin Frontend Entrypoints (Web + CLI BOTH Delegate to the SAME Core Service) ---

approve_story_controller = onto.Subject("approve_story_http") {
    term_kind = "behavior"
    title = "Stories HTTP Approval Controller"
    statement = "Decodes HTTP JSON DTO, invokes DI-injected StoryApprovalService, and encodes JSON response."
    in_container = onto.subj_ref("web_server")
    plays = [onto.arch_ref("frontend_controller")]
    relates = [onto.Relation { verb = "delegates_to", target = onto.subj_ref("story_approval_service") }]
}

approve_story_cli = onto.Subject("approve_story_cli") {
    term_kind = "behavior"
    title = "ao approve CLI Command"
    statement = "Parses CLI flags, invokes DI-injected StoryApprovalService, and formats terminal output."
    in_container = onto.subj_ref("cli_app")
    plays = [onto.arch_ref("frontend_controller")]
    relates = [onto.Relation { verb = "delegates_to", target = onto.subj_ref("story_approval_service") }]
}

# --- 5. Stack-Specific Go Realizations (decoupled from the abstract packs!) ---

go_data_class = onto.Realization("go_ao_data_class") {
    stack = "go"
    target_archetype = onto.arch_ref("data_class")
    in_container = onto.subj_ref("core_lib")
    slot = onto.Slot {
        path_template = "control-plane/internal/api/domain/{group:snake}.go"
        symbol_templates = ["{name:pascal}"]
        forbid_annotations = ["db:"]
        forbid_imports = ["database/sql", "github.com/jackc/pgx/*", "net/http"]
    }
}

go_wire_dto = onto.Realization("go_ao_wire_format") {
    stack = "go"
    target_archetype = onto.arch_ref("wire_format")
    in_container = onto.subj_ref("web_server")
    slot = onto.Slot {
        path_template = "control-plane/internal/api/http/{name:snake_plural}.go"
        symbol_templates = ["{name:pascal}DTO", "To{name:pascal}DTO"]
    }
}

go_disk_and_mapper = onto.Realization("go_ao_data_mapper") {
    stack = "go"
    target_archetype = onto.arch_ref("data_mapper")
    in_container = onto.subj_ref("core_lib")
    slot = onto.Slot {
        path_template = "control-plane/internal/api/store/{group:snake}.go"
        symbol_templates = ["Store::*{name:pascal}*", "{name:pascal}Repository"]
        asset_globs = ["control-plane/internal/api/store/migrations/postgres/*.sql"]
    }
}
