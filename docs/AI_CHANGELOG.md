# AI Changelog

This file records AI-generated repository updates and documentation changes.

It must remain completely separate from [GIT_PUSH_LOG.md](GIT_PUSH_LOG.md), which is reserved for `GPD-Git` only.

## 2026-03-15 19:50

### Governance baseline, figure-redesign plan, and project git workflow initialized

- Added [../AGENT.md](../AGENT.md) as the repository-level AI contract, fixing the project identity, local skill trigger rule, Add_26-first code boundary, Nature-level figure-quality target, and the separation between `docs/AI_CHANGELOG.md` and `docs/GIT_PUSH_LOG.md`.
- Added [PROJECT_PLAN.md](PROJECT_PLAN.md) to synthesize the three Deep Chat notes into a real execution plan, correct the reference-paper baseline to `SingleCellGGM` plus `SpacGPA`, and define figure-specific redesign goals, importance, difficulty, and execution order for Fig 1 to Fig 5.
- Added [RUNTIME_SPEC.md](RUNTIME_SPEC.md) to lock the runtime style for this repository: script-first analysis, R-first but Python-compatible implementation, Linux-safe path handling, Add_26-only new code placement, and publication-grade figure design rules.
- Added [GIT_PUSH_LOG.md](GIT_PUSH_LOG.md) as the append-only git sync log owned by `GPD-Git`, and added [../.gitignore](../.gitignore) to keep local data, outputs, caches, and manuscript reference PDFs out of future sync by default.
- Added a repository-local git skill bundle under [../skills/GPD-Git/SKILL.md](../skills/GPD-Git/SKILL.md) with strict repository scoping and local-branch push logic, so later git operations do not spill into other projects.
- Completed the initial repository bootstrap so the repository now tracks `origin` at `git@github.com:RicardoXuu/GPD_Add.git` and uses `local` as the development branch.

## 2026-03-15 20:22

### Figure-specific design specs added for fast AI onboarding and implementation alignment

- Added [designs/Fig_1.md](designs/Fig_1.md) through [designs/Fig_5.md](designs/Fig_5.md) under `docs/designs/`, converting the three Deep Chat notes into figure-specific execution specs with panel-level redesign goals, code landing plans under `src/Add_26/`, expected source tables, plotting outputs, and validation checklists.
- Updated [../AGENT.md](../AGENT.md) so future AI sessions treat `docs/PROJECT_PLAN.md` plus the relevant `docs/designs/Fig_*.md` file as the canonical onboarding path before touching figure code.
- Updated [PROJECT_PLAN.md](PROJECT_PLAN.md) to register `docs/designs/` as the detailed design layer that sits below the project-level plan and above implementation scripts.
- Updated [RUNTIME_SPEC.md](RUNTIME_SPEC.md) to require synchronization between figure implementation and the new design docs whenever panel structure, script split, or output contracts change.

## 2026-03-15 20:44

### GPD-Git hardened for global installation while preserving repo-only scope

- Updated [../skills/GPD-Git/SKILL.md](../skills/GPD-Git/SKILL.md) so the workflow is explicitly allowed to live either inside the repository or under `~/.codex/skills`, while still requiring execution from the fixed repository root `/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot`.
- Patched [../skills/GPD-Git/scripts/push_local.sh](../skills/GPD-Git/scripts/push_local.sh) to use a working-directory-based repo guard, so a globally installed skill can still commit and push only this repository's `local` branch.
- Updated [../skills/GPD-Git/agents/openai.yaml](../skills/GPD-Git/agents/openai.yaml) so future sessions receive the corrected execution rule in the UI-facing default prompt.
- Installed the same skill bundle into `~/.codex/skills/GPD-Git`, so future conversations can discover the project-specific git skill while the script still refuses to operate outside `/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot`.

## 2026-03-15 20:46

### Global GPD-Git deployment switched from copied files to a project-owned symlink

- Replaced the standalone global `~/.codex/skills/GPD-Git` copy with a symlink target strategy so the global skill entry now points back to this repository's canonical [../skills/GPD-Git](../skills/GPD-Git) directory.
- This change removes the risk of local and global skill definitions drifting apart, because future edits only need to touch the project-owned skill files under `skills/GPD-Git/`.

## 2026-03-15 20:49

### Canonical skill naming unified to GPD-Git

- Renamed the repository-owned skill directory from an older mixed-style layout to [../skills/GPD-Git/](../skills/GPD-Git/) and updated the skill metadata so `GPD-Git` is now the single canonical name used in-path, in UI metadata, and in repository documentation.
- Updated [../AGENT.md](../AGENT.md), [RUNTIME_SPEC.md](RUNTIME_SPEC.md), and [GIT_PUSH_LOG.md](GIT_PUSH_LOG.md) to use `GPD-Git` consistently, removing prior mixed naming from the active governance layer.
- Repointed the global `~/.codex/skills/GPD-Git` symlink to the renamed repository path and removed the now-obsolete old skill skeleton, so both local and global entry points now resolve to the same canonical path.

## 2026-03-15 21:00

### Repository startup contract promoted to AGENT plus durable MEMORY layer

- Renamed the repository entry file from its previous mixed-case form to [../AGENT.md](../AGENT.md) and rewrote it into a stricter startup contract with explicit read order, repository-memory rules, skill ownership, changelog requirements, and Add_26-first workflow boundaries for future AI sessions.
- Added [../MEMORY.md](../MEMORY.md) as a compact cross-session style baseline so new conversations can learn the repository's durable coding, documentation, and figure-design norms without re-reading every task-specific document.
- Updated [PROJECT_PLAN.md](PROJECT_PLAN.md) and [RUNTIME_SPEC.md](RUNTIME_SPEC.md) so the governance stack is now `AGENT.md` -> `MEMORY.md` -> `docs/` contracts, reducing onboarding ambiguity and making style changes easier to keep consistent across future figure work.
- Patched [../skills/GPD-Git/scripts/push_local.sh](../skills/GPD-Git/scripts/push_local.sh) to recognize `AGENT.md` in its docs-only tag logic, so future governance-only commits are still classified correctly after the repository entry file rename.

## 2026-03-15 21:15

### GPD-Git standardized as the only active skill name and bootstrap helper retired

- Renamed the active repository-local skill from its previous lower-case form to canonical [../skills/GPD-Git/SKILL.md](../skills/GPD-Git/SKILL.md), and updated [../AGENT.md](../AGENT.md), [RUNTIME_SPEC.md](RUNTIME_SPEC.md), [MEMORY.md](../MEMORY.md), and [GIT_PUSH_LOG.md](GIT_PUSH_LOG.md) so they no longer present mixed skill names.
- Removed the obsolete bootstrap helper because this project already has a fixed repository root, fixed remote, and a stable `local` workflow; the skill now covers commit and push behavior only.
- Updated [../skills/GPD-Git/agents/openai.yaml](../skills/GPD-Git/agents/openai.yaml) and [../skills/GPD-Git/scripts/push_local.sh](../skills/GPD-Git/scripts/push_local.sh) so prompts, error messages, and path contracts use `GPD-Git`, `AGENT.md`, and the post-bootstrap workflow consistently.
- Normalized historical documentation text so future AI sessions do not inherit stale mixed naming, mixed case file references, or a live bootstrap-script path from the active governance layer.
