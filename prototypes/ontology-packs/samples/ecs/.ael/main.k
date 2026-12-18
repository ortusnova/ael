import ael
import ael.ref
import onto
import arch_packs.client_runtime.ecs

ael.Component("sim_components") {
    title = "Pure Data Components"
    statement = "Cache-friendly Position, Velocity, and Health structs with zero behavioral methods."
}
ael.Component("physics_system") {
    title = "Physics Integration System"
    statement = "Stateless system advancing Position from Velocity across matching entities."
    uses = [ref.component("sim_components")]
}
ael.Component("combat_system") {
    title = "Combat Damage System"
    statement = "Stateless system applying DamageEvents to Health without calling physics_system directly."
    uses = [ref.component("sim_components")]
}

onto.Play(ref.component("sim_components")) { roles = [onto.arch_ref("ecs_component")], patterns = [onto.pat_ref("ecs")] }
onto.Play(ref.component("physics_system")) { roles = [onto.arch_ref("ecs_system")] }
onto.Play(ref.component("combat_system"))  { roles = [onto.arch_ref("ecs_system")] }
onto.Datum("position") {
    title = "Position Component"
    statement = "Pure 2D/3D coordinates attached to a simulated Entity ID."
    owner = ref.component("sim_components")
    roles = [onto.arch_ref("ecs_component")]
}
onto.Signal("damage_event") {
    title = "DamageEvent"
    statement = "Buffered ECS signal communicating hits between decoupled Systems."
    owner = ref.component("combat_system")
    roles = [onto.arch_ref("ecs_event")]
}
