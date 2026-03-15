# AI Changelog

This file records AI-generated repository updates and documentation changes.

It must remain completely separate from [GIT_PUSH_LOG.md](GIT_PUSH_LOG.md), which is reserved for `gpd-git` only.

## 2026-03-15 19:50

### Governance baseline, figure-redesign plan, and repo-local git skill initialized

- Added [../Agent.md](../Agent.md) as the repository-level AI contract, fixing the project identity, local-skill trigger rule, Add_26-first code boundary, Nature-level figure-quality target, and the separation between `docs/AI_CHANGELOG.md` and `docs/GIT_PUSH_LOG.md`.
- Added [PROJECT_PLAN.md](PROJECT_PLAN.md) to synthesize the three Deep Chat notes into a real execution plan, correct the reference-paper baseline to `SingleCellGGM` plus `SpacGPA`, and define figure-specific redesign goals, importance, difficulty, and execution order for Fig 1 to Fig 5.
- Added [RUNTIME_SPEC.md](RUNTIME_SPEC.md) to lock the runtime style for this repository: script-first analysis, R-first but Python-compatible implementation, Linux-safe path handling, Add_26-only new code placement, and publication-grade figure design rules.
- Added [GIT_PUSH_LOG.md](GIT_PUSH_LOG.md) as the append-only git sync log owned by `gpd-git`, and added [../.gitignore](../.gitignore) to keep local data, outputs, caches, and manuscript reference PDFs out of future sync by default.
- Added a repository-local git skill bundle under [../skills/gpd-git/SKILL.md](../skills/gpd-git/SKILL.md) with bootstrap and push scripts that are hard-scoped to this repository path and SSH remote, so later git operations do not spill into other projects.
- Executed the local bootstrap flow from [../skills/gpd-git/scripts/init_repo.sh](../skills/gpd-git/scripts/init_repo.sh), so the repository is now initialized on branch `local` with `origin` fixed to `git@github.com:RicardoXuu/GPD_Add.git`, without any commit or push.

## 2026-03-15 20:22

### Figure-specific design specs added for fast AI onboarding and implementation alignment

- Added [designs/Fig_1.md](designs/Fig_1.md) through [designs/Fig_5.md](designs/Fig_5.md) under `docs/designs/`, converting the three Deep Chat notes into figure-specific execution specs with panel-level redesign goals, code landing plans under `src/Add_26/`, expected source tables, plotting outputs, and validation checklists.
- Updated [../Agent.md](../Agent.md) so future AI sessions treat `docs/PROJECT_PLAN.md` plus the relevant `docs/designs/Fig_*.md` file as the canonical onboarding path before touching figure code.
- Updated [PROJECT_PLAN.md](PROJECT_PLAN.md) to register `docs/designs/` as the detailed design layer that sits below the project-level plan and above implementation scripts.
- Updated [RUNTIME_SPEC.md](RUNTIME_SPEC.md) to require synchronization between figure implementation and the new design docs whenever panel structure, script split, or output contracts change.

## 2026-03-15 20:44

### gpd-git hardened for global installation while preserving repo-only scope

- Updated [../skills/gpd-git/SKILL.md](../skills/gpd-git/SKILL.md) so the workflow is explicitly allowed to live either inside the repository or under `~/.codex/skills`, while still requiring execution from the fixed repository root `/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot`.
- Patched [../skills/gpd-git/scripts/init_repo.sh](../skills/gpd-git/scripts/init_repo.sh) to validate the current working directory instead of the script install path, and to create/switch to `local` without renaming `main` when both branches should coexist.
- Patched [../skills/gpd-git/scripts/push_local.sh](../skills/gpd-git/scripts/push_local.sh) to use the same working-directory-based repo guard, so a globally installed skill can still commit and push only this repository's `local` branch.
- Updated [../skills/gpd-git/agents/openai.yaml](../skills/gpd-git/agents/openai.yaml) so future sessions receive the corrected execution rule in the UI-facing default prompt.
- Installed the same skill bundle into `~/.codex/skills/gpd-git`, so future conversations can discover a global `gpd-git` skill while the scripts still refuse to operate outside `/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot`.

## 2026-03-15 20:46

### Global gpd-git deployment switched from copied files to a project-owned symlink

- Replaced the standalone global `~/.codex/skills/gpd-git` copy with a symlink target strategy so the global skill entry now points back to this repository's canonical [../skills/gpd-git](../skills/gpd-git) directory.
- This change removes the risk of local and global skill definitions drifting apart, because future edits only need to touch the project-owned skill files under `skills/gpd-git/`.

## 2026-03-15 20:49

### Canonical skill naming unified to gpd-git with GPD_Git kept only as a legacy alias

- Renamed the repository-owned skill directory from `skills/GPD_Git/` to [../skills/gpd-git/](../skills/gpd-git/) and updated the skill metadata so `gpd-git` is now the single canonical name used in-path, in UI metadata, and in repository documentation.
- Updated [../Agent.md](../Agent.md), [RUNTIME_SPEC.md](RUNTIME_SPEC.md), and [GIT_PUSH_LOG.md](GIT_PUSH_LOG.md) to use `gpd-git` consistently, while keeping `GPD_Git` documented only as a backward-compatible alias for future conversations that still mention the old name.
- Repointed the global `~/.codex/skills/gpd-git` symlink to the renamed repository path and removed the now-obsolete empty `skills/GPD_Git/` directory skeleton, so both local and global entry points now resolve to the same canonical path.
