import ael
import ael.ref
import onto
import arch_packs.client_runtime.mvvm

ael.Component("client_domain_model") {
    title = "Client Domain Model"
    statement = "Domain state and API repository independent of UI formatting."
}
ael.Component("profile_viewmodel") {
    title = "Profile ViewModel"
    statement = "Headless observable presentation state and commands testable without UI widgets."
    uses = [ref.component("client_domain_model")]
}
ael.Component("profile_screen") {
    title = "Profile Declarative View"
    statement = "UI screen bound strictly to ProfileViewModel with zero direct model imports."
    uses = [ref.component("profile_viewmodel")]
}

onto.Play(ref.component("client_domain_model")) { roles = [onto.arch_ref("mvvm_model")], patterns = [onto.pat_ref("mvvm")] }
onto.Play(ref.component("profile_viewmodel"))   { roles = [onto.arch_ref("mvvm_viewmodel")] }
onto.Play(ref.component("profile_screen"))      { roles = [onto.arch_ref("mvvm_view")] }
