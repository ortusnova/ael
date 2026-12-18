import ael
import ael.ref
import onto
import arch_packs.structure.microkernel

ael.Interface("linter_extension_point") {
    mechanism = "plugin"
    title = "Linter Rule Extension Point"
    statement = "Versioned plugin ABI for contributing custom language checks."
}
ael.Component("linter_kernel") {
    title = "Linter Microkernel Core"
    statement = "Minimal AST walker and Plugin Registry executing registered rule plugins."
    implements = [ref.interface("linter_extension_point")]
}
ael.Component("plugin_security") {
    title = "Security Rules Plugin"
    statement = "Independent plugin checking taint and secret-leak rules via Extension Point."
    uses = [ref.component("linter_kernel")]
}
ael.Component("plugin_style") {
    title = "Style & Naming Plugin"
    statement = "Independent plugin enforcing team naming conventions via Extension Point."
    uses = [ref.component("linter_kernel")]
}

onto.Play(ref.component("linter_kernel"))         { roles = [onto.arch_ref("microkernel_core")], patterns = [onto.pat_ref("microkernel")] }
onto.Play(ref.interface("linter_extension_point")) { roles = [onto.arch_ref("extension_point")] }
onto.Play(ref.component("plugin_security"))       { roles = [onto.arch_ref("plugin_module")] }
onto.Play(ref.component("plugin_style"))          { roles = [onto.arch_ref("plugin_module")] }
