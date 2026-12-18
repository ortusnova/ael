"""Example 2 (Path 1): Arquitectura Hexagonal en Español sobre AEL 0.3.0.

Demuestra dos propiedades clave simultáneamente:
1. Path 1: Los contenedores y puertos reales siguen siendo `ael.Component` y `ael.Interface`
   estándar de AEL 0.3.0; los roles arquitectónicos se adjuntan vía `onto.Play`.
2. Cero bloqueo al inglés: todos los arquetipos, reglas, diagnósticos y términos `avoid`
   están escritos nativamente en español sobre los mismos 5 primitivos del kernel.
"""
import ael
import ael.ref
import onto

# --- 1. Arquetipos en Español (reutilizables en cualquier repo en español) ---

onto.Archetype("nucleo_dominio") {
    locale = "es"
    term_kind = "container"
    applies_to_ael = ["component"]
    title = "Núcleo de Dominio (Hexágono)"
    statement = "Reglas de negocio puras sin dependencias hacia frameworks, bases de datos o transporte HTTP."
    avoid = ["modelo_orm", "capa_web"]
}

onto.Archetype("puerto_entrada") {
    locale = "es"
    term_kind = "contract"
    applies_to_ael = ["interface"]
    title = "Puerto de Entrada (Caso de Uso)"
    statement = "Interfaz expuesta por el núcleo para invocar casos de uso desde adaptadores primarios."
    avoid = ["controlador_api", "ruta_http"]
}

onto.Archetype("puerto_salida") {
    locale = "es"
    term_kind = "contract"
    applies_to_ael = ["interface"]
    title = "Puerto de Salida (Repositorio / Pasarela)"
    statement = "Contrato abstracto definido por el núcleo para persistencia o servicios externos."
    avoid = ["cliente_sql", "dao"]
}

onto.Archetype("adaptador") {
    locale = "es"
    term_kind = "behavior"
    applies_to_ael = ["component"]
    title = "Adaptador de Infraestructura"
    statement = "Traductor de borde (REST, CLI, Postgres, Kafka) que conecta el mundo externo con un Puerto."
    avoid = ["logica_negocio", "servicio_dominio"]
}

onto.Archetype("raiz_composicion") {
    locale = "es"
    term_kind = "behavior"
    applies_to_ael = ["component"]
    title = "Raíz de Composición"
    statement = "Único punto de arranque que instancia adaptadores concretos y los inyecta en el núcleo."
    avoid = ["singleton_global"]
}

# --- 2. Reglas Hexagonales en Español (vinculadas a Decisiones AEL) ---

ael.Decision("arquitectura_hexagonal_pedidos") {
    title = "Arquitectura Hexagonal para Pedidos"
    statement = "El núcleo de pedidos se aísla de PostgreSQL y HTTP mediante puertos y adaptadores."
    rationale = "Permite probar toda la lógica de negocio sin base de datos ni servidor web."
    governs = [ref.component("pedidos_nucleo"), ref.component("pedidos_postgres"), ref.component("pedidos_http")]
}

onto.Rule("es_dominio_puro") {
    per = [ref.decision("arquitectura_hexagonal_pedidos")]
    title = "El Núcleo Nunca Importa Adaptadores"
    statement = "Todas las dependencias apuntan hacia adentro: de los adaptadores hacia el núcleo."
    for_each = onto.Selector { archetypes = [onto.arch_ref("nucleo_dominio")] }
    forbids = [
        onto.EdgeConstraint {
            predicate = "imports"
            target = onto.Selector { archetypes = [onto.arch_ref("adaptador")] }
            reason = "El núcleo de dominio debe poder probarse sin frameworks ni bases de datos."
        }
    ]
}

onto.Rule("es_solo_raiz_instancia_adaptadores") {
    per = [ref.decision("arquitectura_hexagonal_pedidos")]
    title = "Solo la Raíz de Composición Construye Adaptadores Concretos"
    statement = "Ningún caso de uso ni adaptador puede instanciar directamente otro adaptador concreto."
    for_each = onto.Selector { archetypes = [onto.arch_ref("adaptador")] }
    exclusive = [
        onto.ExclusiveCapability {
            predicate = "constructs"
            only_in = [onto.arch_ref("raiz_composicion")]
            reason = "La inversión de dependencias concentra la construcción en un solo punto de ensamblaje."
        }
    ]
}

