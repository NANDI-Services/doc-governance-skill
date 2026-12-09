# repo-doc-governance

[![skills.sh](https://skills.sh/b/NANDI-Services/doc-governance-skill)](https://skills.sh/NANDI-Services/doc-governance-skill)

Installable documentation-governance skill for the skills.sh ecosystem.

Canonical skill ID: `doc-governance-skill`.

## Quick Start
1. Install (add the marketplace, then install the plugin):
```bash
claude plugin marketplace add NANDI-Services/doc-governance-skill
claude plugin install doc-governance-skill@nandi-services
```
   Registers the plugin. Adds two literal slashes in the palette: `/doc-governance-skill:review` (root flow) and `/doc-governance-skill:update` (drift check only). The root skill is also invocable by intent phrasing ("review docs impact", "corré doc-governance-skill").
2. Run it after a meaningful repository change.
3. Apply only the document updates routed by the skill.
4. End with the required minimal output block.

Example output shape:
```text
Action Taken: Multiple
Justification: API auth flow and deployment workflow changed.
Persisted Rule: Updated security and operations doc routing guidance.
```

## Usage Flow (Visual)

Diagrama del recorrido completo desde `claude plugin install` hasta el uso continuo por cada cambio meaningful:

![Usage flow diagram](./docs/usage-flow.svg)

Cuatro fases codificadas por color:
- **🔧 Instalación (azul)** — 2 comandos + reiniciar. Una vez por máquina.
- **❄️ Cold-start (naranja)** — primera invocación en cada repo. Node hace el bootstrap del baseline (~700 tokens de agente vs. 10k+ del flujo agentic completo).
- **🔁 Steady-state (verde)** — dos slashes literales por cada cambio: `:update` cheap (solo reporte) o `:review` full (interpret + edits + optional re-seal).
- **🤖 Automatización (violeta)** — path paralelo sin agente: `bin/update.js` desde CI/git hook, exit 1 en Warnings bloquea PRs.

## Zero-Friction Activation (natural language)

No hace falta acordarse del slash. Al final de tu sesión, tirá una frase natural y el skill se activa solo:

| Decís… | Claude activa |
|--------|--------------|
| "actualizá los docs" / "update docs" | ✅ Full review flow |
| "revisá docs" / "chequeá docs" | ✅ Full review flow |
| "chequeá qué docs cambiaron" | ✅ Full review flow |
| "cerrá esta task revisando docs" | ✅ Full review flow |
| "docs impact after this?" | ✅ Full review flow |
| "actualizá docs después de estos cambios" | ✅ Full review flow |

El skill está optimizado para matchear el lenguaje natural que un dev usa al final de una sesión de trabajo — no la sintaxis exacta de un comando. Los slashes literales (`/doc-governance-skill:review`, `:update`) siguen funcionando para invocación explícita, pero la ruta esperada por diseño es la conversacional.

### Cuándo NO se activa (protección contra ruido)

El skill IGNORA frases que no ameritan chequeo de drift:
- "arreglá este typo"
- "renombrá esta variable"
- "formateá el archivo"
- "limpiá comentarios"

Si tocaste solo estética o cambios behavior-neutral, el skill no se dispara — no perdés tokens revisando cosas que no importan.

## What Problem This Solves
Teams often over-update or under-update docs after implementation work. This skill gives agents a deterministic review flow to decide:
- whether docs must change
- which document should be updated
- what minimal completion report should be emitted

The goal is accurate documentation with minimal churn.

## Positioning vs Alternatives
Other doc-drift tools stop at detection. This skill was built around three specific choices:

- **Persisted, SHA-sealed baseline.** The audit mode produces `.doc-governance/map.md` and seals it with the current `git HEAD`. Update runs diff against that exact SHA — no ambient state, reproducible on any machine that has the commit.
- **Routing to canonical docs, not just alerts.** When a doc references code that changed, the report names the doc *and* points to the routing table (`README.md`, `SECURITY.md`, `API.md`, `docs/**`, etc.) so the fix has a destination, not just a signal.
- **Minimal, reproducible completion format.** Every run emits the same three-line completion block (`Action Taken` / `Justification` / `Persisted Rule`) — trivially parseable and stable across releases.

## Why This Skill
Manual doc review is inconsistent and often noisy. This skill gives a deterministic routing flow that:
- standardizes what counts as a meaningful change
- maps impact to the correct document(s)
- avoids over-updating unrelated files
- improves review quality with a minimal, repeatable completion format

## Agent / IDE Compatibility
This repository is designed to be installed as a Claude Code plugin (which auto-registers the bundled skill) and consumed by any agent environment that reads a root-level `SKILL.md` with YAML frontmatter.

Primary target:
- Claude Code `claude plugin install ...`

Also discoverable via skills.sh (`npx skills add ...`) as a skill-only install — see the Installation section for the trade-off.

## Repository Structure
- `SKILL.md`: skill metadata and governance logic (skills.sh manifest; also auto-loaded by the plugin loader as invocable-by-intent — not a literal palette slash from the plugin path)
- `.claude-plugin/plugin.json`: Claude Code plugin manifest (v0.4+)
- `commands/review.md`: root full-flow slash-command spec (`/doc-governance-skill:review`) — thin wrapper redirecting to `SKILL.md`
- `commands/update.md`: drift-check slash-command spec (`/doc-governance-skill:update`)
- `bin/audit.js`, `bin/update.js`, `bin/lib/scan.js`: zero-dependency Node runtime (audit + update modes)
- `SECURITY.md`: security disclosure process and hardening policy
- `CONTRIBUTING.md`: contribution expectations and validation baseline
- `CODE_OF_CONDUCT.md`: collaboration and behavior expectations
- `install.sh`: local installer for Unix-like environments
- `install.ps1`: local installer for Windows PowerShell
- `uninstall.sh`: local uninstaller for Unix-like environments
- `templates/AGENTS.append.md`: managed marker block inserted into `AGENTS.md`
- `templates/pre-commit-doc-check.sh`: optional non-blocking pre-commit reminder
- `RELEASE_CHECKLIST.md`: practical publication checklist
- `LICENSE`: open-source license for public distribution

## Installation

### Canonical: add the marketplace, then install

```bash
claude plugin marketplace add NANDI-Services/doc-governance-skill
claude plugin install doc-governance-skill@nandi-services
```

Two commands, one flow. Claude Code's [plugin install CLI](https://code.claude.com/docs/en/plugins-reference#plugin-install) resolves plugin names from configured marketplaces — a bare `owner/repo` reference is never accepted. This repo publishes its own single-plugin marketplace (`.claude-plugin/marketplace.json`, named `nandi-services`) so both steps target the same tree.

#### Why two commands?

Claude Code separates **catalog registration** from **plugin install** on purpose:

- **`marketplace add` = register a catalog.** A marketplace is a `marketplace.json` that lists one or many plugins ([official docs](https://code.claude.com/docs/en/plugin-marketplaces): *"To publish multiple plugins under one marketplace name, list them all in a single `marketplace.json`"*). The catalog can even point at plugins hosted in **other** repos — marketplace source and plugin source are independent.
- **`install <plugin>@<marketplace>` = pick a plugin from an already-trusted catalog.** Trust is granted once at `marketplace add`; each individual install is a smaller decision on top of that trust.
- **Not a repo choice — a CLI design choice.** The `plugin install` argument grammar is `plugin-name` or `plugin-name@marketplace-name` ([plugins-reference](https://code.claude.com/docs/en/plugins-reference#plugin-install)); `owner/repo` is not in the grammar. Any repo — one plugin or fifty — installs the same way.

In this repo the marketplace has exactly one plugin, so the two steps look redundant. They're not: they're the same shape every Claude Code plugin uses. If you want a real one-liner and are OK giving up the literal `/doc-governance-skill:update` sub-slash, see the [skills.sh fallback](#skillssh-fallback) below.

After install, two literal slashes appear in the palette:

- **`/doc-governance-skill:review`** (from `commands/review.md`) → root flow: run drift check, decide which docs to update, apply minimal changes, offer to re-seal baseline.
- **`/doc-governance-skill:update`** (from `commands/update.md`) → drift check only. Reports; does not edit.

Both are namespaced as `<plugin>:<subcommand>` because commands files inside a plugin are always prefixed with the plugin name. There is no way to expose an unqualified `/doc-governance-skill` slash from within the plugin path — that only exists via the skills.sh install (`npx skills add ...`), which registers as a user-scope skill instead of a plugin. The root `SKILL.md` is still auto-loaded and remains invocable by intent phrasing ("review docs impact", "corré doc-governance-skill") in addition to the literal `:review` slash.

### Team bundling (optional)

For teams that want the skill to travel **inside a specific repo** (patches the repo's `AGENTS.md` with a marker-delimited block, copies runtime into `<repo>/.ai/skills/doc-governance-skill/`), use the local installer:

**Run the installer with the target repo as the current directory**, not from inside this skill's clone (the script refuses to install onto itself). It asks for confirmation when run interactively; pass `--yes` (`-Yes` in PowerShell) to skip the prompt. If `AGENTS.md` already holds the start marker without its end marker, it stops without changing anything.

Linux/macOS:
```bash
cd /path/to/your/repo
/path/to/doc-governance-skill/install.sh
```

Windows PowerShell:
```powershell
cd C:\path\to\your\repo
Set-ExecutionPolicy -Scope Process Bypass
& C:\path\to\doc-governance-skill\install.ps1
```

The bundle only takes effect if your agent reads `AGENTS.md` (and can run `node` on `.ai/skills/`). Claude Code natively discovers `CLAUDE.md` and `.claude/skills`; if you rely on it, add a line to your `CLAUDE.md` that points to `AGENTS.md`.

This is **not** an alternative to the user-level install above — it's a separate scenario (bundling for your team's repo).

### skills.sh (fallback)

skills.sh also lists this project and its install-count badge is fed by that telemetry. The direct command still works:

```bash
npx skills add NANDI-Services/doc-governance-skill
```

Trade-off: this path registers **only** the skill (no `/doc-governance-skill:update` literal slash). The update sub-mode still activates by intent. Prefer `claude plugin install` unless you specifically want a skills.sh-only install.

## Updating

Update the same way you installed.

**Plugin (canonical):**

```bash
claude plugin marketplace update nandi-services
claude plugin update doc-governance-skill
```

Then **restart Claude Code** — `claude plugin update` applies on restart, not immediately.

Both commands, in that order: the marketplace is a cached catalog stored separately from the plugin, and it lags. Refresh the catalog first so the plugin update has something newer to resolve to.

**skills.sh:** re-run the install command; it updates in place.

```bash
cd ~ && npx skills add NANDI-Services/doc-governance-skill
```

**Run it from your home directory, not from inside a project.** `npx skills add` resolves its install target from the current working directory: run inside a repo, it also drops a project-local copy under `<repo>/.agents/skills/`. That copy does not update when you later upgrade from elsewhere, and a stale one competing with your user-level install is exactly the split this skill's `bin/which.js` exists to detect. If you already did this, `which.js --verbose` will list both — delete the project-local one unless you meant to pin it.

**Team bundling:** pull the skill repo and re-run `install.sh` (or `install.ps1`) from the target repo. Both are idempotent — re-running is the update.

### Confirming the update landed

Run `which.js` from any copy you have; the location depends on how you installed:

```bash
# plugin: ~/.claude/plugins/cache/<marketplace>/doc-governance-skill/<version>/bin/which.js
# skills.sh: ~/.claude/skills/doc-governance-skill/bin/which.js
# team bundling: .ai/skills/doc-governance-skill/bin/which.js
node <skill-root>/bin/which.js --verbose
```

Lists every installed copy with its version, marks the one that will run, and warns if an older copy is still sitting around — an upgrade does not always remove the previous one, and when two coexist the results depend on which resolves first. `claude plugin list` also reports the version.

To ask a specific copy directly:

```bash
node <skill-root>/bin/update.js --version
# doc-governance-skill 0.9.5 (/home/you/.claude/skills/doc-governance-skill)
```

### What "latest" means here

Releases are cut from `main`, and installs resolve against `main` — not against the newest tag. Updating gives you the current state of `main`, which may be ahead of the last published release. Tags and GitHub Releases are the changelog, not the delivery mechanism.

### After updating

If your `.doc-governance/map.md` was sealed by an older version, the next Update run says so:

```text
tool_version: 0.9.5 (baseline sealed with 0.8.0)
```

That alone is informational. It escalates to a **Warning** when the version gap crosses a release that changed which files get scanned — then the baseline is not merely old, it maps a different set of files, and a re-seal (`bin/audit.js`) is required before the report can be trusted.

## Usage Example
After implementing a meaningful repository change, run the skill and follow its output format:

```text
Action Taken: Multiple
Justification: CI workflow and deployment commands changed, requiring README and OPERATIONS updates.
Persisted Rule: Updated CI/CD and operations documentation routing rules.
```

## Two-Mode Operation
The skill ships two executable modes invoked by human intent — no runtime slash-command registration required. Both scripts are pure Node with no npm dependencies.

**Audit** (heavy, occasional) — run once to seal a baseline of the repo's documentation structure and code-doc references:
```bash
node "$SKILL_ROOT/bin/audit.js"
git add .doc-governance/map.md && git commit -m "Seal doc-governance baseline"
```

**Update** (lightweight, per-change) — diff the current working tree against the sealed SHA, cross-reference changed paths against the map, and emit a drift punch list:
```bash
node "$SKILL_ROOT/bin/update.js"
```

On the first run without `.doc-governance/map.md`, Update auto-creates the baseline sealed to current `git HEAD` and emits an `Info: baseline_auto_sealed` entry — commit the map to persist it. Subsequent runs diff against that SHA.

Update accepts optional overrides: `--since <ref>` (diff against a different git ref), `--files a,b,c` (skip git diff, use an explicit file list), or stdin (`git diff --name-only | update.js`).

**Which copy am I running? (0.9.1).** Nothing stops several copies of the skill from coexisting — a plugin-cache entry that survived an upgrade, a user-level install, a vendored drop under `.ai/` or `.agents/`. They can be different versions, and the results differ accordingly.

```bash
node "$SKILL_ROOT/bin/update.js" --version   # version + absolute path of this copy
node "$SKILL_ROOT/bin/which.js" --verbose    # every copy found, with a warning if versions differ
```

Every Update report also carries a `tool_version:` line in its header, so any output can be traced back to the copy that produced it. `bin/which.js` with no flags prints the copy that *should* run (highest version) — that is what the skill's own root-discovery step uses.

**Baseline integrity (0.9.0).** Update compares the version that sealed the map against its own. If the gap crosses a release that changed which files get scanned, it fails with `baseline_version_drift` — the baseline is not just old, it maps a different set of files, and two installed copies of the skill will give different answers on the same repo. Re-sealing clears it permanently. Re-sealing is also safe to do mid-change: Audit records the content of everything uncommitted at seal time, so the commit that carries the new map reports `carried_from_seal`, not drift.

Path note: `$SKILL_ROOT` is the skill root. Resolve it with the block in `SKILL.md` (`## Root Invocation Behavior` → `### Cold-start guard`, step 1), which works for the plugin cache, `~/.claude/skills/` and a per-repo `install.sh` copy (`.ai/skills/doc-governance-skill/`).

Example output when one changed code file is referenced by a doc:
```text
DOC_GOVERNANCE_UPDATE:

sealed_sha: <SHA>
diff_range: <SHA>..worktree
files_changed: 1
docs_affected: 1

CRITICAL (0):

WARNING (1):
  - code_file: scripts/deploy.sh (kind: substantive)
    affected_docs: [README.md]
    diff_sample:
      - REGISTRY=old.example.com
      + REGISTRY=new.example.com
    reason: doc references code that changed since baseline
    suggested_action: review sections in affected_docs that mention scripts/deploy.sh

INFO (1):
  - carried_from_seal: CHANGELOG.md
    reason: content is byte-identical to what the baseline scan already saw
    suggested_action: none

SUMMARY: 0 critical, 1 warnings, 1 info
```

Entries are keyed by **changed code file**, not by doc: one edit to a widely-referenced path produces one entry listing every affected doc, not one entry per doc.

Exit codes: audit → 0 OK / 1 error. Update → 0 clean or Info-only / 1 with Warning or Critical.

Commit `.doc-governance/map.md` — it is the shared baseline for the update mode.

## Slash-Commands

Después del `claude plugin marketplace add` + `claude plugin install` quedan **dos slashes literales** en la paleta:

- **`/doc-governance-skill:review`** — Flujo completo: revisar cambios, decidir qué docs actualizar, aplicar los cambios mínimos, y al final ofrece re-sellar el baseline (te pregunta antes de tocar nada). Viene de `commands/review.md`, que redirige al `SKILL.md` de la raíz. Empoderá al user, no lo reemplaza.
- **`/doc-governance-skill:update`** — Chequeo directo de drift: qué docs mencionan código que cambió desde el último baseline. Solo reporta, no edita. Viene de `commands/update.md`.

Ambos slashes están namespaceados como `<plugin>:<sub>` porque los archivos en `commands/` de un plugin siempre se prefijan con el nombre del plugin — no se puede exponer un `/doc-governance-skill` unqualified desde la ruta plugin. El root skill sigue siendo activable-por-intent en paralelo ("corré doc-governance-skill").

**Automatización sin agente:** los scripts `bin/audit.js` y `bin/update.js` siguen siendo callable directo desde terminal, CI o git hooks — sin pasar por el agente ni por el slash.

## Real Scenario
Change implemented:
- Added new authentication checks to API middleware
- Updated CI pipeline to run an additional security stage

Expected document routing:
- `README.md` for setup and operator-facing command changes
- `SECURITY.md` for security posture and disclosure-relevant changes
- `CONTRIBUTING.md` if contributor workflow or checks changed

Expected completion block:
```text
Action Taken: Multiple
Justification: Authentication behavior and CI security workflow changed.
Persisted Rule: Updated security and contributor-process routing guidance.
```

## Documents Evaluated By This Skill
- `README.md`
- `AGENTS.md`
- `CLAUDE.md`
- `CONTRIBUTING.md`
- `SECURITY.md`
- `CHANGELOG.md`
- `ARCHITECTURE.md`
- `OPERATIONS.md`
- `TROUBLESHOOTING.md`
- `API.md` and `docs/api/**`
- `docs/**`

## Update vs No-Update Criteria
Update docs when behavior, workflow, architecture, security, API, setup, CI/CD, or operations impact changes.

Do not update docs for behavior-neutral edits:
- formatting-only changes
- comment-only changes
- typo-only corrections
- pure renames without behavior impact
- internal refactors without maintainer/operator/user impact

## Security and Limitations
- The skill itself is documentation-governance logic; it does not execute deployment or runtime changes.
- Install scripts only copy local files and manage a marker-delimited block in `AGENTS.md`.
- The optional pre-commit hook is non-blocking and warning-only.
- This repository intentionally avoids opaque automation and external runtime dependencies.
- For public repositories, security and policy reporting contact is `contact@nandi.com.ar`.
- Trust boundary: `templates/AGENTS.append.md` is inserted into local `AGENTS.md`; install only from trusted sources and review template content before running installers.
- This skill does not fetch remote content, execute arbitrary commands, or modify files outside repository-scoped install targets.

## Uninstall and Maintenance
Uninstall local installation (run it from the repo you installed into; add `--yes` to skip the prompt):
```bash
cd <target-repo> && /path/to/doc-governance-skill/uninstall.sh
```

Looking for how to upgrade an existing install? See [Updating](#updating).

Maintenance guidance:
- Keep `SKILL.md` as the canonical source of behavior.
- Keep `templates/AGENTS.append.md` aligned with installed guidance.
- Run validation steps below before publishing updates.

## Validation (Reproducible)
### 1. Local File Validation
```bash
# Validate shell syntax
bash -n install.sh
bash -n uninstall.sh
bash -n templates/pre-commit-doc-check.sh

# Validate required skill metadata exists
grep -n '^name:' SKILL.md
grep -n '^description:' SKILL.md
```

### 2. Validate Discovery From GitHub
```bash
# Plugin path (canonical) — verify both manifests are valid JSON
node -e "JSON.parse(require('fs').readFileSync('.claude-plugin/plugin.json','utf8'))" && echo "plugin.json OK"
node -e "JSON.parse(require('fs').readFileSync('.claude-plugin/marketplace.json','utf8'))" && echo "marketplace.json OK"

# skills.sh path (fallback)
npx skills add NANDI-Services/doc-governance-skill --list
```

### 3. Validate Install + Uninstall Flow Locally
Run from a scratch repo, not from this checkout (the installer refuses to install onto itself):
```bash
SKILL=$PWD && cd "$(mktemp -d)" && git init -q
"$SKILL/install.sh" --yes
"$SKILL/install.sh" --yes   # idempotence check
"$SKILL/uninstall.sh" --yes
"$SKILL/uninstall.sh" --yes # idempotence check
```

### 4. Validate AGENTS Block Management
From the same scratch repo:
```bash
"$SKILL/install.sh" --yes
grep -n 'repo-doc-governance:start' AGENTS.md
grep -n 'repo-doc-governance:end' AGENTS.md
"$SKILL/uninstall.sh" --yes
```
If `AGENTS.md` has the start marker but no end marker, both scripts stop and change nothing; fix the markers and re-run.

## Publishing Readiness
Current repo is publication-oriented when these conditions pass:
- root `SKILL.md` includes valid YAML frontmatter (`name`, `description`)
- `.claude-plugin/plugin.json` is valid JSON with a `name` field
- `claude plugin install` picks up the plugin and auto-registers the root skill
- `install.sh` / `install.ps1` (team-bundling path) remain idempotent
- security and contribution policies are present (`SECURITY.md`, `CONTRIBUTING.md`)
- license and release checklist are present

See `RELEASE_CHECKLIST.md` for a concise pre-release runbook.

## License
This repository is released under the MIT License. See `LICENSE`.

## Lessons Learned

- [2026-07-18] Skills.sh listing is telemetry-driven; only `npx skills add` triggers indexing.
- [2026-07-18] A Claude Code plugin whose root is a `SKILL.md` (with no `skills/` dir and no `skills` manifest field) is auto-loaded as a single-skill plugin. Result: after `claude plugin install` the plugin's literal sub-slashes (from `commands/*.md`) and the auto-registered root skill (from `SKILL.md`) both appear. No duplicate root command file required.
- [2026-07-18] `claude plugin install <owner>/<repo>` **never worked** — the CLI resolves plugin names from configured marketplaces only, per the [official reference](https://code.claude.com/docs/en/plugins-reference#plugin-install). The install flow is two steps: `claude plugin marketplace add <owner>/<repo>` (requires `.claude-plugin/marketplace.json` in the repo) then `claude plugin install <plugin-name>@<marketplace-name>`. v0.5 ships a self-referencing `marketplace.json` (`name: nandi-services`) so this repo is really installable.
