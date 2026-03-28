# GPD_Add Memory

This file is the compact cross-session memory for durable project style only.

Keep it short, rule-based, and stable. Do not turn it into a task log, meeting note, or miscellaneous idea dump.

## Project Style

- Keep the repository Add_26-first: new figure-redesign work should attach to `src/Add_26/Fig_*`, while `src/Fig_*`, `src/old/`, and `src/demo/` remain reference layers.
- Treat Add_26 outputs as four-way separated contracts: figures in `figures/Add_26/`, reports in `reports/Add_26/`, final result tables in `results/Add_26/`, and reusable intermediate data in `data/Add_26/`.
- Treat the project as a data-analysis and visualization revision repository, not as a software-product or algorithm-development repository.
- Treat `web_design/` as a self-contained website subproject for the new multi-page resource site; keep its docs, site assets, backend stubs, data roots, scripts, and archives inside `web_design/`.
- Prefer script-first, readable, linear workflows over heavy abstraction or framework-style wrapping.
- Keep R as the default language; use Python only when existing AnnData, Scanpy, spatial, or server-side workflows make it the clearer choice.
- Design new scripts so they remain Linux-safe where practical and do not depend on macOS-only absolute paths.
- Keep the publication target explicit: figures should aim for high-journal readability, restrained color use, strong annotation discipline, and reproducible evidence flow.
- Save manuscript panels independently by default; do not make merged multi-panel export files part of the canonical Add_26 output unless the user explicitly requests composite assembly assets.
- Keep plot titles off by default for formal panels and carry panel intent in succinct script comments instead.
- Never overwrite raw inputs; any derived or temporary tables belong in Add_26 output directories with explicit new filenames.
- Treat figure iteration as an evidence-driven review loop: inspect current outputs, summarize visible failures, then change code. Do not use random style churn as a substitute for design reasoning.
- Keep durable review knowledge in formal contract files, not in private chat archives. If an exploratory discussion changes how figures should be reviewed, validated, or delivered, distill that rule into the repository docs before treating the discussion file as disposable.
- When the active task is website-facing, read the root contracts first and then defer to `web_design/AGENT.md`, `web_design/MEMORY.md`, and `web_design/docs/` as the local contract layer.

## Documentation Style

- Write docs as operational contracts, not promotional summaries.
- State scope clearly with terms such as `stable`, `partial`, `scaffold`, or equivalent language when a workflow is not final.
- For each workflow change, document the input path, output path, key written artifacts, and the script or directory that owns the contract.
- Prefer concise headings, direct bullets, and file-path-explicit references over long narrative digressions.
- Keep logs and manuals separate: `docs/AI_CHANGELOG.md` for AI development history and `docs/GIT_PUSH_LOG.md` for `$GPD-Git`.

## Code Style

- Keep parameters, paths, thresholds, and output locations explicit instead of hiding them behind implicit side effects.
- Start formal scripts with a short environment header that states run directory, package dependencies, inputs, and outputs.
- Reuse shared helpers only when the same plotting or data-shaping logic is clearly repeated; avoid premature helper layers.
- Name scripts by figure and task contract, not by temporary experiment labels.
- Prefer figure-ready intermediate tables or manifests when multiple panels need to share the same ordered inputs, labels, or statistics.
- Treat resource-style figures as multi-artifact deliveries: formal figure scripts should be paired with figure-ready source tables, traceable statistics where applicable, and HTML or browser-style drafts when the scientific claim includes usability or resource access.
- For compute-heavy or server-side steps, keep cache handling, intermediate artifacts, and environment assumptions explicit enough for later reruns.
- When a figure is still weak, say so plainly in docs or progress notes rather than overstating quality.

## Maintenance Rule

- Update this file only when a style rule becomes durable across the repository.
- If a change is temporary, experimental, or task-specific, record it elsewhere instead of adding noise here.
