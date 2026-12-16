# Ortus Nova AEL Patchset (`ortusnova` branch)

This long-lived distro-style branch maintains a small, linear stack of Ortus Nova patches rebased cleanly on top of `upstream/main` (`0xff-ai/ael`). Each patch corresponds to an upstream issue and draft PR and will be dropped from the stack as upstream merges or supersedes it.

## Current Base

- **Upstream base:** `0xff-ai/ael@0ee0624` (`v0.3.0`)

## Stacked Patchset (in commit order)

| # | Patch | Upstream Issue | Upstream Draft PR | Summary |
|---|---|---|---|---|
| 1 | Coverage metric split, recursive `**` glob docs, and broadened `depth/catchall-component` | [0xff-ai/ael#116](https://github.com/0xff-ai/ael/issues/116) | [0xff-ai/ael#117](https://github.com/0xff-ai/ael/pull/117) | Splits `ael check` & Workbench `CoverageMeter` into `owned_files/total_files` vs. `anchored_public_symbols/total_public_symbols`; warns on recursive `**` `owns` globs in docs/skills; broadens `ael vet`'s `depth/catchall-component` for Go/monorepo container roots (`internal/`, `cmd/`, `<service>/internal/**`), extension globs (`src/**/*.go`), and non-descendant sibling `**` overlaps. |
| 2 | `ael vet --fail-on <CHECK>` CI gate | [0xff-ai/ael#118](https://github.com/0xff-ai/ael/issues/118) | [0xff-ai/ael#119](https://github.com/0xff-ai/ael/pull/119) | Adds opt-in repeatable/comma-separated `--fail-on` (`divergences`, `cycles`, `unowned`, `multi-owned`, `failing-forbids`, `empty-spec`, `all`) to `ael vet`. |
| 3 | Subtree-aware `arch/state-access` | [0xff-ai/ael#120](https://github.com/0xff-ai/ael/issues/120) | [0xff-ai/ael#121](https://github.com/0xff-ai/ael/pull/121) | Allows components inside the owning component's subtree to access ancestor state and list it in `uses.parts`, while preserving sibling isolation and child encapsulation. |
| 4 | `ael diff --fail-on-breaking` hardening classification | [0xff-ai/ael#122](https://github.com/0xff-ai/ael/issues/122) | [0xff-ai/ael#123](https://github.com/0xff-ai/ael/pull/123) | Exempts live-file-preserving `impl.owns` tightening (`pkg/**` → `[pkg/*.go, pkg/sub/*.go]`) and initial `[ael] packs = ["security"]` onboarding labels from false-positive breaking errors while keeping dropped live files and post-onboarding mutations breaking. |
| 5 | Opt-in `[ael] track_assets` non-AST ownership | [0xff-ai/ael#124](https://github.com/0xff-ai/ael/issues/124) | [0xff-ai/ael#125](https://github.com/0xff-ai/ael/pull/125) | Adds `[ael] track_assets = [...]` in `.ael/kcl.mod` to enforce `bind/unowned-file`, `ael vet` coverage, and `ael diff --fail-on-breaking` protection on non-AST assets (`.sql`, `.svelte`, `Dockerfile`, `.sh`, `.json`, etc.). |

*Tracked upstream RFC (not yet patched):* [0xff-ai/ael#126](https://github.com/0xff-ai/ael/issues/126) (unmodeled external imports & manifest dependency cross-checking).

## Rebasing Onto Newer Upstream Releases

Automated daily rebasing runs via `.github/workflows/upstream-rebase.yml` (targeting the latest stable `0xff-ai/ael` `vX.Y.Z` tag and cutting `ortusnova-<tag>.1` automatically when tests pass, or filing/updating an `upstream-rebase-needed` issue on conflict/failure).

Manual rebase:

```bash
git fetch upstream --tags
git checkout main && git merge --ff-only upstream/main && git push origin main
git checkout ortusnova
git rebase --onto vX.Y.Z <prev-upstream-base> ortusnova
mise run schema
mise run ci -- --no-e2e
git push --force-with-lease origin ortusnova
git tag ortusnova-vX.Y.Z.1 && git push origin ortusnova-vX.Y.Z.1
```

When an upstream PR lands, drop its commit(s) during `git rebase -i` and remove its row from the table above.
