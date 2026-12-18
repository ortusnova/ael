"""Layer 1 Architectural Ontology for AEL itself (Path 1 Additive Meta-Layer).

Replaces 22 repetitive hand-written `ael.Forbid(...)` edges across `.ael/system.k` with:
1. Composed reusable packs (`layered_core`, `pipes_and_filters`, `mvvm`) + 6 AEL-specific archetypes;
2. `onto.Play(...)` attachments onto existing `ael.Component` / `ael.Interface` entities (zero duplication);
3. Five concise, decision-backed quantified `onto.Rule`s that also protect any future crate or UI view;
4. Single-responsibility `onto.Unit`s and `onto.BindPipeline(...)` bindings on AEL's core flows.
"""
import ael
import ael.ref
import ael.impl
import onto
import arch_packs.structure.layered_core as lc
import arch_packs.flow.pipes_and_filters as pnf
import arch_packs.client_runtime.mvvm as mvvm

# ============================================================================
# 1. AEL-Specific Building-Block Archetypes (Extending the Reusable Packs)
# ============================================================================

onto.Archetype("pure_model_crate") {
    term_kind = "container"
    applies_to_ael = ["component"]
    title = "Pure Semantic Model Crate"
    statement = "Shared leaf crate defining typed entities, graph rules, and report schemas with zero compiler, AST, Git, or CLI dependencies."
    avoid = ["shared_utils", "common_crate"]
}

onto.Archetype("neutral_index_crate") {
    term_kind = "container"
    applies_to_ael = ["component"]
    title = "Neutral Source Index Crate"
    statement = "Language-fact extractor (symbols, labels, imports) kept completely ignorant of KCL compilation and AEL graph policy."
    avoid = ["policy_parser", "spec_indexer"]
}

onto.Archetype("wasi_portable_crate") {
    term_kind = "container"
    applies_to_ael = ["component"]
    title = "WASI-Portable Compilation Crate"
    statement = "Crate that must compile to `wasm32-wasip1` without native source grammars, engine sessions, or Git object access."
    avoid = ["native_only_compiler"]
}

onto.Archetype("native_engine_crate") {
    term_kind = "container"
    applies_to_ael = ["component"]
    title = "Native Verification Engine Crate"
    statement = "Stateful repository session engine combining compiled graphs, source indexing, and Git evidence (native-only)."
}

onto.Archetype("compiler_runtime_dep") {
    term_kind = "container"
    applies_to_ael = ["component"]
    title = "KCL Evaluation Runtime Dependency"
    statement = "External KCL evaluator used strictly by the workspace compiler, never by the pure model, neutral index, or browser UI."
}

onto.Archetype("native_host_dep") {
    term_kind = "container"
    applies_to_ael = ["component"]
    title = "Native / Host-Only Dependency"
    statement = "External library or runtime capability (Git, Tree-sitter, Node fs/processes) unavailable inside WASI or browser sandboxes."
}

onto.Archetype("browser_view_module") {
    term_kind = "container"
    applies_to_ael = ["component"]
    extends = onto.arch_ref("mvvm_view")
    title = "Browser Workbench View Module"
    statement = "Pure browser-safe UI module rendering validated Workbench reports without native Rust core or Node host APIs."
    avoid = ["node_view", "fs_component"]
}

onto.Archetype("native_cli_crate") {
    term_kind = "container"
    applies_to_ael = ["component"]
    extends = onto.arch_ref("thin_frontend")
    title = "Native CLI & Daemon Binary Crate"
    statement = "Native command-line binary and local worktree daemon wrapping `core`; unavailable in browser sandboxes."
}

onto.Archetype("dist_wrapper") {
    term_kind = "container"
    applies_to_ael = ["component"]
    extends = onto.arch_ref("thin_frontend")
    title = "Distribution & Integration Wrapper"
    statement = "Thin packaging, release script, or agent-harness adapter invoking the compiled `ael` CLI."
}

# ============================================================================
# 2. Attach Archetypes & Patterns to Existing AEL 0.3.0 Entities (`onto.Play`)
# ============================================================================

# --- Core Six-Crate Workspace ---

