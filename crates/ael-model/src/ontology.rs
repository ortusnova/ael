//! Additive Path 1 Ontology, Composable Pattern Packs, Effective-Rule Expansion, and Diffs.
//!
//! Pure-Rust, WASM-safe model shared across `ael-kcl`, `ael-engine`, `ael-cli`, and `ael-wasm`.
//! Zero KCL, AST, or Git dependencies — preserves `ael_model`'s pure-leaf invariant.

use std::collections::{BTreeMap, BTreeSet};

use serde::{Deserialize, Serialize};
use serde_json::Value;

use crate::entity::{EntityBody, EntityKind};
use crate::SourceLoc;
use crate::workspace::Workspace;

// ============================================================================
// Raw KCL Lowering Types (Stored on `Workspace.ontology`)
// ============================================================================

/// Reference decoded from either core `ael.Ref` (`component`, `interface`, ...) or `onto.OntoRef`.
#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawOntoRef {
    #[serde(default)]
    pub kind: String,
    #[serde(default)]
    pub id: String,
}

impl RawOntoRef {
    #[must_use]
    pub fn canonical_key(&self) -> String {
        if self.kind.is_empty() {
            self.id.clone()
        } else {
            format!("{}.{}", self.kind, self.id)
        }
    }
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawRelation {
    #[serde(default)]
    pub verb: String,
    #[serde(default)]
    pub target: RawOntoRef,
    #[serde(default)]
    pub cardinality: Option<String>,
    #[serde(default)]
    pub via: Option<String>,
    #[serde(default)]
    pub note: Option<String>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawAnchor {
    #[serde(default)]
    pub kind: String,
    #[serde(default)]
    pub name: Option<String>,
    #[serde(default)]
    pub file: Option<String>,
    #[serde(default)]
    pub path: Option<String>,
    #[serde(default)]
    pub tag: Option<String>,
    #[serde(default)]
    pub purpose: Option<String>,
}

impl RawAnchor {
    #[must_use]
    pub fn display_label(&self) -> String {
        if let Some(name) = self.name.as_deref().filter(|s| !s.is_empty()) {
            if let Some(file) = self.file.as_deref().filter(|s| !s.is_empty()) {
                return format!("{name} ({file})");
            }
            return name.to_owned();
        }
        if let Some(path) = self.path.as_deref().filter(|s| !s.is_empty()) {
            return path.to_owned();
        }
        if let Some(tag) = self.tag.as_deref().filter(|s| !s.is_empty()) {
            return format!("@ael-label {tag}");
        }
        self.kind.clone()
    }
}

fn de_vec<'de, D, T>(deserializer: D) -> Result<Vec<T>, D::Error>
where
    D: serde::Deserializer<'de>,
    T: Deserialize<'de>,
{
    Ok(Option::<Vec<T>>::deserialize(deserializer)?.unwrap_or_default())
}

fn de_map<'de, D, V>(deserializer: D) -> Result<BTreeMap<String, V>, D::Error>
where
    D: serde::Deserializer<'de>,
    V: Deserialize<'de>,
{
    Ok(Option::<BTreeMap<String, V>>::deserialize(deserializer)?.unwrap_or_default())
}

fn de_bool<'de, D>(deserializer: D) -> Result<bool, D::Error>
where
    D: serde::Deserializer<'de>,
{
    Ok(Option::<bool>::deserialize(deserializer)?.unwrap_or(false))
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawTerm {
    #[serde(default)]
    pub id: String,
    #[serde(default)]
    pub term_kind: String,
    #[serde(default)]
    pub title: String,
    #[serde(default)]
    pub statement: String,
    #[serde(default)]
    pub description: Option<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub avoid: Vec<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub scope: Vec<RawOntoRef>,
    #[serde(default)]
    pub locale: Option<String>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawArchetype {
    #[serde(flatten)]
    pub term: RawTerm,
    #[serde(default)]
    pub extends: Option<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub applies_to_ael: Vec<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub default_traits: Vec<RawOntoRef>,
    #[serde(default)]
    pub pack: Option<String>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawTrait {
    #[serde(default)]
    pub id: String,
    #[serde(default)]
    pub title: String,
    #[serde(default)]
    pub statement: String,
    #[serde(default, deserialize_with = "de_vec")]
    pub applies_to: Vec<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub implies: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub requires: Vec<RawOntoRef>,
    #[serde(default)]
    pub pack: Option<String>,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
pub struct RawPlay {
    #[serde(default)]
    pub target: RawOntoRef,
    #[serde(default)]
    pub id: String,
    #[serde(default, deserialize_with = "de_vec")]
    pub roles: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub traits: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub patterns: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub relates: Vec<RawRelation>,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
pub struct RawDatum {
    #[serde(flatten)]
    pub term: RawTerm,
    #[serde(default)]
    pub owner: Option<RawOntoRef>,
    #[serde(default)]
    pub state: Option<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub roles: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub traits: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub patterns: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub relates: Vec<RawRelation>,
    #[serde(default, deserialize_with = "de_map")]
    pub overrides: BTreeMap<String, Value>,
    #[serde(default, deserialize_with = "de_vec")]
    pub code: Vec<RawAnchor>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawUnit {
    #[serde(flatten)]
    pub term: RawTerm,
    #[serde(default)]
    pub in_component: RawOntoRef,
    #[serde(default, deserialize_with = "de_vec")]
    pub roles: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub traits: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub patterns: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub relates: Vec<RawRelation>,
    #[serde(default, deserialize_with = "de_vec")]
    pub operations: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub preserves: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub code: Vec<RawAnchor>,
    #[serde(default, deserialize_with = "de_vec")]
    pub verified_by: Vec<RawAnchor>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawSignal {
    #[serde(flatten)]
    pub term: RawTerm,
    #[serde(default)]
    pub owner: Option<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub roles: Vec<RawOntoRef>,
    #[serde(default)]
    pub payload: Option<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub traits: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub patterns: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub relates: Vec<RawRelation>,
    #[serde(default, deserialize_with = "de_vec")]
    pub code: Vec<RawAnchor>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawPattern {
    #[serde(default)]
    pub id: String,
    #[serde(default)]
    pub title: String,
    #[serde(default)]
    pub statement: String,
    #[serde(default, deserialize_with = "de_vec")]
    pub applies_to: Vec<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub composes_traits: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub enforces_rules: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub enforces_pipelines: Vec<RawOntoRef>,
    #[serde(default)]
    pub pack: Option<String>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawSelector {
    #[serde(default, deserialize_with = "de_vec")]
    pub archetypes: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub traits: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub term_kinds: Vec<String>,
    #[serde(default, deserialize_with = "de_bool")]
    pub other_instance: bool,
    #[serde(default, deserialize_with = "de_bool")]
    pub same_owner: bool,
    #[serde(default)]
    pub in_container_archetype: Option<RawOntoRef>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawCompanionRequirement {
    #[serde(default)]
    pub role: RawOntoRef,
    #[serde(default)]
    pub relation: Option<String>,
    #[serde(default)]
    pub in_container: Option<RawOntoRef>,
    #[serde(default)]
    pub cardinality: Option<String>,
    #[serde(default)]
    pub note: Option<String>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawEdgeConstraint {
    #[serde(default)]
    pub predicate: String,
    #[serde(default)]
    pub target: RawSelector,
    #[serde(default)]
    pub reason: String,
    #[serde(default, deserialize_with = "de_vec")]
    pub per: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub patterns: Vec<String>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawRouteConstraint {
    #[serde(default)]
    pub destination: RawSelector,
    #[serde(default, deserialize_with = "de_vec")]
    pub via: Vec<RawOntoRef>,
    #[serde(default)]
    pub predicate: String,
    #[serde(default)]
    pub reason: String,
    #[serde(default, deserialize_with = "de_vec")]
    pub per: Vec<RawOntoRef>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawExclusiveCapability {
    #[serde(default)]
    pub predicate: String,
    #[serde(default, deserialize_with = "de_vec")]
    pub only_in: Vec<RawOntoRef>,
    #[serde(default)]
    pub reason: String,
    #[serde(default, deserialize_with = "de_vec")]
    pub per: Vec<RawOntoRef>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawRule {
    #[serde(default)]
    pub id: String,
    #[serde(default)]
    pub title: String,
    #[serde(default)]
    pub statement: String,
    #[serde(default)]
    pub severity: String,
    #[serde(default, deserialize_with = "de_vec")]
    pub per: Vec<RawOntoRef>,
    #[serde(default)]
    pub for_each: RawSelector,
    #[serde(default, deserialize_with = "de_vec")]
    pub requires: Vec<RawCompanionRequirement>,
    #[serde(default, deserialize_with = "de_vec")]
    pub allows: Vec<RawEdgeConstraint>,
    #[serde(default, deserialize_with = "de_vec")]
    pub forbids: Vec<RawEdgeConstraint>,
    #[serde(default, deserialize_with = "de_vec")]
    pub must_route_through: Vec<RawRouteConstraint>,
    #[serde(default, deserialize_with = "de_vec")]
    pub exclusive: Vec<RawExclusiveCapability>,
    #[serde(default, deserialize_with = "de_bool")]
    pub acyclic: bool,
    #[serde(default, deserialize_with = "de_bool")]
    pub closed: bool,
    #[serde(default)]
    pub pack: Option<String>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawStage {
    #[serde(default)]
    pub id: String,
    #[serde(default)]
    pub actor: RawOntoRef,
    #[serde(default)]
    pub boundary: Option<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub consumes: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub produces: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub must_co_occur: Vec<String>,
    #[serde(default)]
    pub compensation: Option<String>,
    #[serde(default)]
    pub guarantees: Option<String>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawPipeline {
    #[serde(default)]
    pub id: String,
    #[serde(default)]
    pub title: String,
    #[serde(default)]
    pub statement: String,
    #[serde(default, deserialize_with = "de_map")]
    pub participants: BTreeMap<String, RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub stages: Vec<RawStage>,
    #[serde(default, deserialize_with = "de_vec")]
    pub forbid_shortcuts: Vec<RawEdgeConstraint>,
    #[serde(default, deserialize_with = "de_vec")]
    pub required_verifiers: Vec<String>,
    #[serde(default)]
    pub pack: Option<String>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawBindPipeline {
    #[serde(default)]
    pub flow: RawOntoRef,
    #[serde(default)]
    pub id: String,
    #[serde(default)]
    pub follows: RawOntoRef,
    #[serde(default, deserialize_with = "de_map")]
    pub bindings: BTreeMap<String, RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub preserves: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub verified_by: Vec<RawAnchor>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawNamingPolicy {
    #[serde(default)]
    pub id: String,
    #[serde(default)]
    pub stack: String,
    #[serde(default)]
    pub title: Option<String>,
    #[serde(default)]
    pub statement: Option<String>,
    #[serde(default, deserialize_with = "de_bool")]
    pub derive_from_avoid: bool,
    #[serde(default, deserialize_with = "de_vec")]
    pub check_targets: Vec<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub scope: Vec<RawOntoRef>,
    #[serde(default, deserialize_with = "de_vec")]
    pub allow_stems: Vec<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub forbid_stems: Vec<String>,
    #[serde(default, deserialize_with = "de_map")]
    pub case_rules: BTreeMap<String, String>,
    #[serde(default)]
    pub pack: Option<String>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawSlot {
    #[serde(default)]
    pub id: Option<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub archetypes: Vec<RawOntoRef>,
    #[serde(default)]
    pub path_template: Option<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub symbol_templates: Vec<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub exports: Vec<String>,
    #[serde(default)]
    pub vocabulary: String,
    #[serde(default, deserialize_with = "de_vec")]
    pub companions: Vec<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub asset_globs: Vec<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub require_annotations: Vec<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub forbid_annotations: Vec<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub forbid_methods: Vec<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub forbid_imports: Vec<String>,
    #[serde(default)]
    pub companion_test_template: Option<String>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawLayout {
    #[serde(default)]
    pub component: RawOntoRef,
    #[serde(default)]
    pub id: String,
    #[serde(default)]
    pub follows: Option<String>,
    #[serde(default)]
    pub naming_policy: Option<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub slots: Vec<RawSlot>,
    #[serde(default, deserialize_with = "de_bool")]
    pub strict_tree: bool,
    #[serde(default, deserialize_with = "de_vec")]
    pub forbid_paths: Vec<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub public_entrypoints: Vec<String>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawLayoutPattern {
    #[serde(default)]
    pub id: String,
    #[serde(default)]
    pub title: String,
    #[serde(default)]
    pub statement: String,
    #[serde(default, deserialize_with = "de_vec")]
    pub slots: Vec<RawSlot>,
    #[serde(default, deserialize_with = "de_bool")]
    pub strict_tree: bool,
    #[serde(default, deserialize_with = "de_vec")]
    pub forbid_paths: Vec<String>,
    #[serde(default, deserialize_with = "de_vec")]
    pub public_entrypoint_templates: Vec<String>,
    #[serde(default)]
    pub naming_policy: Option<RawNamingPolicy>,
    #[serde(default)]
    pub pack: Option<String>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RawRealization {
    #[serde(default)]
    pub id: String,
    #[serde(default)]
    pub stack: String,
    #[serde(default)]
    pub target_archetype: RawOntoRef,
    #[serde(default, deserialize_with = "de_vec")]
    pub when_traits: Vec<RawOntoRef>,
    #[serde(default)]
    pub in_component: Option<RawOntoRef>,
    #[serde(default)]
    pub slot: RawSlot,
    #[serde(default)]
    pub statement: Option<String>,
}

/// Complete lowered Path 1 ontology model attached to `Workspace`.
#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
pub struct OntologyModel {
    pub terms: Vec<RawTerm>,
    pub archetypes: Vec<RawArchetype>,
    pub traits: Vec<RawTrait>,
    pub plays: Vec<RawPlay>,
    pub datums: Vec<RawDatum>,
    pub units: Vec<RawUnit>,
    pub signals: Vec<RawSignal>,
    pub patterns: Vec<RawPattern>,
    pub rules: Vec<RawRule>,
    pub pipelines: Vec<RawPipeline>,
    pub bind_pipelines: Vec<RawBindPipeline>,
    pub naming_policies: Vec<RawNamingPolicy>,
    pub layouts: Vec<RawLayout>,
    pub layout_patterns: Vec<RawLayoutPattern>,
    pub realizations: Vec<RawRealization>,
    /// Source file + 1-based line for ontology declarations keyed by canonical `<kind>.<id>`
    /// (e.g. `datum.story`, `signal.approval_committed`, `unit.work_repo`, `rule.foo`).
    #[serde(default)]
    pub locs: BTreeMap<String, SourceLoc>,
}

impl OntologyModel {
    #[must_use]
    pub fn is_empty(&self) -> bool {
        self.terms.is_empty()
            && self.archetypes.is_empty()
            && self.traits.is_empty()
            && self.plays.is_empty()
            && self.datums.is_empty()
            && self.units.is_empty()
            && self.signals.is_empty()
            && self.patterns.is_empty()
            && self.rules.is_empty()
            && self.pipelines.is_empty()
            && self.bind_pipelines.is_empty()
            && self.naming_policies.is_empty()
            && self.layouts.is_empty()
            && self.layout_patterns.is_empty()
            && self.realizations.is_empty()
    }
}

// ============================================================================
// Wire DTOs for Workbench UI (`OntologyReport` & `OntologyDiffReport`)
// ============================================================================

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoRelationDto {
    pub verb: String,
    pub target_kind: String,
    pub target_id: String,
    pub target_key: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub cardinality: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub via: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub note: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoTermDto {
    pub id: String,
    /// `"term" | "archetype" | "datum" | "unit" | "signal"`
    pub origin: String,
    /// `"concept" | "container" | "data" | "behavior" | "contract" | "signal"`
    pub term_kind: String,
    pub title: String,
    pub statement: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub description: Option<String>,
    pub avoid: Vec<String>,
    pub derived_avoid_stems: Vec<String>,
    pub scope: Vec<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub locale: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub pack: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoArchetypeDto {
    pub id: String,
    pub term_kind: String,
    pub title: String,
    pub statement: String,
    pub avoid: Vec<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub extends: Option<String>,
    pub applies_to_ael: Vec<String>,
    pub default_traits: Vec<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub pack: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub locale: Option<String>,
    /// Core AEL entity keys (e.g. `component.ael_model`) and ontology units playing this archetype.
    pub played_by: Vec<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoTraitDto {
    pub id: String,
    pub title: String,
    pub statement: String,
    pub applies_to: Vec<String>,
    pub implies: Vec<String>,
    pub requires: Vec<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub pack: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoPlayDto {
    pub target_key: String,
    pub target_kind: String,
    pub target_id: String,
    pub roles: Vec<String>,
    pub effective_roles: Vec<String>,
    pub traits: Vec<String>,
    pub patterns: Vec<String>,
    pub relates: Vec<OntoRelationDto>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoDatumDto {
    pub id: String,
    pub title: String,
    pub statement: String,
    pub avoid: Vec<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub locale: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub owner: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub state: Option<String>,
    pub roles: Vec<String>,
    pub traits: Vec<String>,
    pub effective_traits: Vec<String>,
    pub patterns: Vec<String>,
    pub relates: Vec<OntoRelationDto>,
    pub code: Vec<String>,
    pub override_notes: Vec<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct DatumTriadRowDto {
    pub datum_id: String,
    pub title: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub owner: Option<String>,
    pub has_data_class: bool,
    pub has_wire_format: bool,
    pub has_disk_format: bool,
    pub has_data_mapper: bool,
    pub append_only: bool,
    pub other_traits: Vec<String>,
    pub override_notes: Vec<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoUnitDto {
    pub id: String,
    pub title: String,
    pub statement: String,
    pub avoid: Vec<String>,
    pub in_component: String,
    pub roles: Vec<String>,
    pub traits: Vec<String>,
    pub patterns: Vec<String>,
    pub relates: Vec<OntoRelationDto>,
    pub operations: Vec<String>,
    pub preserves: Vec<String>,
    pub code: Vec<String>,
    pub verified_by: Vec<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoSignalDto {
    pub id: String,
    pub title: String,
    pub statement: String,
    pub avoid: Vec<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub owner: Option<String>,
    pub roles: Vec<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub payload: Option<String>,
    pub traits: Vec<String>,
    pub patterns: Vec<String>,
    pub relates: Vec<OntoRelationDto>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoPatternDto {
    pub id: String,
    pub title: String,
    pub statement: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub pack: Option<String>,
    pub composes_traits: Vec<String>,
    pub enforces_rules: Vec<String>,
    pub enforces_pipelines: Vec<String>,
    pub applied_to: Vec<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct DerivedRuleEdgeDto {
    pub rule_id: String,
    pub source_key: String,
    pub target_key: String,
    pub predicate: String,
    /// `"forbid" | "allow" | "exclusive_forbid"`
    pub effect: String,
    pub reason: String,
    pub per: Vec<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoRuleClauseDto {
    /// `"requires" | "allows" | "forbids" | "must_route_through" | "exclusive" | "acyclic"`
    pub kind: String,
    pub predicate: String,
    pub targets: Vec<String>,
    pub via_or_only_in: Vec<String>,
    pub reason: String,
    pub per: Vec<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoRuleDto {
    pub id: String,
    pub title: String,
    pub statement: String,
    pub severity: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub pack: Option<String>,
    pub per: Vec<String>,
    pub for_each_archetypes: Vec<String>,
    pub for_each_traits: Vec<String>,
    pub matched_entities: Vec<String>,
    pub clauses: Vec<OntoRuleClauseDto>,
    pub derived_edges: Vec<DerivedRuleEdgeDto>,
    pub acyclic: bool,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct ArchetypeMatrixCellDto {
    pub from_archetype: String,
    pub to_archetype: String,
    /// `"forbid" | "allow" | "exclusive" | "require"`
    pub relation: String,
    pub predicate: String,
    pub rule_id: String,
    pub reason: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoPipelineStageDto {
    pub id: String,
    pub actor_archetype: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub boundary: Option<String>,
    pub consumes: Vec<String>,
    pub produces: Vec<String>,
    pub must_co_occur: Vec<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub compensation: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub guarantees: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoPipelineDto {
    pub id: String,
    pub title: String,
    pub statement: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub pack: Option<String>,
    pub participants: BTreeMap<String, String>,
    pub stages: Vec<OntoPipelineStageDto>,
    pub forbid_shortcuts: Vec<String>,
    pub required_verifiers: Vec<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoBoundPipelineDto {
    pub flow_key: String,
    pub flow_id: String,
    pub follows: String,
    pub bindings: BTreeMap<String, String>,
    pub preserves: Vec<String>,
    pub verified_by: Vec<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoNamingPolicyDto {
    pub id: String,
    pub stack: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub title: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub statement: Option<String>,
    pub derive_from_avoid: bool,
    pub check_targets: Vec<String>,
    pub scope: Vec<String>,
    pub allow_stems: Vec<String>,
    pub forbid_stems: Vec<String>,
    pub case_rules: BTreeMap<String, String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub pack: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoSlotDto {
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub id: Option<String>,
    pub archetypes: Vec<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub path_template: Option<String>,
    pub symbol_templates: Vec<String>,
    pub exports: Vec<String>,
    pub vocabulary: String,
    pub companions: Vec<String>,
    pub asset_globs: Vec<String>,
    pub require_annotations: Vec<String>,
    pub forbid_annotations: Vec<String>,
    pub forbid_methods: Vec<String>,
    pub forbid_imports: Vec<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoLayoutDto {
    pub component_key: String,
    pub component_id: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub follows: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub naming_policy: Option<String>,
    pub strict_tree: bool,
    pub forbid_paths: Vec<String>,
    pub public_entrypoints: Vec<String>,
    pub slots: Vec<OntoSlotDto>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoLayoutPatternDto {
    pub id: String,
    pub title: String,
    pub statement: String,
    pub strict_tree: bool,
    pub forbid_paths: Vec<String>,
    pub public_entrypoint_templates: Vec<String>,
    pub slots: Vec<OntoSlotDto>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub pack: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntoRealizationDto {
    pub id: String,
    pub stack: String,
    pub target_archetype: String,
    pub when_traits: Vec<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub in_component: Option<String>,
    pub slot: OntoSlotDto,
}

/// Complete Workbench report for Path 1 Ontology, Style Packs, Rules, Pipelines, and Layouts.
#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntologyReport {
    pub has_data: bool,
    pub terms: Vec<OntoTermDto>,
    pub archetypes: Vec<OntoArchetypeDto>,
    pub traits: Vec<OntoTraitDto>,
    pub plays: Vec<OntoPlayDto>,
    pub datums: Vec<OntoDatumDto>,
    pub triad_matrix: Vec<DatumTriadRowDto>,
    pub units: Vec<OntoUnitDto>,
    pub signals: Vec<OntoSignalDto>,
    pub patterns: Vec<OntoPatternDto>,
    pub rules: Vec<OntoRuleDto>,
    pub derived_edges: Vec<DerivedRuleEdgeDto>,
    pub archetype_matrix: Vec<ArchetypeMatrixCellDto>,
    pub pipelines: Vec<OntoPipelineDto>,
    pub bound_pipelines: Vec<OntoBoundPipelineDto>,
    pub naming_policies: Vec<OntoNamingPolicyDto>,
    pub layouts: Vec<OntoLayoutDto>,
    pub layout_patterns: Vec<OntoLayoutPatternDto>,
    pub realizations: Vec<OntoRealizationDto>,
    /// Source locations for ontology declarations keyed by canonical `<kind>.<id>`.
    #[serde(default)]
    pub locs: BTreeMap<String, SourceLoc>,
}

// ============================================================================
// Effective-Boundary Ontology Diff DTOs (`OntologyDiffReport`)
// ============================================================================

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct EffectiveForbidEdgeDto {
    pub source_key: String,
    pub target_key: String,
    /// `"explicit"` or `"rule.<rule_id>"`
    pub origin: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct RehomedForbidDto {
    pub source_key: String,
    pub target_key: String,
    pub from_origin: String,
    pub to_rule_id: String,
    pub reason: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntologyDiffEntryDto {
    /// `"added" | "removed" | "amended"`
    pub change: String,
    /// `"term" | "archetype" | "datum" | "unit" | "signal" | "rule" | "pipeline" | "layout" | "naming_policy" | "play"`
    pub kind: String,
    pub id: String,
    pub title: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub detail: Option<String>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
#[cfg_attr(feature = "schema", derive(schemars::JsonSchema))]
pub struct OntologyDiffReport {
    pub has_changes: bool,
    pub base_explicit_forbids: usize,
    pub head_explicit_forbids: usize,
    pub base_rule_derived_forbids: usize,
    pub head_rule_derived_forbids: usize,
    pub rehomed_forbids: Vec<RehomedForbidDto>,
    pub dropped_effective_forbids: Vec<EffectiveForbidEdgeDto>,
    pub added_effective_forbids: Vec<EffectiveForbidEdgeDto>,
    pub entries: Vec<OntologyDiffEntryDto>,
}

// ============================================================================
// Normalization, Rule Expansion & Diff Engine
// ============================================================================

/// Normalize a glossary `avoid` phrase (e.g. `"project context"`, `"db_helper"`) into
/// `PascalCase`, `snake_case`, and `kebab-case` identifier stems.
#[must_use]
pub fn derive_avoid_stems(phrases: &[String]) -> Vec<String> {
    let mut stems = BTreeSet::new();
    for phrase in phrases {
        let words: Vec<String> = phrase
            .split(|c: char| !c.is_alphanumeric())
            .filter(|w| !w.is_empty())
            .map(str::to_lowercase)
            .collect();
        if words.is_empty() {
            continue;
        }
        let snake = words.join("_");
        let kebab = words.join("-");
        let pascal: String = words
            .iter()
            .map(|w| {
                let mut chars = w.chars();
                match chars.next() {
                    Some(first) => first.to_uppercase().collect::<String>() + chars.as_str(),
                    None => String::new(),
                }
            })
            .collect();
        stems.insert(pascal);
        stems.insert(snake);
        if words.len() > 1 {
            stems.insert(kebab);
        }
    }
    stems.into_iter().collect()
}

fn convert_relation(r: &RawRelation) -> OntoRelationDto {
    OntoRelationDto {
        verb: r.verb.clone(),
        target_kind: r.target.kind.clone(),
        target_id: r.target.id.clone(),
        target_key: r.target.canonical_key(),
        cardinality: r.cardinality.clone(),
        via: r.via.clone(),
        note: r.note.clone(),
    }
}

fn convert_slot(s: &RawSlot) -> OntoSlotDto {
    let mut companions = s.companions.clone();
    if let Some(t) = &s.companion_test_template
        && !t.is_empty()
        && !companions.contains(t)
    {
        companions.push(t.clone());
    }
    OntoSlotDto {
        id: s.id.clone(),
        archetypes: s.archetypes.iter().map(|r| r.id.clone()).collect(),
        path_template: s.path_template.clone(),
        symbol_templates: s.symbol_templates.clone(),
        exports: s.exports.clone(),
        vocabulary: if s.vocabulary.is_empty() {
            "open".to_owned()
        } else {
            s.vocabulary.clone()
        },
        companions,
        asset_globs: s.asset_globs.clone(),
        require_annotations: s.require_annotations.clone(),
        forbid_annotations: s.forbid_annotations.clone(),
        forbid_methods: s.forbid_methods.clone(),
        forbid_imports: s.forbid_imports.clone(),
    }
}

impl OntologyReport {
    /// Project a compiled `Workspace` (core AEL graph + additive `Workspace.ontology`)
    /// into the typed Workbench `OntologyReport`, including transitive trait/role
    /// resolution and quantified `onto.Rule` expansion.
    #[must_use]
    pub fn from_workspace(ws: &Workspace) -> Self {
        let model = &ws.ontology;
        if model.is_empty() {
            return Self::default();
        }

        // 1. Index archetypes (inheritance) and traits (transitivity)
        let arch_by_id: BTreeMap<&str, &RawArchetype> = model
            .archetypes
            .iter()
            .map(|a| (a.term.id.as_str(), a))
            .collect();
        let trait_by_id: BTreeMap<&str, &RawTrait> =
            model.traits.iter().map(|t| (t.id.as_str(), t)).collect();
        let pattern_by_id: BTreeMap<&str, &RawPattern> =
            model.patterns.iter().map(|p| (p.id.as_str(), p)).collect();

        let expand_roles = |direct: &[String]| -> Vec<String> {
            let mut out = BTreeSet::new();
            let mut stack: Vec<String> = direct.to_vec();
            while let Some(id) = stack.pop() {
                if out.insert(id.clone())
                    && let Some(a) = arch_by_id.get(id.as_str())
                    && let Some(parent) = &a.extends
                    && !parent.id.is_empty()
                {
                    stack.push(parent.id.clone());
                }
            }
            out.into_iter().collect()
        };

        let expand_traits = |direct_traits: &[String], patterns: &[String]| -> Vec<String> {
            let mut out = BTreeSet::new();
            let mut stack: Vec<String> = direct_traits.to_vec();
            for pat_id in patterns {
                if let Some(pat) = pattern_by_id.get(pat_id.as_str()) {
                    for tr in &pat.composes_traits {
                        stack.push(tr.id.clone());
                    }
                }
            }
            while let Some(id) = stack.pop() {
                if out.insert(id.clone())
                    && let Some(t) = trait_by_id.get(id.as_str())
                {
                    for imp in &t.implies {
                        stack.push(imp.id.clone());
                    }
                }
            }
            out.into_iter().collect()
        };

        // 2. Merge `onto.Play` blocks by target key
        let mut merged_plays: BTreeMap<String, OntoPlayDto> = BTreeMap::new();
        for play in &model.plays {
            let target_key = play.target.canonical_key();
            let entry = merged_plays
                .entry(target_key.clone())
                .or_insert_with(|| OntoPlayDto {
                    target_key: target_key.clone(),
                    target_kind: play.target.kind.clone(),
                    target_id: play.target.id.clone(),
                    roles: Vec::new(),
                    effective_roles: Vec::new(),
                    traits: Vec::new(),
                    patterns: Vec::new(),
                    relates: Vec::new(),
                });
            for r in &play.roles {
                if !entry.roles.contains(&r.id) {
                    entry.roles.push(r.id.clone());
                }
            }
            for t in &play.traits {
                if !entry.traits.contains(&t.id) {
                    entry.traits.push(t.id.clone());
                }
            }
            for p in &play.patterns {
                if !entry.patterns.contains(&p.id) {
                    entry.patterns.push(p.id.clone());
                }
            }
            for rel in &play.relates {
                entry.relates.push(convert_relation(rel));
            }
        }
        for play in merged_plays.values_mut() {
            play.effective_roles = expand_roles(&play.roles);
            play.traits = expand_traits(&play.traits, &play.patterns);
        }

        // Build component parent-child map so container-level plays can inform subtree rules
        let mut children_of: BTreeMap<String, Vec<String>> = BTreeMap::new();
        for entity in ws.graph.entities.values() {
            if let EntityBody::Component(spec) = &entity.body
                && let Some(parent) = &spec.parent
            {
                children_of
                    .entry(parent.key().to_string())
                    .or_default()
                    .push(entity.key.to_string());
            }
        }

        // Track played_by per archetype and applied_to per pattern
        let mut played_by: BTreeMap<String, BTreeSet<String>> = BTreeMap::new();
        let mut pattern_applied_to: BTreeMap<String, BTreeSet<String>> = BTreeMap::new();
        for play in merged_plays.values() {
            for role in &play.effective_roles {
                played_by
                    .entry(role.clone())
                    .or_default()
                    .insert(play.target_key.clone());
            }
            for pat in &play.patterns {
                pattern_applied_to
                    .entry(pat.clone())
                    .or_default()
                    .insert(play.target_key.clone());
            }
        }
        for unit in &model.units {
            let ukey = format!("unit.{}", unit.term.id);
            let roles: Vec<String> = unit.roles.iter().map(|r| r.id.clone()).collect();
            for role in expand_roles(&roles) {
                played_by.entry(role).or_default().insert(ukey.clone());
            }
            for pat in &unit.patterns {
                pattern_applied_to
                    .entry(pat.id.clone())
                    .or_default()
                    .insert(ukey.clone());
            }
        }
        for datum in &model.datums {
            let dkey = format!("datum.{}", datum.term.id);
            let roles: Vec<String> = datum.roles.iter().map(|r| r.id.clone()).collect();
            for role in expand_roles(&roles) {
                played_by.entry(role).or_default().insert(dkey.clone());
            }
            for pat in &datum.patterns {
                pattern_applied_to
                    .entry(pat.id.clone())
                    .or_default()
                    .insert(dkey.clone());
            }
        }

        // 3. Build unified Layer 0 Glossary (`terms`)
        let mut terms: Vec<OntoTermDto> = Vec::new();
        for t in &model.terms {
            terms.push(OntoTermDto {
                id: t.id.clone(),
                origin: "term".to_owned(),
                term_kind: if t.term_kind.is_empty() {
                    "concept".to_owned()
                } else {
                    t.term_kind.clone()
                },
                title: t.title.clone(),
                statement: t.statement.clone(),
                description: t.description.clone(),
                avoid: t.avoid.clone(),
                derived_avoid_stems: derive_avoid_stems(&t.avoid),
                scope: t.scope.iter().map(RawOntoRef::canonical_key).collect(),
                locale: t.locale.clone(),
                pack: None,
            });
        }
        for a in &model.archetypes {
            terms.push(OntoTermDto {
                id: a.term.id.clone(),
                origin: "archetype".to_owned(),
                term_kind: a.term.term_kind.clone(),
                title: a.term.title.clone(),
                statement: a.term.statement.clone(),
                description: a.term.description.clone(),
                avoid: a.term.avoid.clone(),
                derived_avoid_stems: derive_avoid_stems(&a.term.avoid),
                scope: a.term.scope.iter().map(RawOntoRef::canonical_key).collect(),
                locale: a.term.locale.clone(),
                pack: a.pack.clone(),
            });
        }
        for d in &model.datums {
            terms.push(OntoTermDto {
                id: d.term.id.clone(),
                origin: "datum".to_owned(),
                term_kind: "data".to_owned(),
                title: d.term.title.clone(),
                statement: d.term.statement.clone(),
                description: d.term.description.clone(),
                avoid: d.term.avoid.clone(),
                derived_avoid_stems: derive_avoid_stems(&d.term.avoid),
                scope: d
                    .owner
                    .as_ref()
                    .map(|o| vec![o.canonical_key()])
                    .unwrap_or_default(),
                locale: d.term.locale.clone(),
                pack: None,
            });
        }
        for u in &model.units {
            terms.push(OntoTermDto {
                id: u.term.id.clone(),
                origin: "unit".to_owned(),
                term_kind: "behavior".to_owned(),
                title: u.term.title.clone(),
                statement: u.term.statement.clone(),
                description: u.term.description.clone(),
                avoid: u.term.avoid.clone(),
                derived_avoid_stems: derive_avoid_stems(&u.term.avoid),
                scope: vec![u.in_component.canonical_key()],
                locale: u.term.locale.clone(),
                pack: None,
            });
        }
        for s in &model.signals {
            terms.push(OntoTermDto {
                id: s.term.id.clone(),
                origin: "signal".to_owned(),
                term_kind: "signal".to_owned(),
                title: s.term.title.clone(),
                statement: s.term.statement.clone(),
                description: s.term.description.clone(),
                avoid: s.term.avoid.clone(),
                derived_avoid_stems: derive_avoid_stems(&s.term.avoid),
                scope: s
                    .owner
                    .as_ref()
                    .map(|o| vec![o.canonical_key()])
                    .unwrap_or_default(),
                locale: s.term.locale.clone(),
                pack: None,
            });
        }

        // 4. Build Archetypes, Traits, Datums, Triad Matrix, Units, Signals, Patterns
        let archetypes: Vec<OntoArchetypeDto> = model
            .archetypes
            .iter()
            .map(|a| OntoArchetypeDto {
                id: a.term.id.clone(),
                term_kind: a.term.term_kind.clone(),
                title: a.term.title.clone(),
                statement: a.term.statement.clone(),
                avoid: a.term.avoid.clone(),
                extends: a.extends.as_ref().map(|e| e.id.clone()),
                applies_to_ael: a.applies_to_ael.clone(),
                default_traits: a.default_traits.iter().map(|t| t.id.clone()).collect(),
                pack: a.pack.clone(),
                locale: a.term.locale.clone(),
                played_by: played_by
                    .get(&a.term.id)
                    .map(|s| s.iter().cloned().collect())
                    .unwrap_or_default(),
            })
            .collect();

        let traits: Vec<OntoTraitDto> = model
            .traits
            .iter()
            .map(|t| OntoTraitDto {
                id: t.id.clone(),
                title: t.title.clone(),
                statement: t.statement.clone(),
                applies_to: t.applies_to.clone(),
                implies: t.implies.iter().map(|r| r.id.clone()).collect(),
                requires: t.requires.iter().map(|r| r.id.clone()).collect(),
                pack: t.pack.clone(),
            })
            .collect();

        let mut datums = Vec::new();
        let mut triad_matrix = Vec::new();
        for d in &model.datums {
            let direct_traits: Vec<String> = d.traits.iter().map(|t| t.id.clone()).collect();
            let pat_ids: Vec<String> = d.patterns.iter().map(|p| p.id.clone()).collect();
            let effective = expand_traits(&direct_traits, &pat_ids);
            let override_notes: Vec<String> = d
                .overrides
                .iter()
                .map(|(k, v)| format!("{k}: {v}"))
                .collect();
            let standard = [
                "has_data_class",
                "has_wire_format",
                "has_disk_format",
                "has_data_mapper",
                "append_only",
            ];
            let other_traits: Vec<String> = effective
                .iter()
                .filter(|t| !standard.contains(&t.as_str()))
                .cloned()
                .collect();
            triad_matrix.push(DatumTriadRowDto {
                datum_id: d.term.id.clone(),
                title: d.term.title.clone(),
                owner: d.owner.as_ref().map(RawOntoRef::canonical_key),
                has_data_class: effective.iter().any(|t| t == "has_data_class")
                    || d.roles.iter().any(|r| r.id == "data_class"),
                has_wire_format: effective.iter().any(|t| t == "has_wire_format")
                    || d.roles.iter().any(|r| r.id == "wire_format"),
                has_disk_format: effective.iter().any(|t| t == "has_disk_format")
                    || d.roles.iter().any(|r| r.id == "disk_format"),
                has_data_mapper: effective.iter().any(|t| t == "has_data_mapper"),
                append_only: effective.iter().any(|t| t == "append_only"),
                other_traits,
                override_notes: override_notes.clone(),
            });
            datums.push(OntoDatumDto {
                id: d.term.id.clone(),
                title: d.term.title.clone(),
                statement: d.term.statement.clone(),
                avoid: d.term.avoid.clone(),
                locale: d.term.locale.clone(),
                owner: d.owner.as_ref().map(RawOntoRef::canonical_key),
                state: d.state.as_ref().map(RawOntoRef::canonical_key),
                roles: d.roles.iter().map(|r| r.id.clone()).collect(),
                traits: direct_traits,
                effective_traits: effective,
                patterns: pat_ids,
                relates: d.relates.iter().map(convert_relation).collect(),
                code: d.code.iter().map(RawAnchor::display_label).collect(),
                override_notes,
            });
        }

        let units: Vec<OntoUnitDto> = model
            .units
            .iter()
            .map(|u| OntoUnitDto {
                id: u.term.id.clone(),
                title: u.term.title.clone(),
                statement: u.term.statement.clone(),
                avoid: u.term.avoid.clone(),
                in_component: u.in_component.canonical_key(),
                roles: u.roles.iter().map(|r| r.id.clone()).collect(),
                traits: u.traits.iter().map(|t| t.id.clone()).collect(),
                patterns: u.patterns.iter().map(|p| p.id.clone()).collect(),
                relates: u.relates.iter().map(convert_relation).collect(),
                operations: u.operations.iter().map(RawOntoRef::canonical_key).collect(),
                preserves: u.preserves.iter().map(RawOntoRef::canonical_key).collect(),
                code: u.code.iter().map(RawAnchor::display_label).collect(),
                verified_by: u.verified_by.iter().map(RawAnchor::display_label).collect(),
            })
            .collect();

        let signals: Vec<OntoSignalDto> = model
            .signals
            .iter()
            .map(|s| OntoSignalDto {
                id: s.term.id.clone(),
                title: s.term.title.clone(),
                statement: s.term.statement.clone(),
                avoid: s.term.avoid.clone(),
                owner: s.owner.as_ref().map(RawOntoRef::canonical_key),
                roles: s.roles.iter().map(|r| r.id.clone()).collect(),
                payload: s.payload.as_ref().map(|p| p.id.clone()),
                traits: s.traits.iter().map(|t| t.id.clone()).collect(),
                patterns: s.patterns.iter().map(|p| p.id.clone()).collect(),
                relates: s.relates.iter().map(convert_relation).collect(),
            })
            .collect();

        let patterns: Vec<OntoPatternDto> = model
            .patterns
            .iter()
            .map(|p| OntoPatternDto {
                id: p.id.clone(),
                title: p.title.clone(),
                statement: p.statement.clone(),
                pack: p.pack.clone(),
                composes_traits: p.composes_traits.iter().map(|t| t.id.clone()).collect(),
                enforces_rules: p.enforces_rules.iter().map(|r| r.id.clone()).collect(),
                enforces_pipelines: p.enforces_pipelines.iter().map(|r| r.id.clone()).collect(),
                applied_to: pattern_applied_to
                    .get(&p.id)
                    .map(|s| s.iter().cloned().collect())
                    .unwrap_or_default(),
            })
            .collect();

        // 5. Quantified Rule Expansion (Concrete Derived Edges + Archetype Matrix)
        let select_components = |sel: &RawSelector| -> Vec<String> {
            let mut matched = BTreeSet::new();
            for play in merged_plays.values() {
                if play.target_kind != "component" {
                    continue;
                }
                let arch_match = sel.archetypes.is_empty()
                    || sel
                        .archetypes
                        .iter()
                        .any(|a| play.effective_roles.contains(&a.id));
                let trait_match = sel.traits.is_empty()
                    || sel.traits.iter().any(|t| play.traits.contains(&t.id));
                if arch_match && trait_match {
                    matched.insert(play.target_key.clone());
                }
            }
            matched.into_iter().collect()
        };

        // Expand parent container components when a container (e.g. `core`) plays an archetype
        let expand_component_with_children = |comp_key: &str| -> Vec<String> {
            let mut out = vec![comp_key.to_owned()];
            let mut stack = vec![comp_key.to_owned()];
            while let Some(cur) = stack.pop() {
                if let Some(kids) = children_of.get(&cur) {
                    for kid in kids {
                        if !out.contains(kid) {
                            out.push(kid.clone());
                            stack.push(kid.clone());
                        }
                    }
                }
            }
            out
        };

        let mut rules_out = Vec::new();
        let mut all_derived_edges = Vec::new();
        let mut archetype_matrix = Vec::new();
        let mut seen_matrix: BTreeSet<(String, String, String, String)> = BTreeSet::new();

        for rule in &model.rules {
            let matched = select_components(&rule.for_each);
            let mut clauses = Vec::new();
            let mut rule_edges = Vec::new();
            let mut seen_rule_edges: BTreeSet<(String, String, String)> = BTreeSet::new();
            let rule_per: Vec<String> = rule.per.iter().map(RawOntoRef::canonical_key).collect();

            for req in &rule.requires {
                clauses.push(OntoRuleClauseDto {
                    kind: "requires".to_owned(),
                    predicate: "exists".to_owned(),
                    targets: vec![req.role.id.clone()],
                    via_or_only_in: req
                        .in_container
                        .as_ref()
                        .map(|c| vec![c.id.clone()])
                        .unwrap_or_default(),
                    reason: req.note.clone().unwrap_or_else(|| {
                        req.relation
                            .clone()
                            .unwrap_or_else(|| "required companion".to_owned())
                    }),
                    per: rule_per.clone(),
                });
                for src_arch in &rule.for_each.archetypes {
                    let key = (
                        src_arch.id.clone(),
                        req.role.id.clone(),
                        "require".to_owned(),
                        rule.id.clone(),
                    );
                    if seen_matrix.insert(key) {
                        archetype_matrix.push(ArchetypeMatrixCellDto {
                            from_archetype: src_arch.id.clone(),
                            to_archetype: req.role.id.clone(),
                            relation: "require".to_owned(),
                            predicate: "exists".to_owned(),
                            rule_id: rule.id.clone(),
                            reason: req
                                .note
                                .clone()
                                .unwrap_or_else(|| rule.statement.clone()),
                        });
                    }
                }
            }

            for allow in &rule.allows {
                let targets: Vec<String> =
                    allow.target.archetypes.iter().map(|a| a.id.clone()).collect();
                let per: Vec<String> = if allow.per.is_empty() {
                    rule_per.clone()
                } else {
                    allow.per.iter().map(RawOntoRef::canonical_key).collect()
                };
                clauses.push(OntoRuleClauseDto {
                    kind: "allows".to_owned(),
                    predicate: allow.predicate.clone(),
                    targets: targets.clone(),
                    via_or_only_in: Vec::new(),
                    reason: allow.reason.clone(),
                    per,
                });
                for src_arch in &rule.for_each.archetypes {
                    for dst_arch in &targets {
                        let key = (
                            src_arch.id.clone(),
                            dst_arch.clone(),
                            "allow".to_owned(),
                            rule.id.clone(),
                        );
                        if seen_matrix.insert(key) {
                            archetype_matrix.push(ArchetypeMatrixCellDto {
                                from_archetype: src_arch.id.clone(),
                                to_archetype: dst_arch.clone(),
                                relation: "allow".to_owned(),
                                predicate: allow.predicate.clone(),
                                rule_id: rule.id.clone(),
                                reason: allow.reason.clone(),
                            });
                        }
                    }
                }
            }

            for forbid in &rule.forbids {
                let targets: Vec<String> = forbid
                    .target
                    .archetypes
                    .iter()
                    .map(|a| a.id.clone())
                    .collect();
                let per: Vec<String> = if forbid.per.is_empty() {
                    rule_per.clone()
                } else {
                    forbid.per.iter().map(RawOntoRef::canonical_key).collect()
                };
                clauses.push(OntoRuleClauseDto {
                    kind: "forbids".to_owned(),
                    predicate: forbid.predicate.clone(),
                    targets: targets.clone(),
                    via_or_only_in: Vec::new(),
                    reason: forbid.reason.clone(),
                    per: per.clone(),
                });
                for src_arch in &rule.for_each.archetypes {
                    for dst_arch in &targets {
                        let key = (
                            src_arch.id.clone(),
                            dst_arch.clone(),
                            "forbid".to_owned(),
                            rule.id.clone(),
                        );
                        if seen_matrix.insert(key) {
                            archetype_matrix.push(ArchetypeMatrixCellDto {
                                from_archetype: src_arch.id.clone(),
                                to_archetype: dst_arch.clone(),
                                relation: "forbid".to_owned(),
                                predicate: forbid.predicate.clone(),
                                rule_id: rule.id.clone(),
                                reason: forbid.reason.clone(),
                            });
                        }
                    }
                }
                if forbid.predicate == "imports" {
                    let target_comps = select_components(&forbid.target);
                    for src_root in &matched {
                        for src in expand_component_with_children(src_root) {
                            for dst in &target_comps {
                                if src == *dst {
                                    continue;
                                }
                                // Skip parent->child within the same subtree
                                let dst_subtree = expand_component_with_children(dst);
                                if dst_subtree.contains(&src) {
                                    continue;
                                }
                                let src_subtree = expand_component_with_children(&src);
                                if src_subtree.contains(dst) {
                                    continue;
                                }
                                if seen_rule_edges.insert((
                                    src.clone(),
                                    dst.clone(),
                                    forbid.predicate.clone(),
                                )) {
                                    let edge = DerivedRuleEdgeDto {
                                        rule_id: rule.id.clone(),
                                        source_key: src.clone(),
                                        target_key: dst.clone(),
                                        predicate: forbid.predicate.clone(),
                                        effect: "forbid".to_owned(),
                                        reason: forbid.reason.clone(),
                                        per: per.clone(),
                                    };
                                    rule_edges.push(edge.clone());
                                    all_derived_edges.push(edge);
                                }
                            }
                        }
                    }
                }
            }

            for route in &rule.must_route_through {
                let per: Vec<String> = if route.per.is_empty() {
                    rule_per.clone()
                } else {
                    route.per.iter().map(RawOntoRef::canonical_key).collect()
                };
                clauses.push(OntoRuleClauseDto {
                    kind: "must_route_through".to_owned(),
                    predicate: route.predicate.clone(),
                    targets: route
                        .destination
                        .archetypes
                        .iter()
                        .map(|a| a.id.clone())
                        .chain(route.destination.term_kinds.clone())
                        .collect(),
                    via_or_only_in: route.via.iter().map(|v| v.id.clone()).collect(),
                    reason: route.reason.clone(),
                    per,
                });
            }

            for excl in &rule.exclusive {
                let only_in: Vec<String> = excl.only_in.iter().map(|o| o.id.clone()).collect();
                let per: Vec<String> = if excl.per.is_empty() {
                    rule_per.clone()
                } else {
                    excl.per.iter().map(RawOntoRef::canonical_key).collect()
                };
                clauses.push(OntoRuleClauseDto {
                    kind: "exclusive".to_owned(),
                    predicate: excl.predicate.clone(),
                    targets: rule.for_each.archetypes.iter().map(|a| a.id.clone()).collect(),
                    via_or_only_in: only_in.clone(),
                    reason: excl.reason.clone(),
                    per,
                });
                for allowed_caller in &only_in {
                    for target_arch in &rule.for_each.archetypes {
                        let key = (
                            allowed_caller.clone(),
                            target_arch.id.clone(),
                            "exclusive".to_owned(),
                            rule.id.clone(),
                        );
                        if seen_matrix.insert(key) {
                            archetype_matrix.push(ArchetypeMatrixCellDto {
                                from_archetype: allowed_caller.clone(),
                                to_archetype: target_arch.id.clone(),
                                relation: "exclusive".to_owned(),
                                predicate: excl.predicate.clone(),
                                rule_id: rule.id.clone(),
                                reason: excl.reason.clone(),
                            });
                        }
                    }
                }
            }

            rules_out.push(OntoRuleDto {
                id: rule.id.clone(),
                title: rule.title.clone(),
                statement: rule.statement.clone(),
                severity: if rule.severity.is_empty() {
                    "error".to_owned()
                } else {
                    rule.severity.clone()
                },
                pack: rule.pack.clone(),
                per: rule_per,
                for_each_archetypes: rule.for_each.archetypes.iter().map(|a| a.id.clone()).collect(),
                for_each_traits: rule.for_each.traits.iter().map(|t| t.id.clone()).collect(),
                matched_entities: matched,
                clauses,
                derived_edges: rule_edges,
                acyclic: rule.acyclic,
            });
        }

        // 6. Pipelines, BoundPipelines, NamingPolicies, Layouts, LayoutPatterns, Realizations
        let pipelines: Vec<OntoPipelineDto> = model
            .pipelines
            .iter()
            .map(|p| OntoPipelineDto {
                id: p.id.clone(),
                title: p.title.clone(),
                statement: p.statement.clone(),
                pack: p.pack.clone(),
                participants: p
                    .participants
                    .iter()
                    .map(|(k, v)| (k.clone(), v.id.clone()))
                    .collect(),
                stages: p
                    .stages
                    .iter()
                    .map(|s| OntoPipelineStageDto {
                        id: s.id.clone(),
                        actor_archetype: s.actor.id.clone(),
                        boundary: s.boundary.clone(),
                        consumes: s.consumes.iter().map(|r| r.id.clone()).collect(),
                        produces: s.produces.iter().map(|r| r.id.clone()).collect(),
                        must_co_occur: s.must_co_occur.clone(),
                        compensation: s.compensation.clone(),
                        guarantees: s.guarantees.clone(),
                    })
                    .collect(),
                forbid_shortcuts: p
                    .forbid_shortcuts
                    .iter()
                    .map(|f| f.reason.clone())
                    .collect(),
                required_verifiers: p.required_verifiers.clone(),
            })
            .collect();

        let bound_pipelines: Vec<OntoBoundPipelineDto> = model
            .bind_pipelines
            .iter()
            .map(|bp| OntoBoundPipelineDto {
                flow_key: bp.flow.canonical_key(),
                flow_id: bp.flow.id.clone(),
                follows: bp.follows.id.clone(),
                bindings: bp
                    .bindings
                    .iter()
                    .map(|(k, v)| (k.clone(), v.canonical_key()))
                    .collect(),
                preserves: bp.preserves.iter().map(RawOntoRef::canonical_key).collect(),
                verified_by: bp.verified_by.iter().map(RawAnchor::display_label).collect(),
            })
            .collect();

        let naming_policies: Vec<OntoNamingPolicyDto> = model
            .naming_policies
            .iter()
            .map(|np| OntoNamingPolicyDto {
                id: np.id.clone(),
                stack: np.stack.clone(),
                title: np.title.clone(),
                statement: np.statement.clone(),
                derive_from_avoid: np.derive_from_avoid,
                check_targets: np.check_targets.clone(),
                scope: np.scope.iter().map(RawOntoRef::canonical_key).collect(),
                allow_stems: np.allow_stems.clone(),
                forbid_stems: np.forbid_stems.clone(),
                case_rules: np.case_rules.clone(),
                pack: np.pack.clone(),
            })
            .collect();

        let layouts: Vec<OntoLayoutDto> = model
            .layouts
            .iter()
            .map(|l| OntoLayoutDto {
                component_key: l.component.canonical_key(),
                component_id: l.component.id.clone(),
                follows: l.follows.clone(),
                naming_policy: l.naming_policy.clone(),
                strict_tree: l.strict_tree,
                forbid_paths: l.forbid_paths.clone(),
                public_entrypoints: l.public_entrypoints.clone(),
                slots: l.slots.iter().map(convert_slot).collect(),
            })
            .collect();

        let layout_patterns: Vec<OntoLayoutPatternDto> = model
            .layout_patterns
            .iter()
            .map(|lp| OntoLayoutPatternDto {
                id: lp.id.clone(),
                title: lp.title.clone(),
                statement: lp.statement.clone(),
                strict_tree: lp.strict_tree,
                forbid_paths: lp.forbid_paths.clone(),
                public_entrypoint_templates: lp.public_entrypoint_templates.clone(),
                slots: lp.slots.iter().map(convert_slot).collect(),
                pack: lp.pack.clone(),
            })
            .collect();

        let realizations: Vec<OntoRealizationDto> = model
            .realizations
            .iter()
            .map(|r| OntoRealizationDto {
                id: r.id.clone(),
                stack: r.stack.clone(),
                target_archetype: r.target_archetype.id.clone(),
                when_traits: r.when_traits.iter().map(|t| t.id.clone()).collect(),
                in_component: r.in_component.as_ref().map(RawOntoRef::canonical_key),
                slot: convert_slot(&r.slot),
            })
            .collect();

        Self {
            has_data: true,
            terms,
            archetypes,
            traits,
            plays: merged_plays.into_values().collect(),
            datums,
            triad_matrix,
            units,
            signals,
            patterns,
            rules: rules_out,
            derived_edges: all_derived_edges,
            archetype_matrix,
            pipelines,
            bound_pipelines,
            naming_policies,
            layouts,
            layout_patterns,
            realizations,
            locs: model.locs.clone(),
        }
    }
}

fn explicit_forbids_map(ws: &Workspace) -> BTreeMap<(String, String), String> {
    let mut out = BTreeMap::new();
    for entity in ws.graph.entities.values() {
        if entity.key.kind != EntityKind::Component {
            continue;
        }
        if let EntityBody::Component(spec) = &entity.body {
            for forbid in &spec.forbids {
                let src = entity.key.to_string();
                let dst = forbid.target.key().to_string();
                out.insert((src, dst), "explicit".to_owned());
            }
        }
    }
    out
}

impl OntologyDiffReport {
    /// Compare effective boundaries (`explicit Component.forbids ∪ onto.Rule derived forbids`)
    /// and ontology declarations between `base` and `head`.
    #[must_use]
    pub fn between(base: &Workspace, head: &Workspace) -> Self {
        let base_report = OntologyReport::from_workspace(base);
        let head_report = OntologyReport::from_workspace(head);

        let base_explicit = explicit_forbids_map(base);
        let head_explicit = explicit_forbids_map(head);

        let mut base_derived: BTreeMap<(String, String), (String, String)> = BTreeMap::new();
        for edge in &base_report.derived_edges {
            if edge.effect == "forbid" {
                base_derived
                    .entry((edge.source_key.clone(), edge.target_key.clone()))
                    .or_insert_with(|| (edge.rule_id.clone(), edge.reason.clone()));
            }
        }
        let mut head_derived: BTreeMap<(String, String), (String, String)> = BTreeMap::new();
        for edge in &head_report.derived_edges {
            if edge.effect == "forbid" {
                head_derived
                    .entry((edge.source_key.clone(), edge.target_key.clone()))
                    .or_insert_with(|| (edge.rule_id.clone(), edge.reason.clone()));
            }
        }

        // Union of effective forbids for base and head
        let mut base_effective: BTreeMap<(String, String), String> = base_explicit.clone();
        for (pair, (rule_id, _)) in &base_derived {
            base_effective
                .entry(pair.clone())
                .or_insert_with(|| format!("rule.{rule_id}"));
        }
        let mut head_effective: BTreeMap<(String, String), String> = head_explicit.clone();
        for (pair, (rule_id, _)) in &head_derived {
            head_effective
                .entry(pair.clone())
                .or_insert_with(|| format!("rule.{rule_id}"));
        }

        let mut rehomed_forbids = Vec::new();
        let mut dropped_effective_forbids = Vec::new();
        let mut added_effective_forbids = Vec::new();

        for (pair, base_origin) in &base_effective {
            if !head_effective.contains_key(pair) {
                dropped_effective_forbids.push(EffectiveForbidEdgeDto {
                    source_key: pair.0.clone(),
                    target_key: pair.1.clone(),
                    origin: base_origin.clone(),
                });
            } else if base_explicit.contains_key(pair)
                && !head_explicit.contains_key(pair)
                && let Some((rule_id, reason)) = head_derived.get(pair)
            {
                rehomed_forbids.push(RehomedForbidDto {
                    source_key: pair.0.clone(),
                    target_key: pair.1.clone(),
                    from_origin: "explicit".to_owned(),
                    to_rule_id: rule_id.clone(),
                    reason: reason.clone(),
                });
            }
        }

        for (pair, head_origin) in &head_effective {
            if !base_effective.contains_key(pair) {
                added_effective_forbids.push(EffectiveForbidEdgeDto {
                    source_key: pair.0.clone(),
                    target_key: pair.1.clone(),
                    origin: head_origin.clone(),
                });
            }
        }

        // Compare ontology declaration inventories
        let mut entries = Vec::new();
        let diff_named = |entries: &mut Vec<OntologyDiffEntryDto>,
                          kind: &str,
                          before: BTreeMap<String, String>,
                          after: BTreeMap<String, String>| {
            for (id, title) in &after {
                if !before.contains_key(id) {
                    entries.push(OntologyDiffEntryDto {
                        change: "added".to_owned(),
                        kind: kind.to_owned(),
                        id: id.clone(),
                        title: title.clone(),
                        detail: None,
                    });
                }
            }
            for (id, title) in &before {
                if !after.contains_key(id) {
                    entries.push(OntologyDiffEntryDto {
                        change: "removed".to_owned(),
                        kind: kind.to_owned(),
                        id: id.clone(),
                        title: title.clone(),
                        detail: None,
                    });
                }
            }
        };

        diff_named(
            &mut entries,
            "term",
            base_report
                .terms
                .iter()
                .filter(|t| t.origin == "term")
                .map(|t| (t.id.clone(), t.title.clone()))
                .collect(),
            head_report
                .terms
                .iter()
                .filter(|t| t.origin == "term")
                .map(|t| (t.id.clone(), t.title.clone()))
                .collect(),
        );
        diff_named(
            &mut entries,
            "archetype",
            base_report
                .archetypes
                .iter()
                .map(|a| (a.id.clone(), a.title.clone()))
                .collect(),
            head_report
                .archetypes
                .iter()
                .map(|a| (a.id.clone(), a.title.clone()))
                .collect(),
        );
        diff_named(
            &mut entries,
            "datum",
            base_report
                .datums
                .iter()
                .map(|d| (d.id.clone(), d.title.clone()))
                .collect(),
            head_report
                .datums
                .iter()
                .map(|d| (d.id.clone(), d.title.clone()))
                .collect(),
        );
        diff_named(
            &mut entries,
            "unit",
            base_report
                .units
                .iter()
                .map(|u| (u.id.clone(), u.title.clone()))
                .collect(),
            head_report
                .units
                .iter()
                .map(|u| (u.id.clone(), u.title.clone()))
                .collect(),
        );
        diff_named(
            &mut entries,
            "rule",
            base_report
                .rules
                .iter()
                .map(|r| (r.id.clone(), r.title.clone()))
                .collect(),
            head_report
                .rules
                .iter()
                .map(|r| (r.id.clone(), r.title.clone()))
                .collect(),
        );
        diff_named(
            &mut entries,
            "pipeline",
            base_report
                .bound_pipelines
                .iter()
                .map(|p| (p.flow_key.clone(), format!("{} -> {}", p.flow_id, p.follows)))
                .collect(),
            head_report
                .bound_pipelines
                .iter()
                .map(|p| (p.flow_key.clone(), format!("{} -> {}", p.flow_id, p.follows)))
                .collect(),
        );
        diff_named(
            &mut entries,
            "layout",
            base_report
                .layouts
                .iter()
                .map(|l| (l.component_key.clone(), format!("{} layout", l.component_id)))
                .collect(),
            head_report
                .layouts
                .iter()
                .map(|l| (l.component_key.clone(), format!("{} layout", l.component_id)))
                .collect(),
        );
        diff_named(
            &mut entries,
            "naming_policy",
            base_report
                .naming_policies
                .iter()
                .map(|n| {
                    (
                        n.id.clone(),
                        n.title.clone().unwrap_or_else(|| n.id.clone()),
                    )
                })
                .collect(),
            head_report
                .naming_policies
                .iter()
                .map(|n| {
                    (
                        n.id.clone(),
                        n.title.clone().unwrap_or_else(|| n.id.clone()),
                    )
                })
                .collect(),
        );

        let has_changes = !rehomed_forbids.is_empty()
            || !dropped_effective_forbids.is_empty()
            || !added_effective_forbids.is_empty()
            || !entries.is_empty();

        Self {
            has_changes,
            base_explicit_forbids: base_explicit.len(),
            head_explicit_forbids: head_explicit.len(),
            base_rule_derived_forbids: base_derived.len(),
            head_rule_derived_forbids: head_derived.len(),
            rehomed_forbids,
            dropped_effective_forbids,
            added_effective_forbids,
            entries,
        }
    }
}
