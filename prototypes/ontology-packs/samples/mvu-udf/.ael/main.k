import ael
import ael.ref
import onto
import arch_packs.client_runtime.mvu_udf

ael.Component("ui_view") {
    title = "Declarative Pure View"
    statement = "Renders immutable ScreenModel and dispatches UserMsg intents with zero direct IO."
}
ael.Component("ui_update") {
    title = "Pure Update Reducer"
    statement = "Deterministic `(Model, Msg) -> (Model', Effect?)` transition function."
}
ael.Component("effect_runtime") {
    title = "Async Effect Runner"
    statement = "Executes HTTP/timer Effects outside Update and feeds result Messages back."
    uses = [ref.component("ui_update")]
}

ael.Flow("mvu_ui_cycle") {
    mode = "loop"
    title = "View -> Msg -> Update -> Effect Loop"
    statement = "Strict unidirectional UI state loop keeping Update pure and Effects isolated."
    steps = [
        ael.Step(ref.component("ui_view"))        { action = "Render Model and emit UserMsg on interaction." }
        ael.Step(ref.component("ui_update"))      { action = "Compute next immutable Model and Effect plan purely." }
        ael.Step(ref.component("effect_runtime")) { action = "Run async Effect and dispatch response Msg." }
    ]
}

onto.Play(ref.component("ui_view"))        { roles = [onto.arch_ref("mvu_view")], patterns = [onto.pat_ref("mvu_udf")] }
onto.Play(ref.component("ui_update"))      { roles = [onto.arch_ref("mvu_update")] }
onto.Play(ref.component("effect_runtime")) { roles = [onto.arch_ref("mvu_effect_runner")] }
onto.BindPipeline(ref.flow("mvu_ui_cycle")) {
    follows = onto.pipe_ref("mvu_unidirectional_loop")
    bindings = { view = ref.component("ui_view"), update = ref.component("ui_update"), runner = ref.component("effect_runtime") }
}
onto.Datum("screen_model") {
    title = "ScreenModel"
    statement = "Single immutable source of truth for the screen."
    owner = ref.component("ui_update")
    roles = [onto.arch_ref("mvu_model")]
}