onto.Play(ref.component("core")) {
    roles = [onto.arch_ref("invisible_core")]
    patterns = [onto.pat_ref("layered_core"), onto.pat_ref("pipes_and_filters")]
}

onto.Play(ref.component("ael_model")) {
    roles = [onto.arch_ref("pure_model_crate"), onto.arch_ref("data_class"), onto.arch_ref("pipe_filter")]
}

onto.Play(ref.component("ael_ast")) {
    roles = [onto.arch_ref("neutral_index_crate"), onto.arch_ref("pipe_source")]
}

onto.Play(ref.component("ael_kcl")) {
    roles = [onto.arch_ref("wasi_portable_crate"), onto.arch_ref("pipe_source")]
}

onto.Play(ref.component("ael_engine")) {
    roles = [onto.arch_ref("native_engine_crate"), onto.arch_ref("pipe_sink")]
}

# --- Thin Runtimes & Distribution Surfaces ---

onto.Play(ref.component("ael_cli")) {
    roles = [onto.arch_ref("native_cli_crate")]
    relates = [onto.Relation { verb = "wraps", target = ref.component("core") }]
}

onto.Play(ref.component("ael_wasm")) {
    roles = [onto.arch_ref("wasi_portable_crate"), onto.arch_ref("thin_frontend"), onto.arch_ref("pipe_sink")]
    relates = [onto.Relation { verb = "projects", target = ref.component("ael_kcl") }]
}

onto.Play(ref.component("delivery"))     { roles = [onto.arch_ref("dist_wrapper")] }
onto.Play(ref.component("npm_launcher")) { roles = [onto.arch_ref("dist_wrapper")] }
onto.Play(ref.component("pi_extension")) { roles = [onto.arch_ref("dist_wrapper")] }
onto.Play(ref.component("ui_tooling"))   { roles = [onto.arch_ref("dist_wrapper")] }

# --- Browser Workbench (MVVM: workspace_data = ViewModel/Data Access; views = pure browser modules) ---

onto.Play(ref.component("workbench")) {
    roles = [onto.arch_ref("thin_frontend"), onto.arch_ref("browser_view_module")]
    patterns = [onto.pat_ref("mvvm")]
}

onto.Play(ref.component("workspace_data")) {
    roles = [onto.arch_ref("browser_view_module"), onto.arch_ref("mvvm_viewmodel")]
}

onto.Play(ref.component("reader"))       { roles = [onto.arch_ref("browser_view_module")] }
onto.Play(ref.component("atlas"))        { roles = [onto.arch_ref("browser_view_module")] }
onto.Play(ref.component("diagrams"))     { roles = [onto.arch_ref("browser_view_module")] }
onto.Play(ref.component("presentation")) { roles = [onto.arch_ref("browser_view_module")] }
onto.Play(ref.component("theme"))        { roles = [onto.arch_ref("browser_view_module")] }

# --- External Native / Host-Only Dependencies ---

onto.Play(ref.component("kcl_runner"))     { roles = [onto.arch_ref("compiler_runtime_dep")] }
onto.Play(ref.component("gix"))            { roles = [onto.arch_ref("native_host_dep")] }
onto.Play(ref.component("tree_sitter"))    { roles = [onto.arch_ref("native_host_dep")] }
onto.Play(ref.component("node_fs"))        { roles = [onto.arch_ref("native_host_dep")] }
onto.Play(ref.component("node_processes")) { roles = [onto.arch_ref("native_host_dep")] }

# ============================================================================
# 3. Five Quantified `onto.Rule`s Superseding 22 Manual `ael.Forbid` Lines!
# ============================================================================

