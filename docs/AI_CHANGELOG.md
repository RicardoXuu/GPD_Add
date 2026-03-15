# AI Changelog

This file records AI-generated repository updates and documentation changes.

It must remain completely separate from [GIT_PUSH_LOG.md](GIT_PUSH_LOG.md), which is reserved for `GPD_Git` only.

## 2026-03-15 19:50

### Governance baseline, figure-redesign plan, and repo-local git skill initialized

- Added [../Agent.md](../Agent.md) as the repository-level AI contract, fixing the project identity, local-skill trigger rule, Add_26-first code boundary, Nature-level figure-quality target, and the separation between `docs/AI_CHANGELOG.md` and `docs/GIT_PUSH_LOG.md`.
- Added [PROJECT_PLAN.md](PROJECT_PLAN.md) to synthesize the three Deep Chat notes into a real execution plan, correct the reference-paper baseline to `SingleCellGGM` plus `SpacGPA`, and define figure-specific redesign goals, importance, difficulty, and execution order for Fig 1 to Fig 5.
- Added [RUNTIME_SPEC.md](RUNTIME_SPEC.md) to lock the runtime style for this repository: script-first analysis, R-first but Python-compatible implementation, Linux-safe path handling, Add_26-only new code placement, and publication-grade figure design rules.
- Added [GIT_PUSH_LOG.md](GIT_PUSH_LOG.md) as the append-only git sync log owned by `GPD_Git`, and added [../.gitignore](../.gitignore) to keep local data, outputs, caches, and manuscript reference PDFs out of future sync by default.
- Added a repository-local git skill bundle under [../skills/GPD_Git/SKILL.md](../skills/GPD_Git/SKILL.md) with bootstrap and push scripts that are hard-scoped to this repository path and SSH remote, so later git operations do not spill into other projects.
- Executed the local bootstrap flow from [../skills/GPD_Git/scripts/init_repo.sh](../skills/GPD_Git/scripts/init_repo.sh), so the repository is now initialized on branch `local` with `origin` fixed to `git@github.com:RicardoXuu/GPD_Add.git`, without any commit or push.
