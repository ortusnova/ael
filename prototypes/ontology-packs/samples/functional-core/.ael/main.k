import ael
import ael.ref
import onto
import arch_packs.structure.functional_core

ael.Component("pricing_core") {
    title = "Pure Pricing Functional Core"
    statement = "Deterministic discount, tax, and subtotal functions over immutable values with zero IO or clocks."
}
ael.Component("checkout_shell") {
    title = "Checkout Imperative Shell"
    statement = "Loads cart and tax tables from DB, calls pricing_core, and commits returned EffectPlans."
    uses = [ref.component("pricing_core")]
}

ael.Flow("checkout_calculation") {
    mode = "pipeline"
    title = "Checkout Value-In / Effect-Plan-Out"
    statement = "Shell reads DB state, calls pure pricing_core transition, and commits effects."
    steps = [
        ael.Step(ref.component("checkout_shell")) { action = "Load cart, timestamp, and tax rates as plain values." }
        ael.Step(ref.component("pricing_core"))   { action = "Compute immutable Receipt and EffectPlan purely." }
        ael.Step(ref.component("checkout_shell")) { action = "Persist receipt and enqueue payment capture effect." }
    ]
}

onto.Play(ref.component("pricing_core"))   { roles = [onto.arch_ref("functional_core")], patterns = [onto.pat_ref("functional_core")] }
onto.Play(ref.component("checkout_shell")) { roles = [onto.arch_ref("imperative_shell")] }
onto.BindPipeline(ref.flow("checkout_calculation")) {
    follows = onto.pipe_ref("fcis_value_flow")
    bindings = { shell = ref.component("checkout_shell"), core = ref.component("pricing_core"), effects = onto.signal_ref("charge_effect") }
}
onto.Signal("charge_effect") {
    title = "CapturePaymentEffect"
    statement = "Pure data description instructing the imperative shell to charge a card."
    owner = ref.component("pricing_core")
    roles = [onto.arch_ref("effect_plan")]
}
