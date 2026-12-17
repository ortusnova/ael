"""Example 2: Arquitectura Hexagonal en Español (Non-English & Custom Vocabulary Proof).

Proves the kernel enforces zero English naming lock-in: every Archetype, Subject,
Rule reason, and `avoid` synonym list is authored natively in Spanish while running
on the exact same 5 kernel primitives (`Term`/`Archetype`, `Subject`, `Rule`, `Pipeline`, `Realization`).
"""
import onto

# --- 1. Arquetipos en Español (usando el mismo TermKind neutro del kernel) ---

nucleo_dominio = onto.Archetype("nucleo_dominio") {
    locale = "es"
    term_kind = "container"
    title = "Núcleo de Dominio (Hexágono)"
    statement = "Reglas de negocio puras sin dependencias hacia frameworks, bases de datos o transporte HTTP."
    avoid = ["modelo_orm", "capa_web"]
}

puerto_entrada = onto.Archetype("puerto_entrada") {
    locale = "es"
    term_kind = "contract"
    title = "Puerto de Entrada (Caso de Uso)"
    statement = "Interfaz expuesta por el núcleo para invocar casos de uso desde adaptadores primarios."
    avoid = ["controlador_api", "ruta_http"]
}

puerto_salida = onto.Archetype("puerto_salida") {
    locale = "es"
    term_kind = "contract"
    title = "Puerto de Salida (Repositorio / Pasarela)"
    statement = "Contrato abstracto definido por el núcleo para persistencia o servicios externos."
    avoid = ["cliente_sql", "dao"]
}

adaptador = onto.Archetype("adaptador") {
    locale = "es"
    term_kind = "behavior"
    title = "Adaptador de Infraestructura"
    statement = "Traductor de borde (REST, CLI, Postgres, Kafka) que conecta el mundo externo con un Puerto."
    avoid = ["logica_negocio", "servicio_dominio"]
}

raiz_composicion = onto.Archetype("raiz_composicion") {
    locale = "es"
    term_kind = "behavior"
    title = "Raíz de Composición"
    statement = "Único punto de arranque que instancia adaptadores concretos y los inyecta en el núcleo."
    avoid = ["singleton_global"]
}

# --- 2. Reglas Hexagonales en Español ---

dominio_sin_adaptadores = onto.Rule("es_dominio_puro") {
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

solo_raiz_construye = onto.Rule("es_solo_raiz_instancia_adaptadores") {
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

# --- 3. Sujetos del Dominio (Ejemplo: Pedidos / Facturación) ---

pedido = onto.Subject("pedido") {
    locale = "es"
    term_kind = "data"
    title = "Pedido"
    statement = "Orden confirmada de compra con sus líneas de producto y estado de pago."
    avoid = ["carrito", "ticket_venta"]
    plays = [onto.arch_ref("nucleo_dominio")]
}

confirmar_pedido = onto.Subject("confirmar_pedido") {
    locale = "es"
    term_kind = "contract"
    title = "Caso de Uso: Confirmar Pedido"
    statement = "Puerto de entrada que valida existencias, confirma el Pedido y registra el cobro."
    plays = [onto.arch_ref("puerto_entrada")]
    relates = [onto.Relation { verb = "opera_sobre", target = onto.subj_ref("pedido") }]
}

adaptador_postgres_pedidos = onto.Subject("adaptador_postgres_pedidos") {
    locale = "es"
    term_kind = "behavior"
    title = "Adaptador PostgreSQL de Pedidos"
    statement = "Implementa el puerto de salida de persistencia de pedidos sobre PostgreSQL."
    plays = [onto.arch_ref("adaptador")]
    relates = [onto.Relation { verb = "persiste", target = onto.subj_ref("pedido") }]
}
