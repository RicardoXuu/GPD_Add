# GPD_Add Agent Principles

These rules are repository-level and must survive new conversations, context compression, and model changes.

## Startup read order

Every AI tool that starts a new conversation in this repository must strictly follow this file first, then quickly load the current project context from:

1. [MEMORY.md](MEMORY.md)
2. [docs/PROJECT_PLAN.md](docs/PROJECT_PLAN.md)
3. [docs/RUNTIME_SPEC.md](docs/RUNTIME_SPEC.md)
4. [docs/AI_CHANGELOG.md](docs/AI_CHANGELOG.md)
5. [docs/GIT_PUSH_LOG.md](docs/GIT_PUSH_LOG.md)
6. the remaining relevant `docs/*.md` files for the active task, especially the matching `docs/designs/Fig_*.md`

Do not start implementation from stale assumptions when these files define the current project direction, runtime contract, documentation boundary, or figure-design target.

## Repository identity

- Root path: `/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot`
- Canonical remote: `git@github.com:RicardoXuu/GPD_Add.git`
- Manuscript target: figure and evidence-chain refinement for `A gene program dictionary of human cells`

## Repository memory

- [MEMORY.md](MEMORY.md) is the compact cross-session memory for durable project style only.
- `MEMORY.md` must stay concise, highly abstracted, and rule-based. Do not turn it into a changelog or task note dump.
- If a new conversation needs fast project orientation, treat `MEMORY.md` as the style baseline and the `docs/` files as the detailed contract layer.
- When `MEMORY.md` is changed, keep the update focused on durable repository style rather than task-specific details.

## Skills

A skill is a set of local instructions to follow that is stored in a `SKILL.md` file.

### Available skills

- `GPD-Git`: Execute the repository-local git workflow for this repository, including append-only updates to `docs/GIT_PUSH_LOG.md`, semantic commit summaries, tag handling, branch checks, and push to `origin/local`. (file: `skills/GPD-Git/SKILL.md`)

### Skill trigger rule

- If the user says `$GPD-Git` or `GPD-Git`, load and follow `skills/GPD-Git/SKILL.md`.
- Do not use `git-push` as the canonical push skill in this repository; the project-specific `GPD-Git` name exists to avoid cross-repository collisions.
- Treat this repository-local skill as the canonical implementation for push behavior in this project, even if a global skill with a similar purpose is installed.

## Log ownership

- `docs/AI_CHANGELOG.md` is the only log file for Codex, Copilot, Claude, Gemini, or other AI-generated project updates.
- `docs/GIT_PUSH_LOG.md` is reserved for `$GPD-Git` only.
- No AI agent may edit `docs/GIT_PUSH_LOG.md` during a normal development turn.
- The only allowed path for updating `docs/GIT_PUSH_LOG.md` is the `$GPD-Git` workflow.
- If an AI development turn changes any repository file, the same turn must also update `docs/AI_CHANGELOG.md`.
- This AI changelog rule is mandatory for script changes, source-code changes, workflow changes, output-contract changes, and documentation changes that alter how the project is operated.
- `docs/AI_CHANGELOG.md` entries must summarize both the change itself and its practical impact on inputs, outputs, execution behavior, or downstream figure analysis.
- Treat missing `docs/AI_CHANGELOG.md` updates after AI-written file changes as a policy violation, not as an optional documentation omission.

## Workflow boundaries

- Do not mix AI update notes with `GPD-Git` pre-commit records.
- If a code or contract change needs documentation during development, write it into `docs/AI_CHANGELOG.md` and the relevant manual pages.
- If a change requires altering `docs/GIT_PUSH_LOG.md` policy, update this file and `docs/PROJECT_PLAN.md` first, then update the `GPD-Git` skill.
- Keep new implementation Add_26-first: all new figure-redesign scripts should land under `src/Add_26/Fig_*`, not inside legacy `src/Fig_*`.

## MEMORY.md maintenance triggers

AI tools must dynamically update [MEMORY.md](MEMORY.md) when any of the following changes produce a durable style shift:

- `docs/` markdown files change in a way that alters project style, documentation style, workflow framing, naming conventions, directory semantics, or code-organization rules.
- The user explicitly asks to change project style, such as coding conventions, file naming, directory layout, documentation structure, or workflow design.
- During implementation or review, an AI tool identifies a durable style improvement that should become a repository-wide norm instead of remaining an ad hoc local decision.

When updating `MEMORY.md`:

- keep the content concise and high-signal
- record style rules, not transient task status
- prefer editing existing rules over adding repetitive new bullets
- update `docs/AI_CHANGELOG.md` in the same turn because the repository policy treats style-rule changes as meaningful project updates

## Canonical output and figure contract

- Keep formal outputs compatible with the existing `figures/`, `results/`, and `reports/` contract unless the project docs are updated in the same change.
- Prefer extending canonical figure scripts under `src/Add_26/Fig_*` over adding disconnected one-off wrappers when the same behavior can be parameterized clearly.
- Preserve the current project identity as a data-analysis and visualization repository, not a software-product or algorithm-development repository.
- Keep the figure target at high-journal level: readable at single-column width, visually consistent across panels, and explicit about key inputs, thresholds, and statistical outputs.
