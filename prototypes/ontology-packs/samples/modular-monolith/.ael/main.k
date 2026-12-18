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
