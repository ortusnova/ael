import ael
import ael.ref
import onto
import arch_packs.structure.vertical_slice
import arch_packs.layout.package_by_feature

ael.Decision("feature_slices_over_layers") {
    title = "Vertical Slices Over Horizontal Layers"
    statement = "Organize every request end-to-end inside an isolated feature slice with zero cross-slice imports."
    rationale = "Minimizes coupling between features so changing one request never ripples into sibling features."
    governs = [ref.component("slice_create_ticket"), ref.component("slice_close_ticket")]
}

ael.Component("slice_create_ticket") {
    title = "CreateTicket Slice"
    statement = "Self-contained feature slice validating and persisting new support tickets."
}
ael.Component("slice_close_ticket") {
    title = "CloseTicket Slice"
    statement = "Self-contained feature slice validating resolution notes and closing a ticket."
}

onto.Play(ref.component("slice_create_ticket")) {
    roles = [onto.arch_ref("feature_slice")]
    patterns = [onto.pat_ref("vertical_slice")]
}
onto.Play(ref.component("slice_close_ticket")) {
    roles = [onto.arch_ref("feature_slice")]
    patterns = [onto.pat_ref("vertical_slice")]
}

onto.Signal("create_ticket_cmd") {
    title = "CreateTicketCommand"
    statement = "Typed input payload for opening a new support ticket."
    owner = ref.component("slice_create_ticket")
    roles = [onto.arch_ref("slice_request")]
}
onto.Unit("create_ticket_validator") {
    title = "CreateTicketValidator"
    statement = "Validates subject length and priority before persistence."
    in_component = ref.component("slice_create_ticket")
    roles = [onto.arch_ref("slice_validator")]
}
onto.Unit("create_ticket_handler") {
    title = "CreateTicketHandler"
    statement = "Handles validated CreateTicketCommand end-to-end."
    in_component = ref.component("slice_create_ticket")
    roles = [onto.arch_ref("slice_handler")]
}
