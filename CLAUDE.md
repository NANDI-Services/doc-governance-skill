# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What This Repo Is

An installable skill (`doc-governance-skill`) for the skills.sh ecosystem. It routes doc-impact decisions after meaningful code changes. `SKILL.md` at the root is the canonical behavior spec — everything else exists to install, execute, or publish it.

## Two-Mode Runtime

The runtime is two Node scripts under `bin/`, no npm dependencies, no `package.json`.

- **Audit** — `node bin/audit.js`: scans every `*.md` (skipped dirs come from `EXCLUDE_DIRS` in `bin/lib/scan.js` — the prose copy in `SKILL.md` is **generated**, never hand-edited), extracts title / H1–H3 headings / code refs, writes `.doc-governance/map.md` sealed with `git rev-parse HEAD`. Heavy, once-per-baseline. Commit the map.
- **Update** — `node bin/update.js`: reads sealed SHA, `tool_version:` and `sealed_dirty:` from the map, runs `git diff --name-only <sha>` (working-tree — catches committed + uncommitted), matches changed paths against `code_refs` per doc, emits a `DOC_GOVERNANCE_UPDATE:` report. Exit 1 if any Warning. Overrides: `--since <ref>`, `--files a,b,c`, or stdin (`git diff --name-only | update.js`).

- **Which copy** — `node bin/which.js`: enumerates every installed copy (plugin cache, `~/.claude/skills`, `.ai/`, `.agents/`, plus its own root), dedupes by `realpath`, and prints the one with the **highest version**. `--verbose` lists them all and warns when several coexist.

Shared libs: `bin/lib/scan.js` (heading + backtick-path + fenced `path=` extraction), `bin/lib/dirty.js` (worktree content hashes, used by both modes so they hash identically), `bin/lib/version.js` (`TOOL_VERSION` + `SCAN_UNIVERSE_VERSIONS` + `versionLine()`).

**`SKILL.md` § Root Invocation Behavior step 1 is the canonical root-discovery block.** `commands/review.md` points at it and must never re-inline the snippet. Resolution goes through `bin/which.js` because the old `find … | head -1` returned whatever the filesystem listed first, not the newest — with two copies installed that is a coin flip, and it let an agent read one version's `SKILL.md` while executing another's `bin/`. Note the asymmetry this protects: the 0.9.0 baseline guard lives *in the code*, so it only fires if the copy that runs actually has it. Resolving the right copy is a precondition for the guard, not a nicety.

**`audit.js` scans the worktree but seals `HEAD`.** That gap is why `sealed_dirty:` exists: it records the content hash of everything uncommitted at seal time, so `update.js` can tell "already in the baseline scan" (`carried_from_seal`, INFO) from real post-baseline drift. Matching is by **content**, never by commit membership — membership-based suppression stays suppressed after a later real edit, which is a silent false negative. Do not "simplify" it back.

**When changing `EXCLUDE_DIRS` or ignore semantics, append to `SCAN_UNIVERSE_VERSIONS` in `bin/lib/version.js`.** That list is what turns a version mismatch into a blocking Warning instead of a shrug. Skipping it recreates the bug: a baseline that silently maps a different set of files than the running tool scans.

## Install Scripts

`install.sh` (bash) and `install.ps1` (PowerShell) copy `SKILL.md`, `templates/`, `bin/`, `commands/` (guarded), and `.claude-plugin/` (guarded) into `<repo>/.ai/skills/doc-governance-skill/`, then insert the block from `templates/AGENTS.append.md` into the consumer's `AGENTS.md` between `<!-- repo-doc-governance:start -->` / `:end` markers. Both must stay idempotent. `uninstall.sh` reverses.

## Dual Distribution (two-step install, both surfaces)

The canonical install is `marketplace add` + `install` — Claude Code's `plugin install` CLI resolves plugin names from configured marketplaces only, never from a bare `owner/repo` reference ([plugins-reference](https://code.claude.com/docs/en/plugins-reference#plugin-install)). This repo publishes `.claude-plugin/marketplace.json` (`name: nandi-services`) so both commands target the same tree:

