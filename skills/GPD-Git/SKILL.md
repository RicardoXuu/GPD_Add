---
name: GPD-Git
description: Execute the repository-local git workflow for /Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot only. Use when asked to commit, sync, or push this repository with strict path and SSH-remote checks, append-only docs/GIT_PUSH_LOG.md updates, and local-branch commits.
---

# GPD-Git

This skill is hard-scoped to one repository only:

- repo root: `/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot`
- canonical remote: `git@github.com:RicardoXuu/GPD_Add.git`

The skill may be installed either inside this repository or under `~/.codex/skills`, but it must always be executed with the current working directory set to the repository root above.

If either the working-directory root or `origin` remote does not match, refuse to continue.

## When to use

- The user says `$GPD-Git` or `GPD-Git`
- The user asks to commit, sync, or push this repository

## Commit / push workflow

1. Inspect the real staged or working diff.
2. Update `docs/GIT_PUSH_LOG.md` first.
3. Write one new append-only entry at EOF with heading `## YYYY-MM-DD HH:MM`.
4. Use a semantic summary derived from the change, not a filename list.
5. Create the local commit first with:

```bash
bash skills/GPD-Git/scripts/push_local.sh --no-push [--tag <tag>] [--star] [summary...]
```

6. After the commit succeeds, always run the push step in a separate command with safe escalation:

```bash
git push -u origin local
```

7. The push is part of the default `GPD-Git` execution contract. Do not require the user to invoke the skill a second time just to send the finished commit.
8. The push command must be executed as its own independently escalated step, not bundled inside the local commit command. This keeps approval scope narrow and makes commit success and push success separately observable.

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
- Do not stop after `--no-push` during normal `GPD-Git` use. A completed `GPD-Git` run means local commit plus remote push unless the repository or remote guard fails.