# --- 3. Componentes e Interfaces Reales de AEL 0.3.0 + `onto.Play` ---

ael.Interface("puerto_confirmar_pedido") {
    mechanism = "api"
    title = "Puerto de Entrada: Confirmar Pedido"
    statement = "Contrato que recibe una solicitud de confirmación de pedido y aplica reglas de negocio."
}

ael.Interface("puerto_repositorio_pedidos") {
    mechanism = "api"
    title = "Puerto de Salida: Repositorio de Pedidos"
    statement = "Contrato abstracto de persistencia definido por el núcleo de pedidos."
}

ael.Component("pedidos_nucleo") {
    title = "Núcleo de Pedidos"
    statement = "Domino puro y casos de uso de pedidos sin dependencias externas."
    implements = [ref.interface("puerto_confirmar_pedido")]
    consumes = [ref.interface("puerto_repositorio_pedidos")]
}

ael.Component("pedidos_http") {
    title = "Adaptador REST de Pedidos"
    statement = "Recibe solicitudes HTTP JSON y delega al puerto de entrada Confirmar Pedido."
    uses = [ref.component("pedidos_nucleo")]
}

ael.Component("pedidos_postgres") {
    title = "Adaptador PostgreSQL de Pedidos"
    statement = "Implementa el repositorio de pedidos sobre PostgreSQL."
    implements = [ref.interface("puerto_repositorio_pedidos")]
    uses = [ref.component("pedidos_nucleo")]
}

ael.Component("pedidos_bootstrap") {
    title = "Arranque y Ensamblaje (Main)"
    statement = "Instancia los adaptadores concretos y los inyecta en el núcleo de pedidos."
    uses = [ref.component("pedidos_nucleo"), ref.component("pedidos_http"), ref.component("pedidos_postgres")]
}

onto.Play(ref.component("pedidos_nucleo"))    { roles = [onto.arch_ref("nucleo_dominio")] }
onto.Play(ref.component("pedidos_http"))      { roles = [onto.arch_ref("adaptador")] }
onto.Play(ref.component("pedidos_postgres"))  { roles = [onto.arch_ref("adaptador")] }
onto.Play(ref.component("pedidos_bootstrap")) { roles = [onto.arch_ref("raiz_composicion")] }
onto.Play(ref.interface("puerto_confirmar_pedido"))    { roles = [onto.arch_ref("puerto_entrada")] }
onto.Play(ref.interface("puerto_repositorio_pedidos")) { roles = [onto.arch_ref("puerto_salida")] }

# --- 4. Dato de Dominio ---

onto.Datum("pedido") {
    locale = "es"
    title = "Pedido"
    statement = "Orden confirmada de compra con sus líneas de producto y estado de pago."
    avoid = ["carrito", "ticket_venta"]
    owner = ref.component("pedidos_nucleo")
}

# --- 5. Política de Nomenclatura y Organización de Directorios (en Español!) ---

onto.NamingPolicy("es_hexagonal_naming") {
    stack = "typescript"
    title = "Política de Nomenclatura Hexagonal (ES)"
    statement = "Deriva automáticamente raíces prohibidas desde Term.avoid (carrito, dao, modelo_orm) y evita carpetas genéricas."
    derive_from_avoid = True
    check_targets = ["filename", "dir", "type_decl"]
    forbid_stems = ["Util", "Helper", "Varios"]
}

onto.Layout(ref.component("pedidos_nucleo")) {
    naming_policy = "es_hexagonal_naming"
    strict_tree = True
    forbid_paths = ["**/utils/**", "**/helpers/**", "**/adaptadores/**"]
    slots = [
        onto.Slot {
            id = "es_dominio_entidad"
            archetypes = [onto.arch_ref("nucleo_dominio")]
            path_template = "src/nucleo/dominio/{datum:kebab}.ts"
            exports = ["{datum:pascal}"]
            vocabulary = "exact"
            companions = ["src/nucleo/dominio/{datum:kebab}.test.ts"]
        }
        onto.Slot {
            id = "es_puertos"
            archetypes = [onto.arch_ref("puerto_entrada"), onto.arch_ref("puerto_salida")]
            path_template = "src/nucleo/puertos/{name:kebab}.ts"
            vocabulary = "compound"
        }
    ]
}
