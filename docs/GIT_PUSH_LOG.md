# Git Push Log

This file is reserved for `GPD_Git` pre-commit update checks and append-only execution records.

## Rules

- Only `GPD_Git` may append to this file.
- Codex or other AI agents must not edit this file during normal development turns.
- If workflow ownership changes, update [../Agent.md](../Agent.md) and [PROJECT_PLAN.md](PROJECT_PLAN.md) first.

The current live split is:

- `docs/GIT_PUSH_LOG.md`: `GPD_Git` only
- `docs/AI_CHANGELOG.md`: AI-generated update history

## Entry Format (Append-Only)

Each new entry should capture:

- a heading in the form `## YYYY-MM-DD HH:MM`
- what changed
- which scripts or contracts were affected
- whether the change is stable, partial, or compatibility-only
- which document in `docs/` was updated alongside the code

Each new entry must be appended at the end of this file so repeated updates on the same day remain in true chronological order.

## Additional `GPD_Git` Requirements

- The staged file must keep all existing content byte-identical and add the new entry only at EOF.
- The first non-empty appended line must be the timestamp heading for the new entry.
- Each new entry must contain at least two non-heading lines that actually describe the commit.
- Do not use placeholder-only summaries, filename inventories, or generic text such as `update files`.
- If staged changes touch `src/` or `skills/`, the entry must explicitly describe input/output impact, key paths, written files, exported artifacts, or runtime implications.
- The changelog must be written from the real staged diff and project context, not from a mechanical file list.

## 2026-03-15 20:51

- Added a dedicated `docs/designs/` execution layer so each main figure now has a panel-level upgrade brief, expected source tables, Add_26 landing paths, and a validation checklist for later implementation.
- The governance docs now treat those design specs as the standard onboarding route for future AI sessions, and they explicitly keep the manuscript target aligned with publication-grade figure composition, annotation density, and visual consistency.
- The repository git workflow is now maintained under `skills/gpd-git/`, with the older skill name kept only as a compatibility alias rather than as a second maintained skill tree.
- Runtime impact: the global Codex entry resolves through a symlink to `/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/skills/gpd-git`, so commit scripts, push behavior, and later skill edits all read one shared source of truth.