onto.Rule("ael_pure_model_zero_infra") {
    per = [ref.decision("six_crate_workspace")]
    title = "Pure Semantic Model Crate Forbids Compiler, Index, Engine, Frontends & Native Host Deps"
    statement = "Keeps `ael_model` shared cleanly across native CLI, engine, and WASI runtimes with zero IO/compiler coupling."
    for_each = onto.Selector { archetypes = [onto.arch_ref("pure_model_crate")] }
    forbids = [
        onto.EdgeConstraint {
            predicate = "imports"
            target = onto.Selector {
                archetypes = [
                    onto.arch_ref("wasi_portable_crate"),
                    onto.arch_ref("neutral_index_crate"),
                    onto.arch_ref("native_engine_crate"),
                    onto.arch_ref("thin_frontend"),
                    onto.arch_ref("native_host_dep"),
                    onto.arch_ref("compiler_runtime_dep"),
                ]
            }
            per = [ref.decision("six_crate_workspace")]
            reason = "The semantic model stays independent of compilation, source discovery, Git, and transport code."
        }
    ]
}

onto.Rule("ael_neutral_index_zero_policy") {
    per = [ref.decision("neutral_index")]
    title = "Neutral Source Index Forbids Semantic Model, Compiler & Engine"
    statement = "Repository source facts remain neutral so `ael scan` works before any `.ael/` specification exists."
    for_each = onto.Selector { archetypes = [onto.arch_ref("neutral_index_crate")] }
    forbids = [
        onto.EdgeConstraint {
            predicate = "imports"
            target = onto.Selector {
                archetypes = [
                    onto.arch_ref("pure_model_crate"),
                    onto.arch_ref("wasi_portable_crate"),
                    onto.arch_ref("native_engine_crate"),
                    onto.arch_ref("compiler_runtime_dep"),
                ]
            }
            per = [ref.decision("neutral_index")]
            reason = "Language adapters extract normalized symbols, labels, and imports independently of KCL and graph rules."
        }
    ]
}

onto.Rule("ael_wasi_portable_no_native_host") {
    per = [ref.decision("portable_projection"), ref.constraint("portable_compilation")]
    title = "WASI-Portable Crates Forbid Native Engine, Source Index & Host-Only Crates"
    statement = "Guarantees `ael_kcl` and `ael_wasm` compile cleanly to `wasm32-wasip1` without Git or Tree-sitter."
    for_each = onto.Selector { archetypes = [onto.arch_ref("wasi_portable_crate")] }
    forbids = [
        onto.EdgeConstraint {
            predicate = "imports"
            target = onto.Selector {
                archetypes = [
                    onto.arch_ref("neutral_index_crate"),
                    onto.arch_ref("native_engine_crate"),
                    onto.arch_ref("native_host_dep"),
                ]
            }
            per = [ref.decision("portable_projection"), ref.constraint("portable_compilation")]
            reason = "Native source indexing, Tree-sitter grammars, and Git access cannot link into the WASI browser build."
        }
    ]
}

onto.Rule("ael_browser_no_native_or_node") {
    per = [ref.decision("browser_report_boundary")]
    title = "Browser Workbench Modules Forbid Native Core, CLI & Node Host APIs"
    statement = "Ensures all Workbench views run identically in a static browser deployment and live daemon."
    for_each = onto.Selector { archetypes = [onto.arch_ref("browser_view_module")] }
    forbids = [
        onto.EdgeConstraint {
            predicate = "imports"
            target = onto.Selector {
                archetypes = [
                    onto.arch_ref("invisible_core"),
                    onto.arch_ref("native_cli_crate"),
                    onto.arch_ref("native_host_dep"),
                    onto.arch_ref("compiler_runtime_dep"),
                    onto.arch_ref("dist_wrapper"),
                ]
            }
            per = [ref.decision("browser_report_boundary")]
            reason = "Workbench views consume validated reports and never depend on native repository, Node fs, or subprocess APIs."
        }
    ]
}

onto.Rule("ael_core_forbids_cli_and_dist") {
    per = [ref.decision("six_crate_workspace")]
    title = "Verification Core Never Imports CLI or Distribution Frontends"
    statement = "Preserves strict downward dependency direction from thin CLI/distribution surfaces into `core`."
    for_each = onto.Selector { archetypes = [onto.arch_ref("invisible_core")] }
    forbids = [
        onto.EdgeConstraint {
            predicate = "imports"
            target = onto.Selector { archetypes = [onto.arch_ref("thin_frontend"), onto.arch_ref("dist_wrapper")] }
            per = [ref.decision("six_crate_workspace")]
            reason = "Core crates remain reusable libraries independent of CLI command handling and distribution wrappers."
        }
    ]
}

