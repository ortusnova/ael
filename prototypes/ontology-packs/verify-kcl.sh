#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

verify_workspace() {
    local name="$1"
    local entry_k="$2"
    local extra_packs="${3:-}"
    local ws="$TMP/$name"

    mkdir -p "$ws/.ael/.vendor"
    git -C "$ws" init -q
    cp -r "$ROOT/kernel" "$ws/.ael/.vendor/kernel"
    cp -r "$ROOT/packs" "$ws/.ael/.vendor/packs"

    # Point vendored kcl.mod files at .gen/ael inside the isolated AEL workspace
    sed -i 's|../../../schema/ael|../../.gen/ael|g' "$ws/.ael/.vendor/kernel/kcl.mod" "$ws/.ael/.vendor/packs/kcl.mod"

    cat << EOF > "$ws/.ael/kcl.mod"
[package]
name = "verify_${name}"
edition = "v0.13.3"
version = "0.1.0"

[dependencies]
ael = { path = ".gen/ael" }
packs = { path = ".gen/packs" }
onto = { path = ".vendor/kernel" }
arch_packs = { path = ".vendor/packs" }

[ael]
packs = [${extra_packs}]
EOF

    printf '%s\n' "$entry_k" > "$ws/.ael/main.k"

    echo "=== Verifying: $name ==="
    ael --no-daemon --root "$ws" check --strict
}

# 1. Compile all 25 style packs together
ALL_PACKS_K=$(cat << 'EOF'
import ael
import onto
import arch_packs.structure.layered_core
import arch_packs.structure.hexagonal
import arch_packs.structure.clean_onion
import arch_packs.structure.vertical_slice
import arch_packs.structure.functional_core
import arch_packs.structure.modular_monolith
import arch_packs.structure.microkernel
import arch_packs.data.data_triad
import arch_packs.data.ddd_tactical
import arch_packs.data.active_record
import arch_packs.data.cqrs
import arch_packs.data.event_sourcing
import arch_packs.wiring.di_boundaries
import arch_packs.flow.transactional_outbox
import arch_packs.flow.idempotent_inbox
import arch_packs.flow.saga
import arch_packs.flow.pipes_and_filters
import arch_packs.flow.eip_messaging
import arch_packs.flow.anti_corruption_layer
import arch_packs.flow.strangler_fig
import arch_packs.client_runtime.mvu_udf
import arch_packs.client_runtime.mvvm
import arch_packs.client_runtime.bff
import arch_packs.client_runtime.ecs
import arch_packs.client_runtime.actor_supervision
import arch_packs.layout.anti_sprawl
import arch_packs.layout.package_by_layer
import arch_packs.layout.package_by_feature
import arch_packs.layout.modular_tree
import arch_packs.layout.hexagonal_tree
import arch_packs.layout.test_pairing

ael.Component("verify_all_packs") {
    external = True
    title = "Verify All 31 Packs"
    statement = "Exercises KCL compilation of kernel/ and all 31 arch_packs modules across 6 axes against real AEL 0.3.0."
}
EOF
)
verify_workspace "all_31_packs" "$ALL_PACKS_K" ""

# 2. Compile each real AEL 0.3.0 + Path 1 example workspace end-to-end!
verify_workspace "example_ao_layered_outbox" "$(cat "$ROOT/examples/ao_layered_outbox.k")" '"security"'
verify_workspace "example_spanish_hexagonal" "$(cat "$ROOT/examples/spanish_hexagonal.k")" ""
verify_workspace "example_vertical_slice_cqrs" "$(cat "$ROOT/examples/vertical_slice_cqrs.k")" ""

echo "ALL VERIFICATIONS PASSED!"
