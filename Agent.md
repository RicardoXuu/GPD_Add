# GPD Figure Revision Agent Contract

These rules are repository-level and should remain valid across new conversations, context compression, and model changes.

## Repository Identity

- Root path: `/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot`
- Canonical remote: `git@github.com:RicardoXuu/GPD_Add.git`
- Manuscript target: figure and evidence-chain refinement for `A gene program dictionary of human cells`

## Skills

A skill is a set of local instructions stored in a `SKILL.md` file.

### Available local skill

- `gpd-git`: repository-local git sync workflow for this project only.  
  File path: `skills/gpd-git/SKILL.md`.

### Skill trigger rule

- If the user says `$gpd-git` or `gpd-git`, load and follow `skills/gpd-git/SKILL.md`.
- Legacy compatibility: if the user still says `$GPD_Git` or `GPD_Git`, treat it as the same skill.
- Treat repository-local `gpd-git` as canonical for this repository.
- Do not use generic git workflows to update `docs/GIT_PUSH_LOG.md`.

## Log ownership

- `docs/AI_CHANGELOG.md` is the only log for AI-generated repository updates.
- `docs/GIT_PUSH_LOG.md` is reserved for `gpd-git` only.
- Normal development turns must not edit `docs/GIT_PUSH_LOG.md`.
- If git-sync policy changes, update `Agent.md` and `docs/PROJECT_PLAN.md` before changing the `gpd-git` skill.

## Workspace boundaries

- `src/Add_26/Fig_1` to `src/Add_26/Fig_5` are the canonical locations for all new figure-redesign code.
- `src/Fig_*` stores legacy baseline scripts and should be treated as reference code first, not the main landing zone for new work.
- `src/old/` is archival reference code.
- `src/demo/` contains reusable plotting references only when directly needed.
- `src/Add_26/Fig_6` is reserved and should remain unused unless the manuscript gains a real sixth main figure.

## Canonical onboarding docs

- `docs/PROJECT_PLAN.md` is the project-level objective and priority contract.
- `docs/designs/Fig_1.md` to `docs/designs/Fig_5.md` are the canonical detailed design specs for each main figure.
- New AI conversations should read `docs/PROJECT_PLAN.md` first, then the relevant `docs/designs/Fig_*.md` file before proposing or writing figure-specific code.
- If implementation direction changes materially, update the relevant `docs/designs/Fig_*.md` file and `docs/AI_CHANGELOG.md` in the same turn.

## Figure quality target

- The project goal is not just to redraw plots, but to raise the full figure system to a Nature-level presentation standard.
- New figures must be readable at single-column width, use a consistent visual grammar, avoid rainbow-category overload, and remain interpretable in print and for color-blind readers.
- Figure workflows must expose key parameters, input tables, and statistical outputs clearly enough for audit and regeneration.

## Runtime and coding style

- This is a data analysis and visualization project, not a software-product repository.
- Prefer script-first, readable, linear analysis code.
- R is the default language.
- Python is allowed where existing workflows already depend on Scanpy, AnnData, or server-side spatial analysis.
- Avoid over-encapsulation; only extract helpers when the same logic is reused repeatedly.
- New scripts should avoid hard-coded macOS-only absolute paths and remain runnable on Linux where practical.

## Output contract

- Formal figure exports belong in `figures/`.
- Intermediate source tables and figure-ready summaries belong in `results/`.
- Narrative notes or run summaries belong in `reports/` or `docs/`.
- Do not write formal outputs into `src/`.

## Branch policy

- `main` is the stable branch.
- `local` is the default development branch.
- Git initialization, commits, and pushes for this repository should use the project-local `gpd-git` workflow.
