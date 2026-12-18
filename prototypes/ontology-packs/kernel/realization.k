"""Layer 2: Template-Driven Code Realization (`Realization`, `Slot`).

Extends core AEL's `impl.Bind` (which anchors individual files/symbols one-by-one) with
pattern-level bindings scoped to real `ael.ComponentRef`s. Maps language-agnostic `Archetype`s
and `Trait`s to concrete repository path templates, AST symbol templates, annotations/tags,
and non-AST assets (SQL migrations, `.proto`, `.svelte`) for a specific language/stack.
"""
import ael

type Stack = "go" | "python" | "rust" | "typescript" | "java" | "csharp" | "generic"

schema Slot:
    """Filesystem + AST + asset matching template for realizing an `Archetype` in code."""
    path_template?: str # e.g. `"control-plane/internal/api/domain/{group:snake}.go"`
    symbol_templates?: [str] # e.g. `["{name:pascal}", "{name:pascal}DTO", "Store::*{name:pascal}*"]`
    asset_globs?: [str] # Non-AST companion assets (e.g. `"migrations/postgres/*.sql"`).
    require_annotations?: [str] # Required tags/decorators/derives (e.g. `"@dataclass"`, `"#[derive(Serialize)]"`).
    forbid_annotations?: [str] # Prohibited tags/decorators/derives (e.g. `"db:"`, `"@Entity"`, `"sqlalchemy"`).
    forbid_methods?: [str] # Prohibited method name globs (e.g. `"Update*"`, `"Delete*"` for append-only).
    forbid_imports?: [str] # Prohibited external package globs (e.g. `"database/sql"`, `"net/http"`, `"sqlalchemy"`).
    companion_test_template?: str # Optional paired test file template.

    check:
        path_template or (symbol_templates and len(symbol_templates) > 0) or (asset_globs and len(asset_globs) > 0) or (require_annotations and len(require_annotations) > 0) or (forbid_annotations and len(forbid_annotations) > 0) or (forbid_imports and len(forbid_imports) > 0), "Slot must specify at least one matching or constraint field"

schema Realization[slug: str]:
    """Binds an abstract `Archetype` (optionally scoped by `Trait` or `ael.ComponentRef`) to stack-specific code checks."""
    id: str = slug
    stack: Stack
    target_archetype: ArchetypeRef
    when_traits?: [TraitRef]
    in_component?: ael.ComponentRef # Core AEL Component whose `impl.Bind.owns` territory this Slot refines.
    slot: Slot
    statement?: str

    check:
        len(id) > 0, "Realization id must be non-empty"
