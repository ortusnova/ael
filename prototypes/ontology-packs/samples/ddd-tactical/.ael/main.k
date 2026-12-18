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
