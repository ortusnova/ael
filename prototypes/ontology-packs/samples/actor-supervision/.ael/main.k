import ael
import ael.ref
import onto
import arch_packs.client_runtime.actor_supervision

ael.Component("root_supervisor") {
    title = "Connection Pool Supervisor"
    statement = "OTP-style one_for_one supervisor restarting crashed socket actors cleanly."
    uses = [ref.component("socket_actor"), ref.component("router_actor")]
}
ael.Component("socket_actor") {
    title = "Socket Reader Actor"
    statement = "Owns private TCP socket state and forwards immutable FrameMessages to router_actor."
}
ael.Component("router_actor") {
    title = "Session Router Actor"
    statement = "Processes FrameMessages sequentially from its mailbox with zero shared memory."
}

onto.Play(ref.component("root_supervisor")) { roles = [onto.arch_ref("supervisor_node")], patterns = [onto.pat_ref("actor_supervision")] }
onto.Play(ref.component("socket_actor"))    { roles = [onto.arch_ref("actor_unit")] }
onto.Play(ref.component("router_actor"))    { roles = [onto.arch_ref("actor_unit")] }
onto.Signal("frame_message") {
    title = "FrameMessage"
    statement = "Immutable protocol message exchanged exclusively via actor mailboxes."
    owner = ref.component("socket_actor")
    roles = [onto.arch_ref("actor_message")]
}
