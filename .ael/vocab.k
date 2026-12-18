"""Layer 0 Canonical Glossary & Domain Data Graph for AEL itself.

Starts with the canonical terms from `0xff-ai/ael#129` (`workspace`, `pin`) and promotes
AEL's core domain data structures (`Entity`, `Graph`, `Diagnostic`, `SymbolIndex`,
`EditContract`, `WorkbenchBundle`, `Change`) into typed `onto.Datum`s with explicit
relationships and anti-drift `avoid` lists.
"""
import ael
import ael.ref
import ael.impl
import onto
import arch_packs.data.data_triad as triad

# ============================================================================
# Canonical Concepts (`term_kind = "concept"` — pure glossary terms from #129)
# ============================================================================

onto.Term("bounded_evidence") {
    title = "Static Evidence"
    statement = "Observable repository facts (imports, AST signatures, labels, verifier hashes) checked deterministically without executing tests."
    avoid = ["runtime_proof", "llm_judgment"]
    scope = [ref.component("core"), ref.component("ael_wasm")]
}

onto.Term("trusted_revision") {
    title = "Trusted Base"
    statement = "Single resolved Git commit used consistently across spec protection, drift detection, and diagnostic comparison."
    avoid = ["moving_head", "floating_branch"]
    scope = [ref.component("ael_engine")]
}

# ============================================================================
# Core Domain Data & Relationships (`onto.Datum`, `term_kind = "data"`)
# ============================================================================

onto.Datum("workspace") {
    title = "Workspace"
    statement = "The repository and its compiled AEL specification evaluated together by a session."
    avoid = ["project context", "repository session", "spec_project"]
    owner = ref.component("ael_model")
    roles = [onto.arch_ref("domain_datum"), onto.arch_ref("data_class")]
    traits = [onto.trait_ref("has_data_class")]
    relates = [
        onto.Relation { verb = "contains", target = onto.datum_ref("entity"), cardinality = "0..*" }
        onto.Relation { verb = "contains", target = onto.datum_ref("change"), cardinality = "0..*" }
        onto.Relation { verb = "lowers_into", target = onto.datum_ref("graph"), cardinality = "1" }
    ]
}

onto.Datum("entity") {
    title = "Entity"
    statement = "Typed architectural declaration across AEL's four facets (intent, architecture, behavior, reasoning) keyed by `(kind, id)`."
    avoid = ["node_record", "spec_item", "manifest_entry"]
    owner = ref.component("ael_model")
    roles = [onto.arch_ref("domain_datum"), onto.arch_ref("data_class")]
    traits = [onto.trait_ref("has_data_class"), onto.trait_ref("has_wire_format")]
}

onto.Datum("graph") {
    title = "Workspace Graph"
    statement = "Indexed entity graph with reverse references, merged overlays, and static rule evaluations."
    avoid = ["ast_graph", "dep_tree"]
    owner = ref.component("ael_model")
    roles = [onto.arch_ref("domain_datum"), onto.arch_ref("data_class")]
    traits = [onto.trait_ref("has_data_class")]
    relates = [
        onto.Relation { verb = "compiled_from", target = onto.datum_ref("workspace"), cardinality = "1" }
        onto.Relation { verb = "produces", target = onto.datum_ref("diagnostic"), cardinality = "0..*" }
    ]
}

onto.Datum("diagnostic") {
    title = "Diagnostic"
    statement = "Deterministic rule finding carrying severity, rule ID, source location, fix guidance, and escalation criteria."
    avoid = ["lint_error", "warning_msg", "violation_log"]
    owner = ref.component("ael_model")
    roles = [onto.arch_ref("domain_datum")]
    traits = [onto.trait_ref("has_data_class"), onto.trait_ref("has_wire_format")]
}

onto.Datum("pin") {
    title = "Pin"
    statement = "Recorded signature, verifier, or label hash in `.ael/ael.pins` guarding contracts against unreviewed drift."
    avoid = ["lockfile", "snapshot", "checksum_cache"]
    owner = ref.component("ael_model")
    state = ref.component("ael_engine").state("pins")
    roles = [onto.arch_ref("domain_datum")]
    traits = [onto.trait_ref("has_data_class"), onto.trait_ref("has_disk_format")]
    relates = [
        onto.Relation { verb = "hashes", target = onto.datum_ref("entity"), cardinality = "1" }
    ]
    overrides = { has_disk_format = { file = ".ael/ael.pins" } }
}

onto.Datum("symbol_index") {
    title = "Symbol Index"
    statement = "Language-neutral index of repository files, AST symbol spans, `@ael-label` regions, and resolved import edges."
    avoid = ["code_graph", "parse_cache"]
    owner = ref.component("ael_ast")
    roles = [onto.arch_ref("domain_datum"), onto.arch_ref("data_class")]
    traits = [onto.trait_ref("has_data_class")]
}

onto.Datum("edit_contract") {
    title = "Edit Contract"
    statement = "Per-file pre-edit brief listing component ownership, forbidden dependencies, governing decisions, invariants, and verifiers."
    avoid = ["file_summary", "prompt_context"]
    owner = ref.component("ael_model")
    roles = [onto.arch_ref("domain_datum")]
    traits = [onto.trait_ref("has_data_class"), onto.trait_ref("has_wire_format")]
    relates = [
        onto.Relation { verb = "derived_from", target = onto.datum_ref("graph"), cardinality = "1" }
        onto.Relation { verb = "enriched_by", target = onto.datum_ref("symbol_index"), cardinality = "0..1" }
    ]
}

onto.Datum("workbench_bundle") {
    title = "Workbench Bundle"
    statement = "Versioned JSON report projection shared between native daemon HTTP endpoints, static exports, and browser WASI compilation."
    avoid = ["ui_payload", "raw_dump", "graph_json"]
    owner = ref.component("ael_model")
    roles = [onto.arch_ref("domain_datum"), onto.arch_ref("wire_format")]
    traits = [onto.trait_ref("has_data_class"), onto.trait_ref("has_wire_format")]
    relates = [
        onto.Relation { verb = "projects", target = onto.datum_ref("graph"), cardinality = "1" }
    ]
}

onto.Datum("change") {
    title = "Active Change"
    statement = "Time-boxed migration record declaring deprecations, rule waivers, and a freeze baseline against a target Git revision."
    avoid = ["migration_ticket", "suppression_file"]
    owner = ref.component("ael_model")
    roles = [onto.arch_ref("domain_datum")]
    traits = [onto.trait_ref("has_data_class"), onto.trait_ref("has_wire_format")]
}
