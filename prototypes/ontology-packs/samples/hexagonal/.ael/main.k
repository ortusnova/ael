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
