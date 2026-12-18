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
