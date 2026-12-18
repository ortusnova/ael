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
