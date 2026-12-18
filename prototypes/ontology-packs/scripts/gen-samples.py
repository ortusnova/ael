#!/usr/bin/env python3
"""Generate 25 standalone architectural-pattern sample workspaces (+ 3 showcases)
under prototypes/ontology-packs/samples/<slug>/.ael/ so the Workbench Projects
Sidebar can browse every pattern live with System Map, Glossary, Domain ER,
Patterns/DI Matrix, Pipelines, Layouts, and .ael source views.
"""
import os
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SAMPLES_DIR = ROOT / "samples"
KERNEL_SRC = ROOT / "kernel"
PACKS_SRC = ROOT / "packs"
EXAMPLES_SRC = ROOT / "examples"


def write_sample(slug: str, pack_files: list[str], main_k: str, extra_packs: list[str] | None = None):
    ws_dir = SAMPLES_DIR / slug
    ael_dir = ws_dir / ".ael"
    vendor_kernel = ael_dir / ".vendor" / "kernel"
    vendor_packs = ael_dir / ".vendor" / "packs"

    if ws_dir.exists():
        shutil.rmtree(ws_dir)

    shutil.copytree(KERNEL_SRC, vendor_kernel)
    # Point vendored kernel at .gen/ael
    km = (vendor_kernel / "kcl.mod").read_text()
    (vendor_kernel / "kcl.mod").write_text(km.replace("../../../schema/ael", "../../.gen/ael"))

    vendor_packs.mkdir(parents=True, exist_ok=True)
    pm = (PACKS_SRC / "kcl.mod").read_text()
    (vendor_packs / "kcl.mod").write_text(pm.replace("../../../schema/ael", "../../.gen/ael"))

    for rel in pack_files:
        src = PACKS_SRC / rel
        dst = vendor_packs / rel
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)

    packs_toml = ", ".join(f'"{p}"' for p in (extra_packs or []))
    (ael_dir / "kcl.mod").write_text(
        f"""[package]
name = "sample_{slug.replace('-', '_')}"
edition = "v0.13.3"
version = "0.1.0"

[dependencies]
ael = {{ path = ".gen/ael" }}
packs = {{ path = ".gen/packs" }}
onto = {{ path = ".vendor/kernel" }}
arch_packs = {{ path = ".vendor/packs" }}

[ael]
packs = [{packs_toml}]
"""
    )
    (ael_dir / ".gitignore").write_text(".gen/\n")
    (ael_dir / "main.k").write_text(main_k.strip() + "\n")


