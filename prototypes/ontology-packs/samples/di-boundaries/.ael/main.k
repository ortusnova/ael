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
