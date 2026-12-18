import ael
import ael.ref
import onto
import arch_packs.data.cqrs

ael.Component("write_side") {
    title = "Command Write Side"
    statement = "Normalized Write Model and Command Handlers enforcing strict booking invariants."
}
ael.Component("read_projector") {
    title = "Read Model Projector"
    statement = "Idempotent event consumer maintaining denormalized search and calendar projections."
    uses = [ref.component("read_side")]
}
ael.Component("read_side") {
    title = "Query Read Side"
    statement = "Side-effect-free Query Handlers serving denormalized Read Models at low latency."
}

ael.Flow("booking_cqrs_flow") {
    mode = "pipeline"
    title = "Booking Write -> Project -> Read"
    statement = "Commands mutate Write Model, Projector updates Read Model, Queries serve Read Model."
    steps = [
        ael.Step(ref.component("write_side"))     { action = "Validate ReserveRoomCommand and commit Write Model." }
        ael.Step(ref.component("read_projector")) { action = "Project RoomReserved into availability Read Model." }
        ael.Step(ref.component("read_side"))      { action = "Serve SearchAvailabilityQuery from Read Model." }
    ]
}

onto.Play(ref.component("write_side"))     { roles = [onto.arch_ref("command_handler"), onto.arch_ref("write_model")], patterns = [onto.pat_ref("cqrs")] }
onto.Play(ref.component("read_projector")) { roles = [onto.arch_ref("projector")] }
onto.Play(ref.component("read_side"))      { roles = [onto.arch_ref("query_handler"), onto.arch_ref("read_model")] }
onto.BindPipeline(ref.flow("booking_cqrs_flow")) {
    follows = onto.pipe_ref("cqrs_write_to_read_projection")
    bindings = { cmd_handler = ref.component("write_side"), projector = ref.component("read_projector"), qry_handler = ref.component("read_side") }
}