SAMPLES: dict[str, tuple[list[str], str]] = {
    # ---------------- Axis 1: Structure (7) ----------------
    "layered-core": (
        ["structure/layered_core.k", "data/data_triad.k", "wiring/di_boundaries.k", "layout/anti_sprawl.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.structure.layered_core
import arch_packs.data.data_triad
import arch_packs.wiring.di_boundaries
import arch_packs.layout.anti_sprawl

ael.Decision("single_core_library") {
    title = "Single Invisible Core Library"
    statement = "All domain logic and persistence live once in billing_core; Web and CLI frontends are pure plumbing."
    rationale = "Prevents agents from duplicating validation or SQL queries across Web routes and CLI subcommands."
    governs = [ref.component("billing_core"), ref.component("web_frontend"), ref.component("cli_frontend")]
}

ael.Component("billing_core") {
    title = "Billing Core Library"
    statement = "Installable library owning invoices, approval services, and SQL data mappers."
}
ael.Component("billing_store") {
    parent = ref.component("billing_core")
    title = "Billing Data Mappers"
    statement = "Maps Invoice DataClasses to and from Postgres tables."
}
ael.Component("web_frontend") {
    title = "Billing Web Server"
    statement = "Thin HTTP/JSON controller plumbing calling DI-injected core services."
    uses = [ref.component("billing_core")]
}
ael.Component("cli_frontend") {
    title = "Billing Operator CLI"
    statement = "Thin terminal flag/stdout plumbing calling DI-injected core services."
    uses = [ref.component("billing_core")]
}

onto.Play(ref.component("billing_core")) {
    roles = [onto.arch_ref("invisible_core"), onto.arch_ref("core_service")]
    patterns = [onto.pat_ref("layered_core"), onto.pat_ref("di_boundaries")]
}
onto.Play(ref.component("billing_store")) { roles = [onto.arch_ref("data_mapper"), onto.arch_ref("disk_format")] }
onto.Play(ref.component("web_frontend"))  { roles = [onto.arch_ref("thin_frontend"), onto.arch_ref("frontend_controller")] }
onto.Play(ref.component("cli_frontend"))  { roles = [onto.arch_ref("thin_frontend"), onto.arch_ref("frontend_controller")] }

onto.Datum("invoice") {
    title = "Invoice"
    statement = "Payable customer billing document with line items and settlement status."
    avoid = ["bill_row", "charge_payload"]
    owner = ref.component("billing_core")
    patterns = [onto.pat_ref("canonical_triad")]
}
onto.Unit("invoice_service") {
    title = "Invoice Service"
    statement = "Single owner of invoice issuance, tax calculation, and voiding."
    in_component = ref.component("billing_core")
    roles = [onto.arch_ref("core_service")]
    traits = [onto.trait_ref("injectable")]
}
""",
    ),
    "hexagonal": (
        ["structure/hexagonal.k", "layout/hexagonal_tree.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.structure.hexagonal
import arch_packs.layout.hexagonal_tree

ael.Decision("ports_and_adapters") {
    title = "Hexagonal Ports & Adapters"
    statement = "Isolate order business rules behind Driving and Driven Ports with strictly inward adapter dependencies."
    rationale = "Keeps domain logic 100% testable without HTTP servers or Postgres."
    governs = [ref.component("order_hexagon"), ref.component("http_adapter"), ref.component("postgres_adapter")]
}

ael.Interface("place_order_port") {
    mechanism = "api"
    title = "PlaceOrder Driving Port"
    statement = "Inbound use-case interface exposed by the Order Hexagon."
}
ael.Interface("order_repo_port") {
    mechanism = "api"
    title = "OrderRepository Driven Port"
    statement = "Outbound persistence interface owned by the Order Hexagon."
}

ael.Component("order_hexagon") {
    title = "Order Domain Hexagon"
    statement = "Pure business logic implementing PlaceOrder and consuming OrderRepository."
    implements = [ref.interface("place_order_port")]
    consumes = [ref.interface("order_repo_port")]
}
ael.Component("http_adapter") {
    title = "HTTP Driving Adapter"
    statement = "Decodes REST JSON requests and invokes PlaceOrder Driving Port."
    uses = [ref.component("order_hexagon")]
}
ael.Component("postgres_adapter") {
    title = "Postgres Driven Adapter"
    statement = "Implements OrderRepository Driven Port over PostgreSQL."
    implements = [ref.interface("order_repo_port")]
    uses = [ref.component("order_hexagon")]
}

onto.Play(ref.component("order_hexagon")) {
    roles = [onto.arch_ref("hexagon_core")]
    patterns = [onto.pat_ref("hexagonal")]
}
onto.Play(ref.interface("place_order_port")) { roles = [onto.arch_ref("driving_port")] }
onto.Play(ref.interface("order_repo_port"))  { roles = [onto.arch_ref("driven_port")] }
onto.Play(ref.component("http_adapter"))     { roles = [onto.arch_ref("driving_adapter")] }
onto.Play(ref.component("postgres_adapter")) { roles = [onto.arch_ref("driven_adapter")] }

onto.Datum("order") {
    title = "Order"
    statement = "Customer purchase aggregate validated by the Order Hexagon."
    avoid = ["cart_row", "http_order"]
    owner = ref.component("order_hexagon")
}
""",
    ),
    "clean-onion": (
        ["structure/clean_onion.k", "layout/package_by_layer.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.structure.clean_onion
import arch_packs.layout.package_by_layer

ael.Decision("concentric_dependency_rule") {
    title = "Strict Inward Dependency Rule"
    statement = "Dependencies point strictly inward: Frameworks -> Interface Adapters -> Use Cases -> Entities."
    rationale = "Protects long-lived domain entities from framework churn."
    governs = [ref.component("entities"), ref.component("use_cases"), ref.component("interface_adapters"), ref.component("frameworks")]
}

ael.Component("entities") {
    title = "Domain Entities Ring"
    statement = "Innermost ring containing pure ledger entries and account balance invariants."
}
ael.Component("use_cases") {
    title = "Use Cases Ring"
    statement = "Application interactors orchestrating transfers across entities."
    uses = [ref.component("entities")]
}
ael.Component("interface_adapters") {
    title = "Interface Adapters Ring"
    statement = "Controllers, presenters, and SQL gateways translating wire and disk formats."
    uses = [ref.component("use_cases"), ref.component("entities")]
}
ael.Component("frameworks") {
    title = "Frameworks & Drivers Ring"
    statement = "Outermost HTTP router, database driver pool, and bootstrap wiring."
    uses = [ref.component("interface_adapters"), ref.component("use_cases")]
}

onto.Play(ref.component("entities"))           { roles = [onto.arch_ref("ring_entities")], patterns = [onto.pat_ref("clean_onion")] }
onto.Play(ref.component("use_cases"))          { roles = [onto.arch_ref("ring_use_cases")] }
onto.Play(ref.component("interface_adapters")) { roles = [onto.arch_ref("ring_interface_adapters")] }
onto.Play(ref.component("frameworks"))         { roles = [onto.arch_ref("ring_frameworks")] }

onto.Datum("ledger_entry") {
    title = "Ledger Entry"
    statement = "Balanced double-entry accounting posting."
    avoid = ["sql_journal_row"]
    owner = ref.component("entities")
}
""",
    ),
    "vertical-slice": (
        ["structure/vertical_slice.k", "layout/package_by_feature.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.structure.vertical_slice
import arch_packs.layout.package_by_feature

ael.Decision("feature_slices_over_layers") {
    title = "Vertical Slices Over Horizontal Layers"
    statement = "Organize every request end-to-end inside an isolated feature slice with zero cross-slice imports."
    rationale = "Minimizes coupling between features so changing one request never ripples into sibling features."
    governs = [ref.component("slice_create_ticket"), ref.component("slice_close_ticket")]
}

ael.Component("slice_create_ticket") {
    title = "CreateTicket Slice"
    statement = "Self-contained feature slice validating and persisting new support tickets."
}
ael.Component("slice_close_ticket") {
    title = "CloseTicket Slice"
    statement = "Self-contained feature slice validating resolution notes and closing a ticket."
}

onto.Play(ref.component("slice_create_ticket")) {
    roles = [onto.arch_ref("feature_slice")]
    patterns = [onto.pat_ref("vertical_slice")]
}
onto.Play(ref.component("slice_close_ticket")) {
    roles = [onto.arch_ref("feature_slice")]
    patterns = [onto.pat_ref("vertical_slice")]
}

onto.Signal("create_ticket_cmd") {
    title = "CreateTicketCommand"
    statement = "Typed input payload for opening a new support ticket."
    owner = ref.component("slice_create_ticket")
    roles = [onto.arch_ref("slice_request")]
}
onto.Unit("create_ticket_validator") {
    title = "CreateTicketValidator"
    statement = "Validates subject length and priority before persistence."
    in_component = ref.component("slice_create_ticket")
    roles = [onto.arch_ref("slice_validator")]
}
onto.Unit("create_ticket_handler") {
    title = "CreateTicketHandler"
    statement = "Handles validated CreateTicketCommand end-to-end."
    in_component = ref.component("slice_create_ticket")
    roles = [onto.arch_ref("slice_handler")]
}
""",
    ),
    "functional-core": (
        ["structure/functional_core.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.structure.functional_core

ael.Component("pricing_core") {
    title = "Pure Pricing Functional Core"
    statement = "Deterministic discount, tax, and subtotal functions over immutable values with zero IO or clocks."
}
ael.Component("checkout_shell") {
    title = "Checkout Imperative Shell"
    statement = "Loads cart and tax tables from DB, calls pricing_core, and commits returned EffectPlans."
    uses = [ref.component("pricing_core")]
}

ael.Flow("checkout_calculation") {
    mode = "pipeline"
    title = "Checkout Value-In / Effect-Plan-Out"
    statement = "Shell reads DB state, calls pure pricing_core transition, and commits effects."
    steps = [
        ael.Step(ref.component("checkout_shell")) { action = "Load cart, timestamp, and tax rates as plain values." }
        ael.Step(ref.component("pricing_core"))   { action = "Compute immutable Receipt and EffectPlan purely." }
        ael.Step(ref.component("checkout_shell")) { action = "Persist receipt and enqueue payment capture effect." }
    ]
}

onto.Play(ref.component("pricing_core"))   { roles = [onto.arch_ref("functional_core")], patterns = [onto.pat_ref("functional_core")] }
onto.Play(ref.component("checkout_shell")) { roles = [onto.arch_ref("imperative_shell")] }
onto.BindPipeline(ref.flow("checkout_calculation")) {
    follows = onto.pipe_ref("fcis_value_flow")
    bindings = { shell = ref.component("checkout_shell"), core = ref.component("pricing_core"), effects = onto.signal_ref("charge_effect") }
}
onto.Signal("charge_effect") {
    title = "CapturePaymentEffect"
    statement = "Pure data description instructing the imperative shell to charge a card."
    owner = ref.component("pricing_core")
    roles = [onto.arch_ref("effect_plan")]
}
""",
    ),
    "modular-monolith": (
        ["structure/modular_monolith.k", "layout/modular_tree.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.structure.modular_monolith
import arch_packs.layout.modular_tree

ael.Interface("catalog_api") {
    mechanism = "api"
    title = "Catalog Public API"
    statement = "Narrow exported surface for querying SKU prices and availability."
}
ael.Component("catalog_module") {
    title = "Catalog Business Module"
    statement = "Owns product catalog tables and exposes catalog_api."
    implements = [ref.interface("catalog_api")]
}
ael.Component("catalog_internal") {
    parent = ref.component("catalog_module")
    visibility = "internal"
    title = "Catalog Private Internals"
    statement = "Encapsulated SQL queries and indexing logic private to Catalog."
}
ael.Component("checkout_module") {
    title = "Checkout Business Module"
    statement = "Coordinates carts and orders, consuming Catalog strictly through catalog_api."
    consumes = [ref.interface("catalog_api")]
    uses = [ref.component("catalog_module")]
}
ael.Component("checkout_internal") {
    parent = ref.component("checkout_module")
    visibility = "internal"
    title = "Checkout Private Internals"
    statement = "Encapsulated checkout state machine and tables."
}

onto.Play(ref.component("catalog_module"))    { roles = [onto.arch_ref("business_module")], patterns = [onto.pat_ref("modular_monolith")] }
onto.Play(ref.component("catalog_internal"))  { roles = [onto.arch_ref("module_internal")] }
onto.Play(ref.interface("catalog_api"))       { roles = [onto.arch_ref("module_api")] }
onto.Play(ref.component("checkout_module"))   { roles = [onto.arch_ref("business_module")], patterns = [onto.pat_ref("modular_monolith")] }
onto.Play(ref.component("checkout_internal")) { roles = [onto.arch_ref("module_internal")] }
""",
    ),
    "microkernel": (
        ["structure/microkernel.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.structure.microkernel

ael.Interface("linter_extension_point") {
    mechanism = "plugin"
    title = "Linter Rule Extension Point"
    statement = "Versioned plugin ABI for contributing custom language checks."
}
ael.Component("linter_kernel") {
    title = "Linter Microkernel Core"
    statement = "Minimal AST walker and Plugin Registry executing registered rule plugins."
    implements = [ref.interface("linter_extension_point")]
}
ael.Component("plugin_security") {
    title = "Security Rules Plugin"
    statement = "Independent plugin checking taint and secret-leak rules via Extension Point."
    uses = [ref.component("linter_kernel")]
}
ael.Component("plugin_style") {
    title = "Style & Naming Plugin"
    statement = "Independent plugin enforcing team naming conventions via Extension Point."
    uses = [ref.component("linter_kernel")]
}

onto.Play(ref.component("linter_kernel"))         { roles = [onto.arch_ref("microkernel_core")], patterns = [onto.pat_ref("microkernel")] }
onto.Play(ref.interface("linter_extension_point")) { roles = [onto.arch_ref("extension_point")] }
onto.Play(ref.component("plugin_security"))       { roles = [onto.arch_ref("plugin_module")] }
onto.Play(ref.component("plugin_style"))          { roles = [onto.arch_ref("plugin_module")] }
""",
    ),
    # ---------------- Axis 2: Data & Persistence (5) ----------------
    "data-triad": (
        ["data/data_triad.k", "layout/package_by_layer.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.data.data_triad
import arch_packs.layout.package_by_layer

ael.Component("domain_pkg") {
    title = "Domain Memory Layer"
    statement = "Pure runtime DataClasses with zero JSON or SQL tags."
}
ael.Component("http_wire_pkg") {
    title = "HTTP Wire Serde Layer"
    statement = "JSON request/response DTOs converting strictly with domain_pkg."
    uses = [ref.component("domain_pkg")]
}
ael.Component("sql_store_pkg") {
    title = "SQL Disk & DataMapper Layer"
    statement = "Postgres migrations, row structs, and DataMapper repositories bridging to domain_pkg."
    uses = [ref.component("domain_pkg")]
}

onto.Play(ref.component("domain_pkg"))    { roles = [onto.arch_ref("data_class")], patterns = [onto.pat_ref("canonical_triad")] }
onto.Play(ref.component("http_wire_pkg")) { roles = [onto.arch_ref("wire_format")] }
onto.Play(ref.component("sql_store_pkg")) { roles = [onto.arch_ref("disk_format"), onto.arch_ref("data_mapper")] }

onto.Datum("account") {
    title = "Account"
    statement = "Customer account with full memory/wire/disk separation."
    avoid = ["account_row", "acct_payload"]
    owner = ref.component("domain_pkg")
    patterns = [onto.pat_ref("canonical_triad")]
}
onto.Datum("audit_entry") {
    title = "Audit Entry"
    statement = "Immutable security audit record forbidding Update and Delete methods."
    avoid = ["mutable_log"]
    owner = ref.component("domain_pkg")
    patterns = [onto.pat_ref("canonical_triad")]
    traits = [onto.trait_ref("append_only")]
}
onto.Datum("session_claims") {
    title = "Session Claims"
    statement = "Ephemeral JWT claims (memory + wire only; zero DB table)."
    owner = ref.component("domain_pkg")
    traits = [onto.trait_ref("has_data_class"), onto.trait_ref("has_wire_format")]
}
""",
    ),
    "ddd-tactical": (
        ["data/ddd_tactical.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.data.ddd_tactical

ael.Component("commerce_context") {
    title = "E-Commerce Bounded Context"
    statement = "Ubiquitous language boundary owning Customer and Order aggregates."
}
onto.Play(ref.component("commerce_context")) {
    roles = [onto.arch_ref("bounded_context")]
    patterns = [onto.pat_ref("ddd_tactical")]
}

onto.Datum("customer") {
    title = "Customer"
    statement = "Aggregate Root representing a buyer, referenced by other aggregates strictly via CustomerId."
    avoid = ["user_row", "client_dto"]
    owner = ref.component("commerce_context")
    roles = [onto.arch_ref("aggregate_root")]
}
onto.Datum("order") {
    title = "Order"
    statement = "Aggregate Root enforcing line-item totals and referencing Customer by CustomerId only."
    owner = ref.component("commerce_context")
    roles = [onto.arch_ref("aggregate_root")]
    relates = [
        onto.Relation { verb = "placed_by", target = onto.datum_ref("customer"), cardinality = "1", via = "CustomerId" }
        onto.Relation { verb = "contains", target = onto.datum_ref("money"), cardinality = "1..*" }
    ]
}
onto.Datum("money") {
    title = "Money"
    statement = "Immutable Value Object pairing minor-unit amount with ISO currency code."
    avoid = ["float_price"]
    owner = ref.component("commerce_context")
    roles = [onto.arch_ref("value_object")]
}
onto.Signal("order_confirmed") {
    title = "OrderConfirmed"
    statement = "Immutable Domain Event emitted by the Order Aggregate Root upon confirmation."
    owner = ref.component("commerce_context")
    roles = [onto.arch_ref("domain_event")]
    payload = onto.datum_ref("order")
}
""",
    ),
    "active-record": (
        ["data/active_record.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.data.active_record

ael.Component("models") {
    title = "Active Record Models"
    statement = "Table-backed models wrapping DB rows and single-record domain validations directly."
}
ael.Component("workflows") {
    title = "Multi-Model Workflows"
    statement = "Form and workflow objects coordinating multi-table updates without model callback spaghetti."
    uses = [ref.component("models")]
}
ael.Component("web_controllers") {
    title = "Thin Web Controllers"
    statement = "HTTP routes delegating to models and workflows with zero inline raw SQL."
    uses = [ref.component("models"), ref.component("workflows")]
}

onto.Play(ref.component("models"))          { roles = [onto.arch_ref("active_record_model")], patterns = [onto.pat_ref("active_record")] }
onto.Play(ref.component("workflows"))       { roles = [onto.arch_ref("ar_workflow")] }
onto.Play(ref.component("web_controllers")) { roles = [onto.arch_ref("ar_controller")] }

onto.Datum("blog_post") {
    title = "Post"
    statement = "Active Record blog post wrapping the `posts` table with slug validation."
    owner = ref.component("models")
    roles = [onto.arch_ref("active_record_model")]
}
""",
    ),
    "cqrs": (
        ["data/cqrs.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.data.cqrs

ael.Component("write_side") {
    title = "Command Write Side"
    statement = "Normalized Write Model and Command Handlers enforcing strict booking invariants."
}
ael.Component("read_projector") {
    title = "Read Model Projector"
    statement = "Idempotent event consumer maintaining denormalized search and calendar projections."
    uses = [ref.component("read_side")]
}
ael.Component("read_side") {
    title = "Query Read Side"
    statement = "Side-effect-free Query Handlers serving denormalized Read Models at low latency."
}

ael.Flow("booking_cqrs_flow") {
    mode = "pipeline"
    title = "Booking Write -> Project -> Read"
    statement = "Commands mutate Write Model, Projector updates Read Model, Queries serve Read Model."
    steps = [
        ael.Step(ref.component("write_side"))     { action = "Validate ReserveRoomCommand and commit Write Model." }
        ael.Step(ref.component("read_projector")) { action = "Project RoomReserved into availability Read Model." }
        ael.Step(ref.component("read_side"))      { action = "Serve SearchAvailabilityQuery from Read Model." }
    ]
}

onto.Play(ref.component("write_side"))     { roles = [onto.arch_ref("command_handler"), onto.arch_ref("write_model")], patterns = [onto.pat_ref("cqrs")] }
onto.Play(ref.component("read_projector")) { roles = [onto.arch_ref("projector")] }
onto.Play(ref.component("read_side"))      { roles = [onto.arch_ref("query_handler"), onto.arch_ref("read_model")] }
onto.BindPipeline(ref.flow("booking_cqrs_flow")) {
    follows = onto.pipe_ref("cqrs_write_to_read_projection")
    bindings = { cmd_handler = ref.component("write_side"), projector = ref.component("read_projector"), qry_handler = ref.component("read_side") }
}
""",
    ),
    "event-sourcing": (
        ["data/event_sourcing.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.data.event_sourcing

ael.Component("wallet_decider") {
    title = "Wallet Pure Decider"
    statement = "Pure `evolve(state, event)` and `decide(state, cmd)` functions with zero IO."
}
ael.Component("event_log_store") {
    title = "Append-Only Event Store"
    statement = "Durable stream log enforcing optimistic concurrency on expected stream version."
}

ael.Flow("wallet_command_flow") {
    mode = "pipeline"
    title = "Wallet Rehydrate -> Decide -> Optimistic Append"
    statement = "Folds past stream events, computes new events purely, and appends atomically."
    steps = [
        ael.Step(ref.component("wallet_decider"))  { action = "Fold past events via evolve() and decide() new MoneyDeposited/Withdrawn events." }
        ael.Step(ref.component("event_log_store")) { action = "Append new events iff stream version == expected_version." }
    ]
}

onto.Play(ref.component("wallet_decider"))  { roles = [onto.arch_ref("decider")], patterns = [onto.pat_ref("event_sourcing")] }
onto.Play(ref.component("event_log_store")) { roles = [onto.arch_ref("event_store")] }
onto.BindPipeline(ref.flow("wallet_command_flow")) {
    follows = onto.pipe_ref("event_sourcing_decide_append_project")
    bindings = { store = ref.component("event_log_store"), decider = ref.component("wallet_decider"), event = onto.signal_ref("money_debited") }
}
onto.Signal("money_debited") {
    title = "MoneyDebited"
    statement = "Immutable fact appended whenever a withdrawal succeeds."
    owner = ref.component("wallet_decider")
    roles = [onto.arch_ref("es_event")]
}
""",
    ),
    # ---------------- Axis 3: Wiring (1) ----------------
    "di-boundaries": (
        ["wiring/di_boundaries.k", "structure/layered_core.k", "data/data_triad.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.wiring.di_boundaries
import arch_packs.structure.layered_core
import arch_packs.data.data_triad

ael.Component("bootstrap_main") {
    title = "Composition Root (cmd/server)"
    statement = "Single executable bootstrap constructing concrete repositories, services, and HTTP servers."
    uses = [ref.component("app_services"), ref.component("pg_repositories"), ref.component("http_handlers")]
}
ael.Component("app_services") {
    title = "DI-Injectable Services"
    statement = "Business logic services accepting repository interfaces via constructor injection."
}
ael.Component("pg_repositories") {
    title = "DI-Injectable Postgres Mappers"
    statement = "Concrete Data Mappers instantiated exclusively by bootstrap_main."
}
ael.Component("http_handlers") {
    title = "HTTP Controllers"
    statement = "Accepts Core Services via DI; forbidden from constructing concretes or injecting mappers."
    uses = [ref.component("app_services")]
}

onto.Play(ref.component("bootstrap_main"))  { roles = [onto.arch_ref("composition_root")], patterns = [onto.pat_ref("di_boundaries")] }
onto.Play(ref.component("app_services"))    { roles = [onto.arch_ref("core_service")], traits = [onto.trait_ref("injectable")] }
onto.Play(ref.component("pg_repositories")) { roles = [onto.arch_ref("data_mapper")], traits = [onto.trait_ref("injectable")] }
onto.Play(ref.component("http_handlers"))   { roles = [onto.arch_ref("frontend_controller")] }
""",
    ),
    # ---------------- Axis 4: Flow & Messaging (7) ----------------
    "transactional-outbox": (
        ["flow/transactional_outbox.k", "structure/layered_core.k", "data/data_triad.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.flow.transactional_outbox
import arch_packs.structure.layered_core
import arch_packs.data.data_triad

ael.Component("orders_service") {
    title = "Orders Service"
    statement = "Writes Order and Outbox row in one DB transaction; forbidden from injecting NATS broker."
    uses = [ref.component("outbox_store")]
}
ael.Component("outbox_store") {
    title = "Outbox Writer & SQL Table"
    statement = "Persists outbox_events rows inside the caller's active UnitOfWork transaction."
}
ael.Component("relay_worker") {
    title = "Outbox Relay Worker"
    statement = "Exclusive publisher polling unpublished outbox rows and forwarding to NATS."
    uses = [ref.component("outbox_store"), ref.component("nats_broker")]
}
ael.Component("nats_broker") {
    external = True
    title = "NATS JetStream Broker"
    statement = "External event broker delivering published domain events at-least-once."
}

ael.Flow("order_outbox_delivery") {
    mode = "pipeline"
    title = "Order Atomic Commit -> Outbox Relay -> NATS"
    statement = "Guarantees zero dual-write loss between Postgres commit and NATS publication."
    steps = [
        ael.Step(ref.component("orders_service")) { action = "Commit order row and outbox_events row in one transaction." }
        ael.Step(ref.component("relay_worker"))   { action = "Publish unpublished rows to NATS with idempotency key and mark published_at." }
    ]
}

onto.Play(ref.component("orders_service")) { roles = [onto.arch_ref("core_service")], patterns = [onto.pat_ref("transactional_outbox")] }
onto.Play(ref.component("outbox_store"))   { roles = [onto.arch_ref("outbox_writer")] }
onto.Play(ref.component("relay_worker"))   { roles = [onto.arch_ref("outbox_relay")] }
onto.Play(ref.component("nats_broker"))    { roles = [onto.arch_ref("event_broker")] }
onto.BindPipeline(ref.flow("order_outbox_delivery")) {
    follows = onto.pipe_ref("transactional_outbox_flow")
    bindings = { producer = ref.component("orders_service"), writer = ref.component("outbox_store"), relay = ref.component("relay_worker"), broker = ref.component("nats_broker") }
}
onto.Signal("order_placed_outbox") {
    title = "OrderPlaced Envelope"
    statement = "Durable outbox payload with aggregate ID and idempotency key."
    owner = ref.component("orders_service")
    roles = [onto.arch_ref("outbox_event")]
}
""",
    ),
    "idempotent-inbox": (
        ["flow/idempotent_inbox.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.flow.idempotent_inbox

ael.Component("inventory_consumer") {
    title = "Inventory Event Consumer"
    statement = "Consumes at-least-once PaymentCharged events and reserves stock exactly once."
    uses = [ref.component("processed_inbox")]
}
ael.Component("processed_inbox") {
    title = "Processed-Messages Inbox Table"
    statement = "Records message_id in the same local transaction as stock reservation."
}

ael.Flow("reserve_stock_idempotently") {
    mode = "pipeline"
    title = "Idempotent Stock Reservation"
    statement = "Deduplicates redelivered PaymentCharged messages atomically before mutating inventory."
    steps = [
        ael.Step(ref.component("processed_inbox"))    { action = "INSERT message_id ON CONFLICT DO NOTHING in same tx." }
        ael.Step(ref.component("inventory_consumer")) { action = "Apply reservation if new, then ack broker." }
    ]
}

onto.Play(ref.component("inventory_consumer")) { roles = [onto.arch_ref("inbox_consumer")], patterns = [onto.pat_ref("idempotent_inbox")] }
onto.Play(ref.component("processed_inbox"))    { roles = [onto.arch_ref("inbox_store")] }
onto.BindPipeline(ref.flow("reserve_stock_idempotently")) {
    follows = onto.pipe_ref("idempotent_inbox_flow")
    bindings = { consumer = ref.component("inventory_consumer"), inbox = ref.component("processed_inbox") }
}
""",
    ),
    "saga": (
        ["flow/saga.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.flow.saga

ael.Component("checkout_saga") {
    title = "Checkout Saga Orchestrator"
    statement = "Durable state machine driving ReserveInventory -> ChargeCard -> ShipOrder and compensations."
    uses = [ref.component("inventory_step"), ref.component("payment_step")]
}
ael.Component("inventory_step") {
    title = "Inventory Step & Release Compensation"
    statement = "Local stock reservation step paired with idempotent ReleaseStock compensation."
}
ael.Component("payment_step") {
    title = "Payment Step & Refund Compensation"
    statement = "Local card capture step paired with idempotent RefundPayment compensation."
}

ael.Flow("checkout_distributed_saga") {
    mode = "pipeline"
    title = "Checkout Forward & Compensation Saga"
    statement = "Executes local service transactions and compensates prior steps in reverse order on failure."
    steps = [
        ael.Step(ref.component("inventory_step")) { action = "Reserve stock locally (compensation: ReleaseStock)." }
        ael.Step(ref.component("payment_step"))   { action = "Charge card locally (compensation: RefundPayment)." }
    ]
}

onto.Play(ref.component("checkout_saga"))  { roles = [onto.arch_ref("saga_orchestrator")], patterns = [onto.pat_ref("saga")] }
onto.Play(ref.component("inventory_step")) { roles = [onto.arch_ref("saga_step"), onto.arch_ref("compensation_action")] }
onto.Play(ref.component("payment_step"))   { roles = [onto.arch_ref("saga_step"), onto.arch_ref("compensation_action")] }
onto.BindPipeline(ref.flow("checkout_distributed_saga")) {
    follows = onto.pipe_ref("saga_forward_and_compensate")
    bindings = { orchestrator = ref.component("checkout_saga"), step = ref.component("inventory_step"), compensator = ref.component("payment_step"), log = onto.datum_ref("saga_execution_log") }
}
onto.Datum("saga_execution_log") {
    title = "Saga Execution Log"
    statement = "Durable step progress and compensation state table for crash recovery."
    owner = ref.component("checkout_saga")
    roles = [onto.arch_ref("saga_log")]
}
""",
    ),
    "pipes-and-filters": (
        ["flow/pipes_and_filters.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.flow.pipes_and_filters

ael.Component("log_source") {
    title = "Telemetry Stream Source"
    statement = "Ingests raw OTLP batches and emits typed EventRecord pipe frames."
}
ael.Component("pii_redactor_filter") {
    title = "PII Redaction Filter"
    statement = "Stateless filter scrubbing emails and tokens from EventRecord frames."
}
ael.Component("sampler_filter") {
    title = "Tail Sampler Filter"
    statement = "Stateless filter keeping error traces and sampling healthy traffic."
}
ael.Component("parquet_sink") {
    title = "Parquet Object-Store Sink"
    statement = "Terminal sink flushing filtered EventRecord batches to Parquet."
}

ael.Flow("telemetry_etl_pipeline") {
    mode = "pipeline"
    title = "OTLP Ingest -> Redact -> Sample -> Parquet"
    statement = "Unidirectional chain of stateless filters connected solely by typed EventRecord pipes."
    steps = [
        ael.Step(ref.component("log_source"))          { action = "Parse OTLP frames into EventRecord pipe." }
        ael.Step(ref.component("pii_redactor_filter")) { action = "Redact secrets and PII statelessly." }
        ael.Step(ref.component("sampler_filter"))      { action = "Filter traces by tail-sampling policy." }
        ael.Step(ref.component("parquet_sink"))        { action = "Write Parquet chunks to object storage." }
    ]
}

onto.Play(ref.component("log_source"))          { roles = [onto.arch_ref("pipe_source")], patterns = [onto.pat_ref("pipes_and_filters")] }
onto.Play(ref.component("pii_redactor_filter")) { roles = [onto.arch_ref("pipe_filter")] }
onto.Play(ref.component("sampler_filter"))      { roles = [onto.arch_ref("pipe_filter")] }
onto.Play(ref.component("parquet_sink"))        { roles = [onto.arch_ref("pipe_sink")] }
onto.BindPipeline(ref.flow("telemetry_etl_pipeline")) {
    follows = onto.pipe_ref("pipes_and_filters_chain")
    bindings = { source = ref.component("log_source"), stage_filter = ref.component("pii_redactor_filter"), pipe = onto.datum_ref("event_record"), sink = ref.component("parquet_sink") }
}
onto.Datum("event_record") {
    title = "EventRecord Pipe Schema"
    statement = "Immutable typed telemetry frame shared across pipeline filters."
    owner = ref.component("log_source")
    roles = [onto.arch_ref("pipe_channel")]
}
""",
    ),
    "eip-messaging": (
        ["flow/eip_messaging.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.flow.eip_messaging

ael.Interface("orders_channel") {
    mechanism = "stream"
    title = "Orders Message Channel"
    statement = "Durable work queue transporting normalized order messages."
}
ael.Interface("orders_dlq") {
    mechanism = "stream"
    title = "Orders Dead Letter Channel"
    statement = "Quarantine queue capturing poison-pill messages after retry exhaustion."
}
ael.Component("region_router") {
    title = "Region Content-Based Router"
    statement = "Routes incoming orders to EU, US, or APAC channels based on region header."
    consumes = [ref.interface("orders_channel")]
}
ael.Component("sap_translator") {
    title = "SAP IDoc Message Translator"
    statement = "Converts legacy SAP IDoc payloads into the Canonical Data Model."
}

onto.Play(ref.interface("orders_channel")) { roles = [onto.arch_ref("message_channel")], patterns = [onto.pat_ref("eip_messaging")] }
onto.Play(ref.interface("orders_dlq"))     { roles = [onto.arch_ref("dead_letter_channel")] }
onto.Play(ref.component("region_router"))  { roles = [onto.arch_ref("message_router")] }
onto.Play(ref.component("sap_translator")) { roles = [onto.arch_ref("message_translator")] }
onto.Signal("attachment_claim_check") {
    title = "Attachment Claim Check"
    statement = "Object-storage URI ticket replacing inline 20MB PDF invoice blobs."
    owner = ref.component("sap_translator")
    roles = [onto.arch_ref("claim_check")]
}
""",
    ),
    "anti-corruption-layer": (
        ["flow/anti_corruption_layer.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.flow.anti_corruption_layer

ael.Component("legacy_erp_client") {
    external = True
    title = "Legacy ERP Schema (DOC_HDR)"
    statement = "Cryptic upstream ERP DTOs whose naming must never leak into modern domain code."
}
ael.Component("erp_acl") {
    title = "ERP Anti-Corruption Layer"
    statement = "Exclusive boundary translator mapping DOC_HDR <-> clean Shipment domain objects."
    uses = [ref.component("legacy_erp_client"), ref.component("shipping_domain")]
}
ael.Component("shipping_domain") {
    title = "Modern Shipping Domain"
    statement = "Clean domain services speaking ubiquitous shipping vocabulary with zero ERP coupling."
}

onto.Play(ref.component("legacy_erp_client")) { roles = [onto.arch_ref("external_upstream")], patterns = [onto.pat_ref("anti_corruption_layer")] }
onto.Play(ref.component("erp_acl"))           { roles = [onto.arch_ref("acl_translator")] }
onto.Datum("shipment") {
    title = "Shipment"
    statement = "Clean internal shipment domain object insulated from legacy ERP DOC_HDR rows."
    avoid = ["doc_hdr", "erp_record"]
    owner = ref.component("shipping_domain")
}
""",
    ),
    "strangler-fig": (
        ["flow/strangler_fig.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.flow.strangler_fig

ael.Component("edge_strangler_proxy") {
    title = "Strangler Routing Facade"
    statement = "Reversibly routes `/api/shipping/*` to the new service and all other routes to the legacy monolith."
    uses = [ref.component("legacy_monolith"), ref.component("shipping_service")]
}
ael.Component("legacy_monolith") {
    title = "Legacy Monolith Host"
    statement = "Existing monolith being retired one capability path at a time."
}
ael.Component("shipping_service") {
    title = "New Shipping Replacement Service"
    statement = "Independently structured replacement service with zero imports from legacy_monolith."
}

onto.Play(ref.component("edge_strangler_proxy")) { roles = [onto.arch_ref("strangler_facade")], patterns = [onto.pat_ref("strangler_fig")] }
onto.Play(ref.component("legacy_monolith"))      { roles = [onto.arch_ref("legacy_system")] }
onto.Play(ref.component("shipping_service"))     { roles = [onto.arch_ref("replacement_service")] }
""",
    ),
    # ---------------- Axis 5: Client, UI & Runtime (5) ----------------
    "mvu-udf": (
        ["client_runtime/mvu_udf.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.client_runtime.mvu_udf

ael.Component("ui_view") {
    title = "Declarative Pure View"
    statement = "Renders immutable ScreenModel and dispatches UserMsg intents with zero direct IO."
}
ael.Component("ui_update") {
    title = "Pure Update Reducer"
    statement = "Deterministic `(Model, Msg) -> (Model', Effect?)` transition function."
}
ael.Component("effect_runtime") {
    title = "Async Effect Runner"
    statement = "Executes HTTP/timer Effects outside Update and feeds result Messages back."
    uses = [ref.component("ui_update")]
}

ael.Flow("mvu_ui_cycle") {
    mode = "loop"
    title = "View -> Msg -> Update -> Effect Loop"
    statement = "Strict unidirectional UI state loop keeping Update pure and Effects isolated."
    steps = [
        ael.Step(ref.component("ui_view"))        { action = "Render Model and emit UserMsg on interaction." }
        ael.Step(ref.component("ui_update"))      { action = "Compute next immutable Model and Effect plan purely." }
        ael.Step(ref.component("effect_runtime")) { action = "Run async Effect and dispatch response Msg." }
    ]
}

onto.Play(ref.component("ui_view"))        { roles = [onto.arch_ref("mvu_view")], patterns = [onto.pat_ref("mvu_udf")] }
onto.Play(ref.component("ui_update"))      { roles = [onto.arch_ref("mvu_update")] }
onto.Play(ref.component("effect_runtime")) { roles = [onto.arch_ref("mvu_effect_runner")] }
onto.BindPipeline(ref.flow("mvu_ui_cycle")) {
    follows = onto.pipe_ref("mvu_unidirectional_loop")
    bindings = { view = ref.component("ui_view"), update = ref.component("ui_update"), runner = ref.component("effect_runtime") }
}
onto.Datum("screen_model") {
    title = "ScreenModel"
    statement = "Single immutable source of truth for the screen."
    owner = ref.component("ui_update")
    roles = [onto.arch_ref("mvu_model")]
}
""",
    ),
    "mvvm": (
        ["client_runtime/mvvm.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.client_runtime.mvvm

ael.Component("client_domain_model") {
    title = "Client Domain Model"
    statement = "Domain state and API repository independent of UI formatting."
}
ael.Component("profile_viewmodel") {
    title = "Profile ViewModel"
    statement = "Headless observable presentation state and commands testable without UI widgets."
    uses = [ref.component("client_domain_model")]
}
ael.Component("profile_screen") {
    title = "Profile Declarative View"
    statement = "UI screen bound strictly to ProfileViewModel with zero direct model imports."
    uses = [ref.component("profile_viewmodel")]
}

onto.Play(ref.component("client_domain_model")) { roles = [onto.arch_ref("mvvm_model")], patterns = [onto.pat_ref("mvvm")] }
onto.Play(ref.component("profile_viewmodel"))   { roles = [onto.arch_ref("mvvm_viewmodel")] }
onto.Play(ref.component("profile_screen"))      { roles = [onto.arch_ref("mvvm_view")] }
""",
    ),
    "bff": (
        ["client_runtime/bff.k", "data/data_triad.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.client_runtime.bff
import arch_packs.data.data_triad

ael.Interface("core_commerce_api") {
    mechanism = "api"
    title = "Core Commerce Domain API"
    statement = "Authoritative downstream domain APIs consumed by client BFFs."
}
ael.Component("web_bff") {
    title = "Web Backend for Frontend"
    statement = "Aggregates core_commerce_api into desktop-web-tailored responses."
    consumes = [ref.interface("core_commerce_api")]
}
ael.Component("mobile_bff") {
    title = "Mobile Backend for Frontend"
    statement = "Aggregates core_commerce_api into compact mobile payloads with zero coupling to web_bff."
    consumes = [ref.interface("core_commerce_api")]
}

onto.Play(ref.interface("core_commerce_api")) { roles = [onto.arch_ref("downstream_api")] }
onto.Play(ref.component("web_bff"))           { roles = [onto.arch_ref("bff_surface")], patterns = [onto.pat_ref("bff")] }
onto.Play(ref.component("mobile_bff"))        { roles = [onto.arch_ref("bff_surface")], patterns = [onto.pat_ref("bff")] }
""",
    ),
    "ecs": (
        ["client_runtime/ecs.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.client_runtime.ecs

ael.Component("sim_components") {
    title = "Pure Data Components"
    statement = "Cache-friendly Position, Velocity, and Health structs with zero behavioral methods."
}
ael.Component("physics_system") {
    title = "Physics Integration System"
    statement = "Stateless system advancing Position from Velocity across matching entities."
    uses = [ref.component("sim_components")]
}
ael.Component("combat_system") {
    title = "Combat Damage System"
    statement = "Stateless system applying DamageEvents to Health without calling physics_system directly."
    uses = [ref.component("sim_components")]
}

onto.Play(ref.component("sim_components")) { roles = [onto.arch_ref("ecs_component")], patterns = [onto.pat_ref("ecs")] }
onto.Play(ref.component("physics_system")) { roles = [onto.arch_ref("ecs_system")] }
onto.Play(ref.component("combat_system"))  { roles = [onto.arch_ref("ecs_system")] }
onto.Datum("position") {
    title = "Position Component"
    statement = "Pure 2D/3D coordinates attached to a simulated Entity ID."
    owner = ref.component("sim_components")
    roles = [onto.arch_ref("ecs_component")]
}
onto.Signal("damage_event") {
    title = "DamageEvent"
    statement = "Buffered ECS signal communicating hits between decoupled Systems."
    owner = ref.component("combat_system")
    roles = [onto.arch_ref("ecs_event")]
}
""",
    ),
    "actor-supervision": (
        ["client_runtime/actor_supervision.k"],
        """
import ael
import ael.ref
import onto
import arch_packs.client_runtime.actor_supervision

ael.Component("root_supervisor") {
    title = "Connection Pool Supervisor"
    statement = "OTP-style one_for_one supervisor restarting crashed socket actors cleanly."
    uses = [ref.component("socket_actor"), ref.component("router_actor")]
}
ael.Component("socket_actor") {
    title = "Socket Reader Actor"
    statement = "Owns private TCP socket state and forwards immutable FrameMessages to router_actor."
}
ael.Component("router_actor") {
    title = "Session Router Actor"
    statement = "Processes FrameMessages sequentially from its mailbox with zero shared memory."
}

onto.Play(ref.component("root_supervisor")) { roles = [onto.arch_ref("supervisor_node")], patterns = [onto.pat_ref("actor_supervision")] }
onto.Play(ref.component("socket_actor"))    { roles = [onto.arch_ref("actor_unit")] }
onto.Play(ref.component("router_actor"))    { roles = [onto.arch_ref("actor_unit")] }
onto.Signal("frame_message") {
    title = "FrameMessage"
    statement = "Immutable protocol message exchanged exclusively via actor mailboxes."
    owner = ref.component("socket_actor")
    roles = [onto.arch_ref("actor_message")]
}
""",
    ),
}

# Also generate the 3 full multi-pack showcase workspaces directly from examples/!
SHOWCASES = [
    (
        "showcase-ao-layered-outbox",
        [
            "structure/layered_core.k",
            "data/data_triad.k",
            "wiring/di_boundaries.k",
            "flow/transactional_outbox.k",
            "layout/anti_sprawl.k",
            "layout/package_by_layer.k",
            "layout/test_pairing.k",
        ],
        EXAMPLES_SRC / "ao_layered_outbox.k",
        ["security"],
    ),
    (
        "showcase-spanish-hexagonal",
        [],
        EXAMPLES_SRC / "spanish_hexagonal.k",
        [],
    ),
    (
        "showcase-vertical-slice-cqrs",
        [
            "structure/vertical_slice.k",
            "data/cqrs.k",
            "flow/transactional_outbox.k",
            "flow/idempotent_inbox.k",
            "layout/package_by_feature.k",
            "layout/test_pairing.k",
        ],
        EXAMPLES_SRC / "vertical_slice_cqrs.k",
        [],
    ),
]


def main():
    SAMPLES_DIR.mkdir(parents=True, exist_ok=True)
    for slug, (pack_files, main_k) in SAMPLES.items():
        write_sample(slug, pack_files, main_k)
    for slug, pack_files, src_path, extra_packs in SHOWCASES:
        write_sample(slug, pack_files, src_path.read_text(), extra_packs=extra_packs)
    print(f"Generated {len(SAMPLES)} pattern samples + {len(SHOWCASES)} showcases in {SAMPLES_DIR}")


if __name__ == "__main__":
    main()
