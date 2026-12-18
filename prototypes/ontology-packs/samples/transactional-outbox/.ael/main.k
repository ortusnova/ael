import ael
import ael.ref
import onto
import arch_packs.flow.transactional_outbox
import arch_packs.structure.layered_core
import arch_packs.data.data_triad

ael.Component("orders_service") {
    title = "Orders Service"
    statement = "Writes Order and Outbox row in one DB transaction; forbidden from injecting NATS broker."
    uses = [ref.component("outbox_store")]
}
ael.Component("outbox_store") {
    title = "Outbox Writer & SQL Table"
    statement = "Persists outbox_events rows inside the caller's active UnitOfWork transaction."
}
ael.Component("relay_worker") {
    title = "Outbox Relay Worker"
    statement = "Exclusive publisher polling unpublished outbox rows and forwarding to NATS."
    uses = [ref.component("outbox_store"), ref.component("nats_broker")]
}
ael.Component("nats_broker") {
    external = True
    title = "NATS JetStream Broker"
    statement = "External event broker delivering published domain events at-least-once."
}

ael.Flow("order_outbox_delivery") {
    mode = "pipeline"
    title = "Order Atomic Commit -> Outbox Relay -> NATS"
    statement = "Guarantees zero dual-write loss between Postgres commit and NATS publication."
    steps = [
        ael.Step(ref.component("orders_service")) { action = "Commit order row and outbox_events row in one transaction." }
        ael.Step(ref.component("relay_worker"))   { action = "Publish unpublished rows to NATS with idempotency key and mark published_at." }
    ]
}

onto.Play(ref.component("orders_service")) { roles = [onto.arch_ref("core_service")], patterns = [onto.pat_ref("transactional_outbox")] }
onto.Play(ref.component("outbox_store"))   { roles = [onto.arch_ref("outbox_writer")] }
onto.Play(ref.component("relay_worker"))   { roles = [onto.arch_ref("outbox_relay")] }
onto.Play(ref.component("nats_broker"))    { roles = [onto.arch_ref("event_broker")] }
onto.BindPipeline(ref.flow("order_outbox_delivery")) {
    follows = onto.pipe_ref("transactional_outbox_flow")
    bindings = { producer = ref.component("orders_service"), writer = ref.component("outbox_store"), relay = ref.component("relay_worker"), broker = ref.component("nats_broker") }
}
onto.Signal("order_placed_outbox") {
    title = "OrderPlaced Envelope"
    statement = "Durable outbox payload with aggregate ID and idempotency key."
    owner = ref.component("orders_service")
    roles = [onto.arch_ref("outbox_event")]
}
