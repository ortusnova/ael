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
