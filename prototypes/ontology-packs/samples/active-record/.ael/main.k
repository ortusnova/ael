import ael
import ael.ref
import onto
import arch_packs.data.active_record

ael.Component("models") {
    title = "Active Record Models"
    statement = "Table-backed models wrapping DB rows and single-record domain validations directly."
}
ael.Component("workflows") {
    title = "Multi-Model Workflows"
    statement = "Form and workflow objects coordinating multi-table updates without model callback spaghetti."
    uses = [ref.component("models")]
}
ael.Component("web_controllers") {
    title = "Thin Web Controllers"
    statement = "HTTP routes delegating to models and workflows with zero inline raw SQL."
    uses = [ref.component("models"), ref.component("workflows")]
}

onto.Play(ref.component("models"))          { roles = [onto.arch_ref("active_record_model")], patterns = [onto.pat_ref("active_record")] }
onto.Play(ref.component("workflows"))       { roles = [onto.arch_ref("ar_workflow")] }
onto.Play(ref.component("web_controllers")) { roles = [onto.arch_ref("ar_controller")] }

onto.Datum("blog_post") {
    title = "Post"
    statement = "Active Record blog post wrapping the `posts` table with slug validation."
    owner = ref.component("models")
    roles = [onto.arch_ref("active_record_model")]
}
