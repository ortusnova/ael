[package]
name = "sample_showcase_ao_layered_outbox"
edition = "v0.13.3"
version = "0.1.0"

[dependencies]
ael = { path = ".gen/ael" }
packs = { path = ".gen/packs" }
onto = { path = ".vendor/kernel" }
arch_packs = { path = ".vendor/packs" }

[ael]
packs = ["security"]
