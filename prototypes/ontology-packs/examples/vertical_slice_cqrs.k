"""Example 3: Vertical Slice Architecture + CQRS + Outbox + Inbox (Zero Shared Service Layer).

Contrasts directly with Example 1 (`ao_layered_outbox.k`):
- NO horizontal Service Layer and NO DataMapper-per-table triad!
- Each capability is a self-contained `feature_slice` with its own Command/Query,
  Validator, and Handler, forbidden from importing sibling slices.
- Combines cleanly with `cqrs`, `transactional_outbox`, and `idempotent_inbox`.
"""
import onto
import packs.structure.vertical_slice as vs
import packs.data.cqrs as cqrs
import packs.flow.transactional_outbox as outbox
import packs.flow.idempotent_inbox as inbox

# --- Write Slice 1: Place Order (Command + Validator + Handler + Outbox) ---

slice_place_order = onto.Subject("slice_place_order") {
    term_kind = "container"
    title = "PlaceOrder Feature Slice"
    statement = "End-to-end vertical slice validating and committing a new order plus outbox event."
    plays = [onto.arch_ref("feature_slice")]
    patterns = [
        onto.pat_ref("vertical_slice"),
        onto.pat_ref("cqrs"),
        onto.pat_ref("transactional_outbox"),
    ]
}

place_order_cmd = onto.Subject("place_order_command") {
    term_kind = "signal"
    title = "PlaceOrderCommand"
    statement = "Validated write intent carrying customer ID and order line items."
    in_container = onto.subj_ref("slice_place_order")
    plays = [onto.arch_ref("slice_request"), onto.arch_ref("command_signal")]
}

place_order_validator = onto.Subject("place_order_validator") {
    term_kind = "behavior"
    title = "PlaceOrderValidator"
    statement = "Pure input validator rejecting empty baskets or negative quantities."
    in_container = onto.subj_ref("slice_place_order")
    plays = [onto.arch_ref("slice_validator")]
}

place_order_handler = onto.Subject("place_order_handler") {
    term_kind = "behavior"
    title = "PlaceOrderHandler"
    statement = "Commits order write model and OrderPlaced outbox row in one transaction."
    in_container = onto.subj_ref("slice_place_order")
    plays = [onto.arch_ref("slice_handler"), onto.arch_ref("command_handler")]
}

# --- Read Slice 2: Order History (Query + ReadModel Projector + Idempotent Inbox) ---

slice_order_history = onto.Subject("slice_order_history") {
    term_kind = "container"
    title = "GetOrderHistory Read Slice"
    statement = "Read-only query slice serving denormalized customer order history without touching write tables."
    plays = [onto.arch_ref("feature_slice")]
    patterns = [
        onto.pat_ref("vertical_slice"),
        onto.pat_ref("cqrs"),
        onto.pat_ref("idempotent_inbox"),
    ]
}

order_history_projector = onto.Subject("order_history_projector") {
    term_kind = "behavior"
    title = "OrderHistoryProjector"
    statement = "Idempotent inbox consumer projecting OrderPlaced events into the order_history read table."
    in_container = onto.subj_ref("slice_order_history")
    plays = [onto.arch_ref("projector"), onto.arch_ref("inbox_consumer")]
}

# --- Python Stack Realization for Vertical Slices ---

py_slice_handler = onto.Realization("py_vertical_slice_handler") {
    stack = "python"
    target_archetype = onto.arch_ref("slice_handler")
    slot = onto.Slot {
        path_template = "src/slices/{name:snake}/handler.py"
        symbol_templates = ["{name:pascal}Handler"]
        companion_test_template = "tests/slices/{name:snake}/test_handler.py"
    }
}
