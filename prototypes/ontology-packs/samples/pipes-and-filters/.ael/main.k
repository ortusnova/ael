import ael
import ael.ref
import onto
import arch_packs.flow.pipes_and_filters

ael.Component("log_source") {
    title = "Telemetry Stream Source"
    statement = "Ingests raw OTLP batches and emits typed EventRecord pipe frames."
}
ael.Component("pii_redactor_filter") {
    title = "PII Redaction Filter"
    statement = "Stateless filter scrubbing emails and tokens from EventRecord frames."
}
ael.Component("sampler_filter") {
    title = "Tail Sampler Filter"
    statement = "Stateless filter keeping error traces and sampling healthy traffic."
}
ael.Component("parquet_sink") {
    title = "Parquet Object-Store Sink"
    statement = "Terminal sink flushing filtered EventRecord batches to Parquet."
}

ael.Flow("telemetry_etl_pipeline") {
    mode = "pipeline"
    title = "OTLP Ingest -> Redact -> Sample -> Parquet"
    statement = "Unidirectional chain of stateless filters connected solely by typed EventRecord pipes."
    steps = [
        ael.Step(ref.component("log_source"))          { action = "Parse OTLP frames into EventRecord pipe." }
        ael.Step(ref.component("pii_redactor_filter")) { action = "Redact secrets and PII statelessly." }
        ael.Step(ref.component("sampler_filter"))      { action = "Filter traces by tail-sampling policy." }
        ael.Step(ref.component("parquet_sink"))        { action = "Write Parquet chunks to object storage." }
    ]
}

onto.Play(ref.component("log_source"))          { roles = [onto.arch_ref("pipe_source")], patterns = [onto.pat_ref("pipes_and_filters")] }
onto.Play(ref.component("pii_redactor_filter")) { roles = [onto.arch_ref("pipe_filter")] }
onto.Play(ref.component("sampler_filter"))      { roles = [onto.arch_ref("pipe_filter")] }
onto.Play(ref.component("parquet_sink"))        { roles = [onto.arch_ref("pipe_sink")] }
onto.BindPipeline(ref.flow("telemetry_etl_pipeline")) {
    follows = onto.pipe_ref("pipes_and_filters_chain")
    bindings = { source = ref.component("log_source"), stage_filter = ref.component("pii_redactor_filter"), pipe = onto.datum_ref("event_record"), sink = ref.component("parquet_sink") }
}
onto.Datum("event_record") {
    title = "EventRecord Pipe Schema"
    statement = "Immutable typed telemetry frame shared across pipeline filters."
    owner = ref.component("log_source")
    roles = [onto.arch_ref("pipe_channel")]
}
