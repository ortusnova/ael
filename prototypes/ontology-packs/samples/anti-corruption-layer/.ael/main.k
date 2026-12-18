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
