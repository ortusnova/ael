"""Example 3 (Path 1): Vertical Slice + CQRS + Outbox + Inbox on Real AEL 0.3.0.

Contrasts directly with Example 1 (`ao_layered_outbox.k`):
- NO horizontal Service Layer and NO DataMapper-per-table triad.
- Each feature slice is a real `ael.Component` playing `feature_slice`, automatically
  prevented from importing sibling slices by `arch_packs.structure.vertical_slice`.
- Concrete `ael.Flow`s bind to `cqrs_write_to_read_projection`, `transactional_outbox_flow`,
  and `idempotent_inbox_flow`.
"""
import ael
import ael.ref
import ael.impl
import onto
import arch_packs.structure.vertical_slice as vs
import arch_packs.data.cqrs as cqrs
import arch_packs.flow.transactional_outbox as outbox
import arch_packs.flow.idempotent_inbox as inbox

# --- 1. Core AEL Components (One Component per Vertical Slice + Broker/Relay) ---

ael.Component("kafka") {
    external = True
    title = "Kafka Event Broker"
    statement = "Durable event stream connecting write slices to read projectors."
}

ael.Component("slice_place_order") {
    title = "PlaceOrder Write Slice"
    statement = "Self-contained feature slice validating and committing new orders plus outbox events."
}

ael.Component("slice_order_history") {
    title = "OrderHistory Read Slice"
    statement = "Self-contained read slice serving denormalized customer order history via idempotent projection."
}

ael.Component("outbox_relay_svc") {
    title = "Orders Outbox Relay"
    statement = "Publishes committed outbox events from the orders DB to Kafka."
    uses = [ref.component("kafka")]
}

ael.Flow("order_placed_projection") {
    mode = "pipeline"
    title = "OrderPlaced Outbox -> Kafka -> Idempotent Read Projection"
    statement = "Commits order + outbox atomically, relays to Kafka, and projects idempotently into order_history."
    steps = [
        ael.Step(ref.component("slice_place_order")) { action = "Validate PlaceOrderCommand and commit order + outbox row atomically." }
        ael.Step(ref.component("outbox_relay_svc")) { action = "Publish OrderPlaced event envelope to Kafka." }
        ael.Step(ref.component("slice_order_history")) { action = "Deduplicate via inbox table and update order_history read model." }
    ]
}

# --- 2. Attach Vertical Slice + CQRS + Outbox + Inbox Patterns via `onto.Play` ---

onto.Play(ref.component("kafka")) {
    roles = [onto.arch_ref("event_broker")]
}

onto.Play(ref.component("outbox_relay_svc")) {
    roles = [onto.arch_ref("outbox_relay")]
}

onto.Play(ref.component("slice_place_order")) {
    roles = [onto.arch_ref("feature_slice")]
    patterns = [
        onto.pat_ref("vertical_slice"),
        onto.pat_ref("cqrs"),
        onto.pat_ref("transactional_outbox"),
    ]
}

onto.Play(ref.component("slice_order_history")) {
    roles = [onto.arch_ref("feature_slice")]
    patterns = [
        onto.pat_ref("vertical_slice"),
        onto.pat_ref("cqrs"),
        onto.pat_ref("idempotent_inbox"),
    ]
}

onto.BindPipeline(ref.flow("order_placed_projection")) {
    follows = onto.pipe_ref("transactional_outbox_flow")
    bindings = {
        producer = onto.unit_ref("place_order_handler")
        writer = ref.component("slice_place_order")
        relay = ref.component("outbox_relay_svc")
        broker = ref.component("kafka")
    }
    verified_by = [impl.symbol("test_place_order_rolls_back_outbox_on_error")]
}

# --- 3. Fine-Grained Slice Signals & Units ---

onto.Signal("place_order_command") {
    title = "PlaceOrderCommand"
    statement = "Validated write intent carrying customer ID and order line items."
    owner = ref.component("slice_place_order")
    roles = [onto.arch_ref("slice_request"), onto.arch_ref("command_signal")]
}

onto.Unit("place_order_validator") {
    title = "PlaceOrderValidator"
    statement = "Pure input validator rejecting empty baskets or negative quantities."
    in_component = ref.component("slice_place_order")
    roles = [onto.arch_ref("slice_validator")]
}

onto.Unit("place_order_handler") {
    title = "PlaceOrderHandler"
    statement = "Commits order write model and OrderPlaced outbox row in one transaction."
    in_component = ref.component("slice_place_order")
    roles = [onto.arch_ref("slice_handler"), onto.arch_ref("command_handler")]
    relates = [
        onto.Relation { verb = "validates_with", target = onto.unit_ref("place_order_validator") }
    ]
}

onto.Unit("order_history_projector") {
    title = "OrderHistoryProjector"
    statement = "Idempotent inbox consumer projecting OrderPlaced events into the order_history read table."
    in_component = ref.component("slice_order_history")
    roles = [onto.arch_ref("projector"), onto.arch_ref("inbox_consumer")]
}

# --- 4. Python Stack Realization ---

onto.Realization("py_vertical_slice_handler") {
    stack = "python"
    target_archetype = onto.arch_ref("slice_handler")
    slot = onto.Slot {
        path_template = "src/slices/{name:snake}/handler.py"
        symbol_templates = ["{name:pascal}Handler"]
        companion_test_template = "tests/slices/{name:snake}/test_handler.py"
    }
}
