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

If the active task is primarily about the multi-page website scaffold, website backend, upload workflow, deployment bundle, or site-wide frontend design, continue by loading:

7. [web_design/AGENT.md](web_design/AGENT.md)
8. [web_design/MEMORY.md](web_design/MEMORY.md)
9. the relevant `web_design/docs/*.md` files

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
- Treat `web_design/` as the sanctioned exception for the new multi-page website project. Website pages, backend stubs, site-only docs, deployment scripts, and site-specific data contracts should be kept inside `web_design/`, not mixed back into `src/Add_26/Fig_6/`.
- All new Add_26-generated artifacts must write into the matching `Add_26` output roots: figures to `figures/Add_26/`, reports to `reports/Add_26/`, results to `results/Add_26/`, and reusable intermediate tables or caches to `data/Add_26/`.
- Canonical Add_26 figure delivery is panel-first: each panel must be saved as an independent output file. Do not merge multiple manuscript panels into a single saved figure unless the user explicitly asks for a composite assembly file.
- Plot titles are off by default for manuscript panels. Put panel intent, assumptions, and layout notes into concise script comments instead of embedding large titles or figure-caption text into the plotted output.
- Never overwrite original raw inputs under `data/` when preparing Add_26 analyses. Any derived tables, caches, or temporary staging files must be written as separate files under `data/Add_26/` or another explicit Add_26 output directory.
- New formal scripts should begin with a compact header comment that states the expected run directory, R or Python environment assumptions, required packages, main inputs, and main outputs. Prefer simple project-relative paths and avoid unnecessary path-discovery or defensive wrapper logic when the repository contract already defines the run location.

## Figure iteration gate

- Figure work in this repository is continuous optimization, not random style sampling.
- Before editing any figure-generation code, the AI must inspect the current rendered outputs for the active panel or figure, not just the source code.
- Before editing, the AI must write down a concrete problem list for the current output. The list must describe real visible failures such as label collision, unreadable density, broken hierarchy, poor color contrast, bad spacing, wrong panel logic, or misleading grouping.
- The problem list must be specific enough to justify each planned code change. Do not make broad aesthetic claims without tying them to visible output defects.
- Do not change color systems, layout structure, label strategy, or chart type as blind experimentation. Each visual change must answer an identified problem from the current output.
- If a rendered figure is still poor after an iteration, record that honestly as `failed`, `not yet acceptable`, or equivalent language in the progress note or changelog. Do not describe low-quality trial output as publication-grade.
- When a figure remains unstable, prefer fewer, more defensible changes per iteration so the effect of each modification can be evaluated from the new output.
- If the AI cannot inspect the rendered output in the current turn, it must not pretend to have visually validated the figure. In that case it should explicitly state that visual review is incomplete.
- Private or exploratory chat notes are not a canonical dependency. If a discussion produces durable project rules, figure-review criteria, or redesign targets, those points must be distilled into `AGENT.md`, `MEMORY.md`, `docs/PROJECT_PLAN.md`, `docs/RUNTIME_SPEC.md`, or the relevant `docs/designs/Fig_*.md` file before the chat notes are discarded or ignored.
- Formal figure review must cover both aesthetics and truthfulness. The AI must explicitly check whether curated traits, categories, groups, thresholds, and panel scope are being dropped, merged, saturated, or visually overstated by the current implementation.
- For major figure revisions, the canonical repository state should preserve enough formal guidance that a new session can proceed without reading any private chat archive: at minimum this means clear panel goals, stable review criteria, and output-contract expectations in the official docs.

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
- Preserve that identity even after the website expansion: the new site is a resource-delivery layer attached to the analysis repository, and its engineering boundary is explicitly contained inside `web_design/`.
- Keep the figure target at high-journal level: readable at single-column width, visually consistent across panels, and explicit about key inputs, thresholds, and statistical outputs.
