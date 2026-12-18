"""Layer 2 Naming Policy & Real Directory Layouts for AEL's Rust Crates & TypeScript Workbench.

Refines existing `impl.Bind.owns` territories with deterministic anti-sprawl rules,
vocabulary stem checks (auto-derived from `.ael/vocab.k` `Term.avoid`), and real
companion-file invariants (like `ael-ast` language adapters <-> tree-sitter query dirs,
and `workspace_data` `.ts` <-> colocated `.test.ts` Vitest specs).
"""
import ael
import ael.ref
import onto
import arch_packs.layout.anti_sprawl as hygiene
import arch_packs.layout.test_pairing as test_pair

# ============================================================================
# 1. Canonical Naming Policy (Auto-Derives Stems from `.ael/vocab.k` `avoid`)
# ============================================================================

onto.NamingPolicy("ael_canonical_naming") {
    stack = "rust"
    title = "AEL Canonical Vocabulary & Anti-Sprawl Naming Policy"
    statement = "Auto-derives forbidden stems from Term.avoid (ProjectContext, RepoSession, lockfile) and bans generic dumping-ground names."
    derive_from_avoid = True
    check_targets = ["filename", "dir", "type_decl", "func_decl"]
    forbid_stems = ["Util", "Utils", "Helper", "Helpers", "Misc", "CommonStuff"]
    case_rules = {
        filename = "snake_case"
        type_decl = "PascalCase"
    }
}

onto.NamingPolicy("ael_workbench_ts_naming") {
    stack = "typescript"
    title = "Workbench TypeScript Naming Policy"
    statement = "Enforces canonical AEL report terminology across Workbench modules and blocks generic helper dumping grounds."
    derive_from_avoid = True
    check_targets = ["filename", "dir", "type_decl", "func_decl"]
    scope = [ref.component("workbench")]
    forbid_stems = ["Util", "Utils", "Helper", "Misc"]
}

# ============================================================================
# 2. Rust Crate Layouts (Refining `impl.Bind.owns` in `.ael/system.k`)
# ============================================================================

onto.Layout(ref.component("ael_model")) {
    naming_policy = "ael_canonical_naming"
    strict_tree = True
    forbid_paths = ["**/utils/**", "**/helpers/**", "**/misc/**"]
    public_entrypoints = ["crates/ael-model/src/lib.rs"]
    slots = [
        onto.Slot {
            id = "model_entities"
            archetypes = [onto.arch_ref("data_class")]
            path_template = "crates/ael-model/src/entity/{name:snake}.rs"
            vocabulary = "compound"
        }
        onto.Slot {
            id = "model_rules"
            archetypes = [onto.arch_ref("pipe_filter")]
            path_template = "crates/ael-model/src/rules/{name:snake}.rs"
            vocabulary = "open"
        }
        onto.Slot {
            id = "model_views"
            archetypes = [onto.arch_ref("wire_format")]
            path_template = "crates/ael-model/src/views/{name:snake}.rs"
            vocabulary = "compound"
        }
        onto.Slot {
            id = "model_core_modules"
            path_template = "crates/ael-model/src/{name:snake}.rs"
            vocabulary = "open"
        }
        onto.Slot {
            id = "model_tests"
            path_template = "crates/ael-model/tests/{name:snake}.rs"
            vocabulary = "open"
        }
    ]
}

onto.Layout(ref.component("ael_ast")) {
    naming_policy = "ael_canonical_naming"
    forbid_paths = ["**/utils/**", "**/helpers/**", "**/misc/**"]
    public_entrypoints = ["crates/ael-ast/src/lib.rs"]
    slots = [
        # Real AEL invariant: every language adapter in `src/langs/{lang}.rs` pairs with `queries/{lang}/`!
        onto.Slot {
            id = "ast_language_adapter"
            archetypes = [onto.arch_ref("neutral_index_crate")]
            path_template = "crates/ael-ast/src/langs/{lang:snake}.rs"
            asset_globs = ["crates/ael-ast/queries/{lang:snake}/*.scm"]
            vocabulary = "open"
        }
        onto.Slot {
            id = "ast_core_modules"
            path_template = "crates/ael-ast/src/{name:snake}.rs"
            vocabulary = "open"
        }
    ]
}

onto.Layout(ref.component("ael_engine")) {
    naming_policy = "ael_canonical_naming"
    forbid_paths = ["**/utils/**", "**/helpers/**", "**/misc/**"]
    public_entrypoints = ["crates/ael-engine/src/lib.rs"]
    slots = [
        onto.Slot {
            id = "engine_subsystem_modules"
            archetypes = [onto.arch_ref("pipe_sink")]
            path_template = "crates/ael-engine/src/{subsystem}/{name:snake}.rs"
            vocabulary = "open"
        }
    ]
}

# ============================================================================
# 3. Workbench TypeScript Layouts (Colocated `.test.ts` Companion Discipline!)
# ============================================================================

onto.Layout(ref.component("workspace_data")) {
    follows = "test_colocated"
    naming_policy = "ael_workbench_ts_naming"
    forbid_paths = ["**/utils/**", "**/helpers/**", "**/misc/**"]
    slots = [
        onto.Slot {
            id = "workbench_data_adapters"
            archetypes = [onto.arch_ref("mvvm_viewmodel")]
            path_template = "ui/src/ael/{name:camel}.ts"
            companions = ["ui/src/ael/{name:camel}.test.ts"]
            vocabulary = "open"
        }
    ]
}

onto.Layout(ref.component("workbench")) {
    follows = "anti_sprawl"
    naming_policy = "ael_workbench_ts_naming"
    forbid_paths = ["**/utils/**", "**/helpers/**", "**/misc/**", "**/common/**"]
}
