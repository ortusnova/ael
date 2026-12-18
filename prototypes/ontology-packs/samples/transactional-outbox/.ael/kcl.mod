[package]
name = "sample_transactional_outbox"
edition = "v0.13.3"
version = "0.1.0"

[dependencies]
ael = { path = ".gen/ael" }
packs = { path = ".gen/packs" }
onto = { path = ".vendor/kernel" }
arch_packs = { path = ".vendor/packs" }

[ael]
packs = []
