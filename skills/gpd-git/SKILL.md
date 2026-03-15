---
name: gpd-git
description: Execute the repository-local git workflow for /Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot only. Use when asked to initialize, commit, sync, or push this repository with strict path and SSH-remote checks, append-only docs/GIT_PUSH_LOG.md updates, and local-branch commits.
---

# gpd-git

This skill is hard-scoped to one repository only:

- repo root: `/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot`
- canonical remote: `git@github.com:RicardoXuu/GPD_Add.git`

The skill may be installed either inside this repository or under `~/.codex/skills`, but it must always be executed with the current working directory set to the repository root above.

If either the working-directory root or `origin` remote does not match, refuse to continue.

## When to use

- The user says `$GPD_Git` or `GPD_Git`
- The user says `$gpd-git` or `gpd-git`
- Legacy compatibility: if the user still says `GPD_Git`, treat it as the same skill
- The user asks to initialize git for this repository
- The user asks to commit, sync, or push this repository

## Bootstrap workflow

If the repository is not initialized yet, run:

```bash
bash skills/gpd-git/scripts/init_repo.sh
```

Bootstrap guarantees:

- initialize git on branch `local`
- enforce repo scope to this project path
- configure `origin` as `git@github.com:RicardoXuu/GPD_Add.git`
- do not create commits
- do not push
- do not operate on any other repository even if the skill is globally installed

## Commit / push workflow

1. Inspect the real staged or working diff.
2. Update `docs/GIT_PUSH_LOG.md` first.
3. Write one new append-only entry at EOF with heading `## YYYY-MM-DD HH:MM`.
4. Use a semantic summary derived from the change, not a filename list.
5. Run:

```bash
bash skills/gpd-git/scripts/push_local.sh --no-push [--tag <tag>] [--star] [summary...]
```

6. Only omit `--no-push` when the user explicitly wants a push.

## Supported tags

- `test`
- `debug`
- `add_ini`
- `hotpatch`
- `refactor`
- `docs`
- `chore`

## Hard rules

- `docs/GIT_PUSH_LOG.md` is owned by this skill only.
- `docs/AI_CHANGELOG.md` is not a substitute for the git push log.
- Keep development on branch `local`.
- Never use this skill to operate on another repository.
