#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$TMP/.ael/.vendor"
git -C "$TMP" init -q
cp -r "$ROOT/kernel" "$TMP/.ael/.vendor/kernel"
cp -r "$ROOT/packs" "$TMP/.ael/.vendor/packs"
cp -r "$ROOT/examples" "$TMP/.ael/.vendor/examples"

cat << 'EOF' > "$TMP/.ael/kcl.mod"
[package]
name = "verify_onto"
edition = "v0.13.3"
version = "0.1.0"

[dependencies]
ael = { path = ".gen/ael" }
onto = { path = ".vendor/kernel" }
packs = { path = ".vendor/packs" }
examples = { path = ".vendor/examples" }
EOF

cat << 'EOF' > "$TMP/.ael/verify.k"
import ael
import onto
import packs.structure.layered_core
import packs.structure.hexagonal
import packs.structure.clean_onion
import packs.structure.vertical_slice
import packs.structure.functional_core
import packs.structure.modular_monolith
import packs.structure.microkernel
import packs.data.data_triad
import packs.data.ddd_tactical
import packs.data.active_record
import packs.data.cqrs
import packs.data.event_sourcing
import packs.wiring.di_boundaries
import packs.flow.transactional_outbox
import packs.flow.idempotent_inbox
import packs.flow.saga
import packs.flow.pipes_and_filters
import packs.flow.eip_messaging
import packs.flow.anti_corruption_layer
import packs.flow.strangler_fig
import packs.client_runtime.mvu_udf
import packs.client_runtime.mvvm
import packs.client_runtime.bff
import packs.client_runtime.ecs
import packs.client_runtime.actor_supervision
import examples.ao_layered_outbox
import examples.spanish_hexagonal
import examples.vertical_slice_cqrs

ael.Component("verify_placeholder") {
    external = True
    title = "Verify Placeholder"
    statement = "Placeholder component to exercise KCL compilation of ontology kernel, 25 packs, and 3 examples."
}
EOF

ael --no-daemon --root "$TMP" check
