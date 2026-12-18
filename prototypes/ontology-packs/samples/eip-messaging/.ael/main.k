import ael
import ael.ref
import onto
import arch_packs.flow.eip_messaging

ael.Interface("orders_channel") {
    mechanism = "stream"
    title = "Orders Message Channel"
    statement = "Durable work queue transporting normalized order messages."
}
ael.Interface("orders_dlq") {
    mechanism = "stream"
    title = "Orders Dead Letter Channel"
    statement = "Quarantine queue capturing poison-pill messages after retry exhaustion."
}
ael.Component("region_router") {
    title = "Region Content-Based Router"
    statement = "Routes incoming orders to EU, US, or APAC channels based on region header."
    consumes = [ref.interface("orders_channel")]
}
ael.Component("sap_translator") {
    title = "SAP IDoc Message Translator"
    statement = "Converts legacy SAP IDoc payloads into the Canonical Data Model."
}

onto.Play(ref.interface("orders_channel")) { roles = [onto.arch_ref("message_channel")], patterns = [onto.pat_ref("eip_messaging")] }
onto.Play(ref.interface("orders_dlq"))     { roles = [onto.arch_ref("dead_letter_channel")] }
onto.Play(ref.component("region_router"))  { roles = [onto.arch_ref("message_router")] }
onto.Play(ref.component("sap_translator")) { roles = [onto.arch_ref("message_translator")] }
onto.Signal("attachment_claim_check") {
    title = "Attachment Claim Check"
    statement = "Object-storage URI ticket replacing inline 20MB PDF invoice blobs."
    owner = ref.component("sap_translator")
    roles = [onto.arch_ref("claim_check")]
}