```bash
claude plugin marketplace add NANDI-Services/doc-governance-skill
claude plugin install doc-governance-skill@nandi-services
```

Once installed, the same tree exposes both surfaces because a Claude Code plugin with a `SKILL.md` at the root, no `skills/` subdirectory, and no `skills` manifest field is auto-loaded as a single-skill plugin (Claude Code v2.1.142+, [plugins reference](https://code.claude.com/docs/en/plugins-reference#skills)). Result after install:

- `/doc-governance-skill:review` → literal sub-slash from `commands/review.md`. Thin wrapper for the root full-flow (audit + update + routing + optional re-seal).
- `/doc-governance-skill:update` → literal sub-slash from `commands/update.md`. Drift check only.
- Root `SKILL.md` is also auto-loaded and remains invocable by intent phrasing ("review docs impact", "corré doc-governance-skill") in addition to the literal `:review` slash — same code path.
- **Do NOT name a commands file after the plugin itself.** Files under `commands/<x>.md` in a plugin ALWAYS produce namespaced `/<plugin>:<x>` slashes. A `commands/doc-governance-skill.md` produces the ugly collision `/doc-governance-skill:doc-governance-skill` (verified end-to-end in v0.5.2 → reverted). Choose semantic names for sub-commands (`review.md`, `update.md`, etc.).
- **There is no way to expose an unqualified `/doc-governance-skill` slash from the plugin path** — that slash only exists via the skills.sh install (`npx skills add ...`), which registers as a user-scope skill. The plugin path gives namespaced sub-slashes; skills.sh gives the unqualified slash.

The canonical behavior spec is `SKILL.md`. Both `commands/review.md` and the intent path read the SKILL.md's `## Root Invocation Behavior` — no duplication.

Fallback distribution: `npx skills add NANDI-Services/doc-governance-skill` still works and keeps the skills.sh leaderboard alive, but registers only the skill (no literal sub-slash). Document it as a fallback, not the recommended path.

Team-bundling distribution: `install.sh` / `install.ps1` copy the skill into a specific `<repo>/.ai/skills/doc-governance-skill/` and patch that repo's `AGENTS.md`. Different use case entirely, not an alternative to the user-level install.

## Release Pipeline

`.github/workflows/release.yml` runs `.github/scripts/release.sh` on every push to `main` (unless the commit message contains `[skip release]` or starts with `chore(release):`). Uses `RELEASE_TOKEN` (not `GITHUB_TOKEN`) so the release commit can trigger downstream workflows.

**`release.sh` also runs locally, and that is the point.** It is plain git/sed/gh/node with nothing Actions-specific:

```bash
bash .github/scripts/release.sh --dry-run   # show the plan, change nothing
bash .github/scripts/release.sh             # release from here
```

Actions is the convenience path, not the requirement. On 2026-08-06 it went down without ever creating a workflow run — `workflow_dispatch` is useless in that case, because a dispatch is scheduled by the same control plane that is down. The local path is the only real escape hatch, so it must keep working: `preflight()` runs in CI too, and `demoReleaseDryRun` / `demoReleasePreflightRefuses` cover it. An emergency path that is never exercised does not work when the emergency arrives.

**`--dry-run` is how you answer "is this published?"** Do not run the script bare to find out — it is idempotent only when there is nothing to do; when there is, it publishes.

**Distribution follows `main`, not tags** (verified 2026-08-06 by refreshing the registered marketplace: it pulled the untagged `main` version, not the latest tag). Consumers get the code on push; the tag and GitHub Release are metadata for humans. So a failed release never blocks users — it leaves the repo internally inconsistent, which is a smaller and slower problem. Judge urgency accordingly.

Bump rules from commit messages since last tag:
- `[major]` or `BREAKING CHANGE` → major
- `[minor]` → minor
- otherwise → patch

If `SKILL.md`'s manually-pinned `version:` is higher than the auto-bump, the pinned version wins. The script updates four places in lockstep: `SKILL.md` `version:`, `bin/lib/version.js` `TOOL_VERSION`, `.claude-plugin/plugin.json` `version`, and `CHANGELOG.md`. **When bumping versions manually, update all four** — `demoVersionFilesAgree` in `bin/lib/self-test-update.js` fails the build if the first three disagree.

The script also runs `node bin/audit.js` and commits the refreshed `.doc-governance/map.md` with the release. It runs *after* the version seds and the CHANGELOG rewrite on purpose — `audit.js` then records those still-uncommitted files in `sealed_dirty:`, so the release commit lands with zero warnings instead of reporting itself as drift. This is what keeps the repo from repeating the stale-baseline bug the skill exists to detect; do not reorder those steps.

## Conventions

- **Node-only, zero deps.** Do not add `package.json` or `node_modules`. Use `execFileSync` (never `execSync` with shell-interpolated refs) and validate git refs with `isSafeGitRef` before passing them.
- **`ponytail:` comments mark deliberate simplifications** with the upgrade path (e.g. `// ponytail: last-writer-wins map file. Add flock if concurrent audit becomes real.`). Preserve them.
- **`.doc-governance/map.md` is the shared baseline** — always commit after re-audit.
- **`templates/AGENTS.append.md` is a trust boundary** — content installs into every consumer's `AGENTS.md`. Review changes carefully.

## Common Tasks

- Validate a release candidate: run through `RELEASE_CHECKLIST.md`.
- Test install idempotence in a scratch repo (`install.sh` refuses to run inside this checkout): `S=$PWD; cd "$(mktemp -d)" && git init -q && "$S/install.sh" --yes && "$S/install.sh" --yes && "$S/uninstall.sh" --yes && "$S/uninstall.sh" --yes`. The unterminated-marker and self-install refusals are covered by `demoInstallScriptsSafety` in `bin/lib/self-test-update.js`.
- Reproduce the update-mode warning path: touch a code file referenced by any doc, `node bin/update.js`, expect exit 1.

## Skills.sh Publishing (fallback path)

Discovery on skills.sh is telemetry-driven: only `npx skills add <owner>/doc-governance-skill` fires the indexing event. Search/leaderboard visibility follows install counts, not manual registration. Since v0.5 the canonical README install is the two-step `claude plugin marketplace add` + `claude plugin install <name>@nandi-services` (fixes the bogus one-liner from v0.4 that never worked), so skills.sh installs come from users who arrive via the leaderboard — the README lists `npx skills add` as a documented fallback. Do not add "register on skills.sh" steps.

## Lessons Learned

- **Fixtures de test deben neutralizar el git global** (2026-08): los self-tests arman repos en tmpdir con `git init` + commits, y eso **hereda `core.hooksPath` global del usuario**. En la máquina donde se escribió 0.9.2 eso disparaba un rebuild de graphify por cada commit de cada fixture, que además escribía `graphify-out/` dentro del repo temporal y rompía el aserto "el dry-run no modificó nada". Todo repo de prueba debe apuntar `core.hooksPath` a un directorio inexistente (`isolateRepo()` en `bin/lib/self-test-update.js`). Regla: un fixture que hereda config global del usuario no es un fixture, es el entorno del usuario — y falla distinto en cada máquina.

- **Skill prompt-driven: preferir instrucción en SKILL.md antes que código nuevo en `bin/*.js`**: al aplicar feedback sobre un skill cuyo flujo real lo ejecuta el LLM (no un binario), un check nuevo (ej. "cross-check CHANGELOG Unreleased contra `git ls-files`") vive como paso numerado en `## Root Invocation Behavior`, NO como parser en `bin/*.js`. El LLM ya corre `git`, ya lee CHANGELOG. Regla: antes de escribir código nuevo en un skill, preguntar "¿el LLM ya tiene los tools para hacer este check en 3 líneas de instrucción?". Solo pasar a código cuando (a) es opt-in por flag CLI, (b) requiere estado entre invocaciones, o (c) el costo LLM del check es alto en cada corrida.
