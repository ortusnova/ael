import ael
import ael.ref
import onto
import arch_packs.flow.idempotent_inbox

ael.Component("inventory_consumer") {
    title = "Inventory Event Consumer"
    statement = "Consumes at-least-once PaymentCharged events and reserves stock exactly once."
    uses = [ref.component("processed_inbox")]
}
ael.Component("processed_inbox") {
    title = "Processed-Messages Inbox Table"
    statement = "Records message_id in the same local transaction as stock reservation."
}

ael.Flow("reserve_stock_idempotently") {
    mode = "pipeline"
    title = "Idempotent Stock Reservation"
    statement = "Deduplicates redelivered PaymentCharged messages atomically before mutating inventory."
    steps = [
        ael.Step(ref.component("processed_inbox"))    { action = "INSERT message_id ON CONFLICT DO NOTHING in same tx." }
        ael.Step(ref.component("inventory_consumer")) { action = "Apply reservation if new, then ack broker." }
    ]
}

onto.Play(ref.component("inventory_consumer")) { roles = [onto.arch_ref("inbox_consumer")], patterns = [onto.pat_ref("idempotent_inbox")] }
onto.Play(ref.component("processed_inbox"))    { roles = [onto.arch_ref("inbox_store")] }
onto.BindPipeline(ref.flow("reserve_stock_idempotently")) {
    follows = onto.pipe_ref("idempotent_inbox_flow")
    bindings = { consumer = ref.component("inventory_consumer"), inbox = ref.component("processed_inbox") }
}
