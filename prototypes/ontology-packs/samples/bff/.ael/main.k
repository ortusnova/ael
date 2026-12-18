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
