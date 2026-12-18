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
