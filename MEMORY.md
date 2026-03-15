# GPD_Add Memory

This file is the compact cross-session memory for durable project style only.

Keep it short, rule-based, and stable. Do not turn it into a task log, meeting note, or miscellaneous idea dump.

## Project Style

- Keep the repository Add_26-first: new figure-redesign work should attach to `src/Add_26/Fig_*`, while `src/Fig_*`, `src/old/`, and `src/demo/` remain reference layers.
- Treat the project as a data-analysis and visualization revision repository, not as a software-product or algorithm-development repository.
- Prefer script-first, readable, linear workflows over heavy abstraction or framework-style wrapping.
- Keep R as the default language; use Python only when existing AnnData, Scanpy, spatial, or server-side workflows make it the clearer choice.
- Design new scripts so they remain Linux-safe where practical and do not depend on macOS-only absolute paths.
- Keep the publication target explicit: figures should aim for high-journal readability, restrained color use, strong annotation discipline, and reproducible evidence flow.

## Documentation Style

- Write docs as operational contracts, not promotional summaries.
- State scope clearly with terms such as `stable`, `partial`, `scaffold`, or equivalent language when a workflow is not final.
- For each workflow change, document the input path, output path, key written artifacts, and the script or directory that owns the contract.
- Prefer concise headings, direct bullets, and file-path-explicit references over long narrative digressions.
- Keep logs and manuals separate: `docs/AI_CHANGELOG.md` for AI development history and `docs/GIT_PUSH_LOG.md` for `$GPD-Git`.

## Code Style

- Keep parameters, paths, thresholds, and output locations explicit instead of hiding them behind implicit side effects.
- Reuse shared helpers only when the same plotting or data-shaping logic is clearly repeated; avoid premature helper layers.
- Name scripts by figure and task contract, not by temporary experiment labels.
- Prefer figure-ready intermediate tables or manifests when multiple panels need to share the same ordered inputs, labels, or statistics.
- For compute-heavy or server-side steps, keep cache handling, intermediate artifacts, and environment assumptions explicit enough for later reruns.

## Maintenance Rule

- Update this file only when a style rule becomes durable across the repository.
- If a change is temporary, experimental, or task-specific, record it elsewhere instead of adding noise here.
