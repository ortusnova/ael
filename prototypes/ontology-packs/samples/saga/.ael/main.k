import ael
import ael.ref
import onto
import arch_packs.flow.saga

ael.Component("checkout_saga") {
    title = "Checkout Saga Orchestrator"
    statement = "Durable state machine driving ReserveInventory -> ChargeCard -> ShipOrder and compensations."
    uses = [ref.component("inventory_step"), ref.component("payment_step")]
}
ael.Component("inventory_step") {
    title = "Inventory Step & Release Compensation"
    statement = "Local stock reservation step paired with idempotent ReleaseStock compensation."
}
ael.Component("payment_step") {
    title = "Payment Step & Refund Compensation"
    statement = "Local card capture step paired with idempotent RefundPayment compensation."
}

ael.Flow("checkout_distributed_saga") {
    mode = "pipeline"
    title = "Checkout Forward & Compensation Saga"
    statement = "Executes local service transactions and compensates prior steps in reverse order on failure."
    steps = [
        ael.Step(ref.component("inventory_step")) { action = "Reserve stock locally (compensation: ReleaseStock)." }
        ael.Step(ref.component("payment_step"))   { action = "Charge card locally (compensation: RefundPayment)." }
    ]
}

onto.Play(ref.component("checkout_saga"))  { roles = [onto.arch_ref("saga_orchestrator")], patterns = [onto.pat_ref("saga")] }
onto.Play(ref.component("inventory_step")) { roles = [onto.arch_ref("saga_step"), onto.arch_ref("compensation_action")] }
onto.Play(ref.component("payment_step"))   { roles = [onto.arch_ref("saga_step"), onto.arch_ref("compensation_action")] }
onto.BindPipeline(ref.flow("checkout_distributed_saga")) {
    follows = onto.pipe_ref("saga_forward_and_compensate")
    bindings = { orchestrator = ref.component("checkout_saga"), step = ref.component("inventory_step"), compensator = ref.component("payment_step"), log = onto.datum_ref("saga_execution_log") }
}
onto.Datum("saga_execution_log") {
    title = "Saga Execution Log"
    statement = "Durable step progress and compensation state table for crash recovery."
    owner = ref.component("checkout_saga")
    roles = [onto.arch_ref("saga_log")]
}