# ============================================================================
# 4. Key Single-Responsibility Units & Pipeline Bindings
# ============================================================================

onto.Unit("workspace_compiler") {
    title = "Workspace Compiler"
    statement = "Discovers authored `.ael/` packages, enforces package isolation, and lowers KCL into a typed Workspace."
    in_component = ref.component("ael_kcl")
    roles = [onto.arch_ref("pipe_source")]
    operations = [ref.component("ael_kcl").operation("load_workspace")]
    preserves = [ref.invariant("package_isolation")]
    code = [impl.symbol("WorkspaceLayout::compile")]
}

onto.Unit("graph_validator") {
    title = "Graph Builder & Rule Runner"
    statement = "Indexes entities and reverse references, merges overlays, and evaluates all static graph and security rules."
    in_component = ref.component("ael_model")
    roles = [onto.arch_ref("pipe_filter")]
    operations = [ref.component("ael_model").operation("build_and_check_graph")]
    code = [impl.symbol("Graph::build_with_overlays"), impl.symbol("RuleRunner::run_all")]
}

onto.Unit("symbol_indexer") {
    title = "Neutral Symbol & Import Indexer"
    statement = "Builds language-neutral symbol spans, `@ael-label` regions, and resolved imports across supported languages."
    in_component = ref.component("ael_ast")
    roles = [onto.arch_ref("pipe_source")]
    operations = [ref.component("ael_ast").operation("extract_and_index")]
    code = [impl.symbol("SymbolIndex::build")]
}

onto.Unit("verification_engine") {
    title = "Repository Verification Engine"
    statement = "Joins compiled Workspace Graph with SymbolIndex and Git snapshots to evaluate checks, contracts, diffs, and pins."
    in_component = ref.component("ael_engine")
    roles = [onto.arch_ref("pipe_sink")]
    operations = [
        ref.component("ael_engine").operation("run_check")
        ref.component("ael_engine").operation("record_pins")
        ref.component("ael_engine").operation("refresh_inputs")
    ]
    preserves = [ref.invariant("protected_spec"), ref.invariant("pin_preflight")]
    code = [impl.symbol("Engine", file = "crates/ael-engine/src/session/mod.rs")]
}

onto.Unit("wasm_bundle_projector") {
    title = "WASI Workbench Bundle Projector"
    statement = "Projects a compiled spec-only Workspace into validated Workbench report bundles inside `wasm32-wasip1`."
    in_component = ref.component("ael_wasm")
    roles = [onto.arch_ref("pipe_sink")]
    operations = [ref.component("ael_wasm").operation("compile_bundle")]
    preserves = [ref.invariant("honest_snapshot")]
    code = [impl.symbol("build_workbench_bundle")]
}

# Bind AEL's concrete `ael.Flow`s to the reusable `pipes_and_filters_chain` Pipeline!
onto.BindPipeline(ref.flow("check_pipeline")) {
    follows = onto.pipe_ref("pipes_and_filters_chain")
    bindings = {
        source = onto.unit_ref("workspace_compiler")
        stage_filter = onto.unit_ref("graph_validator")
        pipe = onto.datum_ref("graph")
        sink = onto.unit_ref("verification_engine")
    }
    verified_by = [
        impl.symbol("static_checks_and_agent_diagnostics_fire_accurately")
        impl.symbol("readonly_spec_base_catches_committed_signature_drift_as_error")
    ]
}

onto.BindPipeline(ref.flow("browser_compilation")) {
    follows = onto.pipe_ref("pipes_and_filters_chain")
    bindings = {
        source = onto.unit_ref("workspace_compiler")
        stage_filter = onto.unit_ref("graph_validator")
        pipe = onto.datum_ref("workbench_bundle")
        sink = onto.unit_ref("wasm_bundle_projector")
    }
    preserves = [ref.invariant("honest_snapshot")]
    verified_by = [
        impl.symbol("wasm_bundle_matches_every_registered_workbench_schema")
        impl.symbol("wasm_bundle_compiles_repo_self_model_cleanly")
    ]
}
