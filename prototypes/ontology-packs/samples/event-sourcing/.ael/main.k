import ael
import ael.ref
import onto
import arch_packs.data.event_sourcing

ael.Component("wallet_decider") {
    title = "Wallet Pure Decider"
    statement = "Pure `evolve(state, event)` and `decide(state, cmd)` functions with zero IO."
}
ael.Component("event_log_store") {
    title = "Append-Only Event Store"
    statement = "Durable stream log enforcing optimistic concurrency on expected stream version."
}

ael.Flow("wallet_command_flow") {
    mode = "pipeline"
    title = "Wallet Rehydrate -> Decide -> Optimistic Append"
    statement = "Folds past stream events, computes new events purely, and appends atomically."
    steps = [
        ael.Step(ref.component("wallet_decider"))  { action = "Fold past events via evolve() and decide() new MoneyDeposited/Withdrawn events." }
        ael.Step(ref.component("event_log_store")) { action = "Append new events iff stream version == expected_version." }
    ]
}

onto.Play(ref.component("wallet_decider"))  { roles = [onto.arch_ref("decider")], patterns = [onto.pat_ref("event_sourcing")] }
onto.Play(ref.component("event_log_store")) { roles = [onto.arch_ref("event_store")] }
onto.BindPipeline(ref.flow("wallet_command_flow")) {
    follows = onto.pipe_ref("event_sourcing_decide_append_project")
    bindings = { store = ref.component("event_log_store"), decider = ref.component("wallet_decider"), event = onto.signal_ref("money_debited") }
}
onto.Signal("money_debited") {
    title = "MoneyDebited"
    statement = "Immutable fact appended whenever a withdrawal succeeds."
    owner = ref.component("wallet_decider")
    roles = [onto.arch_ref("es_event")]
}
