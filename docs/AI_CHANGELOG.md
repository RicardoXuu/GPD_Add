# AI Changelog

This file records AI-generated repository updates and documentation changes.

It must remain completely separate from [GIT_PUSH_LOG.md](GIT_PUSH_LOG.md), which is reserved for `GPD-Git` only.

## 2026-03-16 20:57

### Figure 4 server-side bash runner added for the Add_26 Python pipeline

- Added [../src/Add_26/Fig_4/F4_run_pipeline.sh](../src/Add_26/Fig_4/F4_run_pipeline.sh) as the server-oriented bash entrypoint for Figure 4, so the CRC Add_26 Python workflow can now be executed in one ordered command rather than by manually invoking `F4_01` to `F4_05` one by one.
- The new runner keeps the Figure 4 control surface explicit: it exposes the main AnnData input, domain column, dataset ID, bin size, optional program and domain annotation tables, the weighted-score fallback gene-program table, Panel C matrix tuning parameters, and separate point-size knobs for the structural map and zoom panels.
- Runtime behavior is deliberately practical rather than opaque: the script auto-switches to the repository root, supports `--steps` for partial reruns such as `03,04,05`, supports `--dry-run` for command inspection on remote servers, and checks that the exported `results/Add_26/Fig_4/*.tsv` tables exist before allowing the downstream plotting steps to continue.
- Updated [designs/Fig_4.md](designs/Fig_4.md) so the formal Figure 4 code landing plan now also records the bash runner as part of the current Add_26 implementation contract.

## 2026-03-16 20:39

### Figure 4 Add_26 Python pipeline scaffolded around the new structural-domain design

- Added [../src/Add_26/Fig_4/f4_common.py](../src/Add_26/Fig_4/f4_common.py) as the shared Figure 4 helper layer, covering Add_26 output paths, the default `M1` to `M65` CRC program label map, structural and program-family palettes, robust program-score extraction, weighted-score fallback logic, and shared spatial-plot utilities such as grayscale tissue rendering, density outlines, and scale bars.
- Added [../src/Add_26/Fig_4/F4_01_crc_spatial_exports.py](../src/Add_26/Fig_4/F4_01_crc_spatial_exports.py) to turn a CRC AnnData object into the figure-ready tables required by the redesigned panels: workflow metadata, full and structural domain mappings, specificity-ranked domain-program matrices, and shared zoom label definitions for the tumor/TME panels.
- Added [../src/Add_26/Fig_4/F4_02_crc_workflow_schematic.py](../src/Add_26/Fig_4/F4_02_crc_workflow_schematic.py), [../src/Add_26/Fig_4/F4_03_crc_structural_domains.py](../src/Add_26/Fig_4/F4_03_crc_structural_domains.py), [../src/Add_26/Fig_4/F4_04_crc_domain_program_matrix.py](../src/Add_26/Fig_4/F4_04_crc_domain_program_matrix.py), and [../src/Add_26/Fig_4/F4_05_crc_tumor_tme_panels.py](../src/Add_26/Fig_4/F4_05_crc_tumor_tme_panels.py) so Figure 4 is now split into a Python-only Add_26 panel pipeline rather than remaining trapped inside the old monolithic [../src/Fig_4/Fig4A_CRC_show.py](../src/Fig_4/Fig4A_CRC_show.py) baseline.
- The new plotting grammar follows the current Figure 4 redesign contract directly: Panel B uses structural domains for the main map and pushes the full 42-domain view to a separate supplement-style output, Panel C uses top-program selection plus split heatmap/dot encodings instead of the old dense dual-encoded matrix, and Panels D to F now share overview insets, contour logic, and scale-bar handling.
- Updated [designs/Fig_4.md](designs/Fig_4.md) so its code landing plan, source-table contract, and figure output paths now match the Add_26 Python implementation and no longer point back to mixed R/Python scripts or legacy `figures/Fig_4` paths.
- This turn intentionally did not execute the new Figure 4 scripts locally because the user asked for server-side execution later; the current state should therefore be treated as a high-quality runnable scaffold pending the first real render and visual review round.

## 2026-03-16 20:20

### Fig 5 main panels and alternatives tightened again after direct review of the latest rendered outputs

- Reviewed the latest rendered main and alternative PNGs in-thread before changing code, with attention to the specific failures the user called out: weak main-panel color hierarchy, still-flat digest panel styling, heavy alternative tile strip grammar, and bipartite plots that still lacked program-level biological context.
- Updated [../src/Add_26/Fig_5/F5_utils.R](../src/Add_26/Fig_5/F5_utils.R) to replace the prior pale blue significance scale with a warmer copper sequential scale, add a matching continuous edge-color scale for network views, lighten and rebalance the cell-type palette, expose soft cell-type band fills for top annotations, and add a reusable program-plus-hub-gene label helper for network plots.
- Updated [../src/Add_26/Fig_5/F5_03_system_bubble_panels.R](../src/Add_26/Fig_5/F5_03_system_bubble_panels.R) so B/C/F now use lighter top annotation bands instead of the earlier heavier separators, slightly tighter legends, stronger x-axis labels, and a less noisy overall hierarchy. Panel E was also reworked again into a more compact ranked single-trait view with right-side cell-type annotations instead of the earlier awkward group-overline treatment.
- Updated [../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R](../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R) to use the same copper significance ramp and lighter top cell-type strip fills, so Panel D now sits in the same visual system as the other formal panels instead of reverting to a separate palette.
- Updated [../src/Add_26/Fig_5/F5_05_celltype_trait_summary.R](../src/Add_26/Fig_5/F5_05_celltype_trait_summary.R) so Panel G now uses the curated cell-type palette instead of a single fallback bar color, while keeping the summary grammar simple enough to avoid regressing into the earlier table-like clutter.
- Updated [../src/Add_26/Fig_5/F5_02_workflow_diagram.R](../src/Add_26/Fig_5/F5_02_workflow_diagram.R) to slightly soften box fills and arrow strokes so Panel A no longer reads as visually disconnected from the rest of the current Fig 5 palette.
- Reworked [../src/Add_26/Fig_5/F5_06_system_panel_alternatives.R](../src/Add_26/Fig_5/F5_06_system_panel_alternatives.R) more substantially: alternative tile plots no longer use the old facet-strip grammar at all and now share the cleaner top-band grouping style used by the improved main panels; alternative bipartite plots now enforce a white background, use the shared significance ramp, and append each program's hub-gene summary to the right-side label.
- Re-executed [../src/Add_26/Fig_5/F5_02_workflow_diagram.R](../src/Add_26/Fig_5/F5_02_workflow_diagram.R), [../src/Add_26/Fig_5/F5_03_system_bubble_panels.R](../src/Add_26/Fig_5/F5_03_system_bubble_panels.R), [../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R](../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R), [../src/Add_26/Fig_5/F5_05_celltype_trait_summary.R](../src/Add_26/Fig_5/F5_05_celltype_trait_summary.R), and [../src/Add_26/Fig_5/F5_06_system_panel_alternatives.R](../src/Add_26/Fig_5/F5_06_system_panel_alternatives.R), regenerating the current Add_26 outputs under [../figures/Add_26/Fig_5/](../figures/Add_26/Fig_5/) and [../figures/Add_26/Fig_5/alternatives/](../figures/Add_26/Fig_5/alternatives/).
- Current honest state after render review: the alternative tile and bipartite views are now much stronger candidates than before and finally carry real program context, but Panel E remains data-sparse by construction and the main B/F panels are still constrained by the biological dominance of `Other / unannotated` programs in the present source annotation.

## 2026-03-15 19:50

### Governance baseline, figure-redesign plan, and project git workflow initialized

- Added [../AGENT.md](../AGENT.md) as the repository-level AI contract, fixing the project identity, local skill trigger rule, Add_26-first code boundary, Nature-level figure-quality target, and the separation between `docs/AI_CHANGELOG.md` and `docs/GIT_PUSH_LOG.md`.
- Added [PROJECT_PLAN.md](PROJECT_PLAN.md) to synthesize the three Deep Chat notes into a real execution plan, correct the reference-paper baseline to `SingleCellGGM` plus `SpacGPA`, and define figure-specific redesign goals, importance, difficulty, and execution order for Fig 1 to Fig 5.
- Added [RUNTIME_SPEC.md](RUNTIME_SPEC.md) to lock the runtime style for this repository: script-first analysis, R-first but Python-compatible implementation, Linux-safe path handling, Add_26-only new code placement, and publication-grade figure design rules.
- Added [GIT_PUSH_LOG.md](GIT_PUSH_LOG.md) as the append-only git sync log owned by `GPD-Git`, and added [../.gitignore](../.gitignore) to keep local data, outputs, caches, and manuscript reference PDFs out of future sync by default.
- Added a repository-local git skill bundle under [../skills/GPD-Git/SKILL.md](../skills/GPD-Git/SKILL.md) with strict repository scoping and local-branch push logic, so later git operations do not spill into other projects.
- Completed the initial repository bootstrap so the repository now tracks `origin` at `git@github.com:RicardoXuu/GPD_Add.git` and uses `local` as the development branch.

## 2026-03-15 20:22

### Figure-specific design specs added for fast AI onboarding and implementation alignment

- Added [designs/Fig_1.md](designs/Fig_1.md) through [designs/Fig_5.md](designs/Fig_5.md) under `docs/designs/`, converting the three Deep Chat notes into figure-specific execution specs with panel-level redesign goals, code landing plans under `src/Add_26/`, expected source tables, plotting outputs, and validation checklists.
- Updated [../AGENT.md](../AGENT.md) so future AI sessions treat `docs/PROJECT_PLAN.md` plus the relevant `docs/designs/Fig_*.md` file as the canonical onboarding path before touching figure code.
- Updated [PROJECT_PLAN.md](PROJECT_PLAN.md) to register `docs/designs/` as the detailed design layer that sits below the project-level plan and above implementation scripts.
- Updated [RUNTIME_SPEC.md](RUNTIME_SPEC.md) to require synchronization between figure implementation and the new design docs whenever panel structure, script split, or output contracts change.

## 2026-03-15 20:44

### GPD-Git hardened for global installation while preserving repo-only scope

- Updated [../skills/GPD-Git/SKILL.md](../skills/GPD-Git/SKILL.md) so the workflow is explicitly allowed to live either inside the repository or under `~/.codex/skills`, while still requiring execution from the fixed repository root `/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot`.
- Patched [../skills/GPD-Git/scripts/push_local.sh](../skills/GPD-Git/scripts/push_local.sh) to use a working-directory-based repo guard, so a globally installed skill can still commit and push only this repository's `local` branch.
- Updated [../skills/GPD-Git/agents/openai.yaml](../skills/GPD-Git/agents/openai.yaml) so future sessions receive the corrected execution rule in the UI-facing default prompt.
- Installed the same skill bundle into `~/.codex/skills/GPD-Git`, so future conversations can discover the project-specific git skill while the script still refuses to operate outside `/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot`.

## 2026-03-15 20:46

### Global GPD-Git deployment switched from copied files to a project-owned symlink

- Replaced the standalone global `~/.codex/skills/GPD-Git` copy with a symlink target strategy so the global skill entry now points back to this repository's canonical [../skills/GPD-Git](../skills/GPD-Git) directory.
- This change removes the risk of local and global skill definitions drifting apart, because future edits only need to touch the project-owned skill files under `skills/GPD-Git/`.

## 2026-03-15 20:49

### Canonical skill naming unified to GPD-Git

- Renamed the repository-owned skill directory from an older mixed-style layout to [../skills/GPD-Git/](../skills/GPD-Git/) and updated the skill metadata so `GPD-Git` is now the single canonical name used in-path, in UI metadata, and in repository documentation.
- Updated [../AGENT.md](../AGENT.md) and [RUNTIME_SPEC.md](RUNTIME_SPEC.md) to use `GPD-Git` consistently, removing prior mixed naming from the active governance layer.
- Repointed the global `~/.codex/skills/GPD-Git` symlink to the renamed repository path and removed the now-obsolete old skill skeleton, so both local and global entry points now resolve to the same canonical path.

## 2026-03-15 21:00

### Repository startup contract promoted to AGENT plus durable MEMORY layer

- Renamed the repository entry file from its previous mixed-case form to [../AGENT.md](../AGENT.md) and rewrote it into a stricter startup contract with explicit read order, repository-memory rules, skill ownership, changelog requirements, and Add_26-first workflow boundaries for future AI sessions.
- Added [../MEMORY.md](../MEMORY.md) as a compact cross-session style baseline so new conversations can learn the repository's durable coding, documentation, and figure-design norms without re-reading every task-specific document.
- Updated [PROJECT_PLAN.md](PROJECT_PLAN.md) and [RUNTIME_SPEC.md](RUNTIME_SPEC.md) so the governance stack is now `AGENT.md` -> `MEMORY.md` -> `docs/` contracts, reducing onboarding ambiguity and making style changes easier to keep consistent across future figure work.
- Patched [../skills/GPD-Git/scripts/push_local.sh](../skills/GPD-Git/scripts/push_local.sh) to recognize `AGENT.md` in its docs-only tag logic, so future governance-only commits are still classified correctly after the repository entry file rename.

## 2026-03-15 21:15

### GPD-Git standardized as the only active skill name and bootstrap helper retired

- Renamed the active repository-local skill from its previous lower-case form to canonical [../skills/GPD-Git/SKILL.md](../skills/GPD-Git/SKILL.md), and updated [../AGENT.md](../AGENT.md), [RUNTIME_SPEC.md](RUNTIME_SPEC.md), and [MEMORY.md](../MEMORY.md) so they no longer present mixed skill names.
- Removed the obsolete bootstrap helper because this project already has a fixed repository root, fixed remote, and a stable `local` workflow; the skill now covers commit and push behavior only.
- Updated [../skills/GPD-Git/agents/openai.yaml](../skills/GPD-Git/agents/openai.yaml) and [../skills/GPD-Git/scripts/push_local.sh](../skills/GPD-Git/scripts/push_local.sh) so prompts, error messages, and path contracts use `GPD-Git`, `AGENT.md`, and the post-bootstrap workflow consistently.
- Normalized historical documentation text so future AI sessions do not inherit stale mixed naming, mixed case file references, or a live bootstrap-script path from the active governance layer.

## 2026-03-15 22:02

### Fig 5 Add_26 pipeline implemented with shared enrichment tables and publication-grade panels

- Added [../src/Add_26/Fig_5/F5_utils.R](../src/Add_26/Fig_5/F5_utils.R) as the shared Fig 5 helper layer, covering repository-root discovery, program ID normalization, odds-ratio and confidence-interval recovery from the GWAS overlap tables, cell-type annotation fallback, unified bubble-panel scales, and reusable table-writing utilities.
- Added [../src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R](../src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R) to merge all `data/gwas_analysis/gaws.*.csv` inputs into a single reproducible contract, and wrote the canonical outputs [results/Fig_5/fig5_enrichment_long.tsv](../results/Fig_5/fig5_enrichment_long.tsv), [results/Fig_5/fig5_program_metadata.tsv](../results/Fig_5/fig5_program_metadata.tsv), [results/Fig_5/fig5_trait_metadata.tsv](../results/Fig_5/fig5_trait_metadata.tsv), [results/Fig_5/fig5_brain_heatmap_matrix.tsv](../results/Fig_5/fig5_brain_heatmap_matrix.tsv), [results/Fig_5/fig5_celltype_summary.tsv](../results/Fig_5/fig5_celltype_summary.tsv), and [results/Fig_5/fig5_stats_trace.tsv](../results/Fig_5/fig5_stats_trace.tsv).
- Added [../src/Add_26/Fig_5/F5_02_workflow_diagram.R](../src/Add_26/Fig_5/F5_02_workflow_diagram.R), [../src/Add_26/Fig_5/F5_03_system_bubble_panels.R](../src/Add_26/Fig_5/F5_03_system_bubble_panels.R), [../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R](../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R), and [../src/Add_26/Fig_5/F5_05_celltype_trait_summary.R](../src/Add_26/Fig_5/F5_05_celltype_trait_summary.R) so Panel A, the unified B/C/E/F system panels, the D heatmap, and the G summary are now generated from one consistent statistical substrate instead of separate handwritten panel scripts.
- The new Fig 5 plotting code now enforces one shared visual grammar for enrichment significance and effect size, uses a heatmap rather than the prior dense psychiatric bubble matrix for Panel D, and removes `Other / unannotated` from the plotted Panel G summary while keeping it in the result tables so traceability is preserved without letting missing annotations dominate the main figure.
- Executed the new scripts locally and generated the corresponding figure files under [../figures/Fig_5/](../figures/Fig_5/), including [../figures/Fig_5/Fig5A_gwas_workflow.pdf](../figures/Fig_5/Fig5A_gwas_workflow.pdf), [../figures/Fig_5/Fig5BC_system_bubbles.pdf](../figures/Fig_5/Fig5BC_system_bubbles.pdf), [../figures/Fig_5/Fig5D_brain_trait_heatmap.pdf](../figures/Fig_5/Fig5D_brain_trait_heatmap.pdf), [../figures/Fig_5/Fig5EF_system_bubbles.pdf](../figures/Fig_5/Fig5EF_system_bubbles.pdf), and [../figures/Fig_5/Fig5G_celltype_summary.pdf](../figures/Fig_5/Fig5G_celltype_summary.pdf).

## 2026-03-15 22:22

### Fig 5 rewritten to the new Add_26 output contract with independent panel files and title-free manuscript panels

- Updated [../AGENT.md](../AGENT.md), [RUNTIME_SPEC.md](RUNTIME_SPEC.md), [../MEMORY.md](../MEMORY.md), and [designs/Fig_5.md](designs/Fig_5.md) so Add_26 work now writes figures to `figures/Add_26/`, reports to `reports/Add_26/`, final result tables to `results/Add_26/`, reusable intermediate tables to `data/Add_26/`, and treats panel-by-panel files as the only canonical output form unless the user explicitly asks for composites.
- Rewrote [../src/Add_26/Fig_5/F5_utils.R](../src/Add_26/Fig_5/F5_utils.R) to remove the earlier repository-root path-discovery layer in favor of direct repository-relative paths, and kept the shared helper scope focused on enrichment-table standardization, cell-type normalization, panel table preparation, and shared plotting scales.
- Rewrote [../src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R](../src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R) so the canonical Fig 5 data contract now lands in `data/Add_26/Fig_5/`, including panel-specific bubble and heatmap input tables, while the trace table and final cell-type summary land in `results/Add_26/Fig_5/`; the script also writes [../reports/Add_26/Fig_5/Fig5_data_manifest.md](../reports/Add_26/Fig_5/Fig5_data_manifest.md) as a compact run manifest.
- Rewrote [../src/Add_26/Fig_5/F5_02_workflow_diagram.R](../src/Add_26/Fig_5/F5_02_workflow_diagram.R), [../src/Add_26/Fig_5/F5_03_system_bubble_panels.R](../src/Add_26/Fig_5/F5_03_system_bubble_panels.R), [../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R](../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R), and [../src/Add_26/Fig_5/F5_05_celltype_trait_summary.R](../src/Add_26/Fig_5/F5_05_celltype_trait_summary.R) so each manuscript panel is saved independently, no B/C or E/F merged files are produced, and the formal panel outputs no longer embed plot titles by default.
- Executed the rewritten scripts locally and generated the new canonical panel files under [../figures/Add_26/Fig_5/](../figures/Add_26/Fig_5/), including [../figures/Add_26/Fig_5/Fig5A_gwas_workflow.pdf](../figures/Add_26/Fig_5/Fig5A_gwas_workflow.pdf), [../figures/Add_26/Fig_5/Fig5B_blood_bubble.pdf](../figures/Add_26/Fig_5/Fig5B_blood_bubble.pdf), [../figures/Add_26/Fig_5/Fig5C_brain_bubble.pdf](../figures/Add_26/Fig_5/Fig5C_brain_bubble.pdf), [../figures/Add_26/Fig_5/Fig5D_brain_trait_heatmap.pdf](../figures/Add_26/Fig_5/Fig5D_brain_trait_heatmap.pdf), [../figures/Add_26/Fig_5/Fig5E_digestive_bubble.pdf](../figures/Add_26/Fig_5/Fig5E_digestive_bubble.pdf), [../figures/Add_26/Fig_5/Fig5F_kidney_bubble.pdf](../figures/Add_26/Fig_5/Fig5F_kidney_bubble.pdf), and [../figures/Add_26/Fig_5/Fig5G_celltype_summary.pdf](../figures/Add_26/Fig_5/Fig5G_celltype_summary.pdf).

## 2026-03-15 23:01

### Fig 5A provenance and B/C/E/F trait curation rebuilt after workflow and readability review

- Reworked [../src/Add_26/Fig_5/F5_02_workflow_diagram.R](../src/Add_26/Fig_5/F5_02_workflow_diagram.R) so Panel A is now grounded in the repository's actual GWAS enrichment pipeline rather than a generic schematic: the boxes now point to `data/gwas_analysis/data/Human.MP.annotation.txt`, `data/gwas_analysis/programs.census.<system>.txt`, `data/gwas_analysis/bk.genes.protein.txt`, `data/gwas_analysis/ModuleEnrichmentAnalysis.R::mp_enrichment_analysis()`, the legacy `gaws.<system>.csv` exports, and the downstream Add_26 table builder.
- Added [../reports/Add_26/Fig_5/Fig5A_workflow_provenance.md](../reports/Add_26/Fig_5/Fig5A_workflow_provenance.md) and rewrote [../data/Add_26/Fig_5/fig5_panel_A_workflow_boxes.tsv](../data/Add_26/Fig_5/fig5_panel_A_workflow_boxes.tsv) so Panel A now has a machine-readable provenance table without multiline-field corruption, while the rendered plot still uses line breaks only at draw time.
- Updated [../src/Add_26/Fig_5/F5_utils.R](../src/Add_26/Fig_5/F5_utils.R) and [../src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R](../src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R) to enforce curated panel trait sets for B/C/E/F and to guarantee at least one anchor program per curated trait before broader cell-type coverage is added, fixing the earlier failure mode where broad top-program selection expanded into hundreds of rows or dropped a requested trait entirely.
- Updated [../src/Add_26/Fig_5/F5_03_system_bubble_panels.R](../src/Add_26/Fig_5/F5_03_system_bubble_panels.R) so system panels now render short panel labels, insert a break between program ID and annotation on the axis, and use narrower panel dimensions better matched to the reduced tables.
- Re-executed [../src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R](../src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R), [../src/Add_26/Fig_5/F5_02_workflow_diagram.R](../src/Add_26/Fig_5/F5_02_workflow_diagram.R), and [../src/Add_26/Fig_5/F5_03_system_bubble_panels.R](../src/Add_26/Fig_5/F5_03_system_bubble_panels.R), regenerating [../figures/Add_26/Fig_5/Fig5A_gwas_workflow.pdf](../figures/Add_26/Fig_5/Fig5A_gwas_workflow.pdf), [../figures/Add_26/Fig_5/Fig5B_blood_bubble.pdf](../figures/Add_26/Fig_5/Fig5B_blood_bubble.pdf), [../figures/Add_26/Fig_5/Fig5C_brain_bubble.pdf](../figures/Add_26/Fig_5/Fig5C_brain_bubble.pdf), [../figures/Add_26/Fig_5/Fig5E_digestive_bubble.pdf](../figures/Add_26/Fig_5/Fig5E_digestive_bubble.pdf), and [../figures/Add_26/Fig_5/Fig5F_kidney_bubble.pdf](../figures/Add_26/Fig_5/Fig5F_kidney_bubble.pdf); the new panel table sizes are now B=`21` rows, C=`15` rows with all three curated brain traits present, E=`4` rows, and F=`18` rows.

## 2026-03-15 23:18

### Fig 5 visual grammar rebuilt with ID-only B-F axes, clean Panel A, redesigned G, and alternative view prototypes

- Updated [../src/Add_26/Fig_5/F5_utils.R](../src/Add_26/Fig_5/F5_utils.R) to replace the earlier default minimal theme and generic Okabe-Ito ordering with a more controlled publication-style visual baseline: lighter grids, warmer significance palette, refined point-size scaling, a fixed cell-type order, and a stable cell-type color map.
- Reworked [../src/Add_26/Fig_5/F5_03_system_bubble_panels.R](../src/Add_26/Fig_5/F5_03_system_bubble_panels.R) so Panels B, C, E, and F now use `display_program_id` only on the axis instead of the earlier `program ID + annotation` strings; the main matrix view now uses a cleaner tile-backed dot layout, and the single-trait digestive panel uses a more editorial horizontal ranking view rather than the previous lollipop-like fallback.
- Reworked [../src/Add_26/Fig_5/F5_02_workflow_diagram.R](../src/Add_26/Fig_5/F5_02_workflow_diagram.R) so the plotted Panel A output is now a clean conceptual workflow without file-name text, while the full provenance remains documented separately in [../reports/Add_26/Fig_5/Fig5A_workflow_provenance.md](../reports/Add_26/Fig_5/Fig5A_workflow_provenance.md).
- Rebuilt [../src/Add_26/Fig_5/F5_05_celltype_trait_summary.R](../src/Add_26/Fig_5/F5_05_celltype_trait_summary.R) from a lollipop chart into a ranked bar-plus-metric-column panel that summarizes significant trait coverage while still exposing program count, trait-category count, and system count in one publication-oriented layout.
- Added [../src/Add_26/Fig_5/F5_06_system_panel_alternatives.R](../src/Add_26/Fig_5/F5_06_system_panel_alternatives.R) and [../reports/Add_26/Fig_5/Fig5_BF_alternative_views.md](../reports/Add_26/Fig_5/Fig5_BF_alternative_views.md), then generated three rendered alternative views for each B-F panel under [../figures/Add_26/Fig_5/alternatives/](../figures/Add_26/Fig_5/alternatives/): tile matrix, faceted forest plot, and bipartite trait-program map; the report also records a fourth unrendered alluvial option for later use after the curated annotation table arrives.

## 2026-03-15 23:30

### Figure-iteration governance tightened after poor-quality trial outputs

- Updated [../AGENT.md](../AGENT.md), [../MEMORY.md](../MEMORY.md), [RUNTIME_SPEC.md](RUNTIME_SPEC.md), and [designs/Fig_5.md](designs/Fig_5.md) to add a hard figure-iteration gate: before any formal plot-code change, the AI must inspect the current rendered output, write down the visible failures, and only then make targeted edits.
- The new repository rule explicitly rejects blind style churn, random palette swaps, or chart-type roulette as acceptable figure work. Visual changes now have to answer identified problems from the current output rather than function as unreviewed experiments.
- This governance update was prompted by clearly unacceptable trial figures in the recent Fig 5 iterations, including crowded and colliding labels, noisy or misleading facet separators and guide lines, weak spacing hierarchy, and color choices that did not reach publication-level readability.
- The runtime and design contracts now also require honest status reporting: if a figure remains poor, the changelog or progress note must say so directly instead of presenting the iteration as successful optimization.

## 2026-03-15 23:37

### GPD-Git now treats push as part of the default skill run and requires a separate escalated push step

- Updated [../skills/GPD-Git/SKILL.md](../skills/GPD-Git/SKILL.md) so the repository-local git workflow no longer stops after the local `--no-push` commit by default; the skill contract now explicitly requires a second step that always pushes `local` to `origin/local` in the same invocation flow.
- The updated skill also now states that the push must be executed as its own independently escalated command after the local commit succeeds, keeping approval scope narrow and making commit success and push success separately observable.
- Updated [../skills/GPD-Git/agents/openai.yaml](../skills/GPD-Git/agents/openai.yaml) so the UI-facing default prompt matches the new behavior and no longer tells future sessions to push only when explicitly requested.

## 2026-03-15 23:54

### Fig 5 formal outputs restructured after visual review of strip clutter, label collisions, and unreadable heatmap density

- Reworked [../src/Add_26/Fig_5/F5_03_system_bubble_panels.R](../src/Add_26/Fig_5/F5_03_system_bubble_panels.R) so Panels B, C, and F no longer use the earlier facet-strip layout that produced oversized grouping banners, clipped band labels, and fragmented x-axes; the formal system panels now use one matrix per panel with a thin top cell-type annotation band, short `Mxxx` program labels, lighter row guides, and no background box scaffolding around every point.
- Reworked the single-trait digestive panel in [../src/Add_26/Fig_5/F5_03_system_bubble_panels.R](../src/Add_26/Fig_5/F5_03_system_bubble_panels.R) into a cleaner ranked dot plot so Panel E no longer carries the previous duplicated-legend and oversized-point failure mode.
- Rebuilt [../src/Add_26/Fig_5/F5_05_celltype_trait_summary.R](../src/Add_26/Fig_5/F5_05_celltype_trait_summary.R) from the failed bar-plus-side-table layout into a simpler ranked summary bar chart with one inline end label per row, removing the overlapping right-side headers and table-like text columns that previously broke the panel hierarchy.
- Updated [../src/Add_26/Fig_5/F5_utils.R](../src/Add_26/Fig_5/F5_utils.R) and [../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R](../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R) so Panel D is no longer rendered as a `61 x 64` label wall; the heatmap input is now reduced to `24` traits by `18` programs, row labels are compacted and made unique, and the heatmap uses `display_program_id` columns plus lighter borders instead of the previous oversized long-text layout.
- Reworked [../src/Add_26/Fig_5/F5_02_workflow_diagram.R](../src/Add_26/Fig_5/F5_02_workflow_diagram.R) to clean up box borders, arrow weight, and explicit white backgrounds so Panel A exports no longer depend on viewer background behavior.
- Re-executed [../src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R](../src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R), [../src/Add_26/Fig_5/F5_02_workflow_diagram.R](../src/Add_26/Fig_5/F5_02_workflow_diagram.R), [../src/Add_26/Fig_5/F5_03_system_bubble_panels.R](../src/Add_26/Fig_5/F5_03_system_bubble_panels.R), [../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R](../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R), and [../src/Add_26/Fig_5/F5_05_celltype_trait_summary.R](../src/Add_26/Fig_5/F5_05_celltype_trait_summary.R), regenerating the formal outputs under [../figures/Add_26/Fig_5/](../figures/Add_26/Fig_5/).
- Residual risk remains: Panel D still contains a large `Other / unannotated` program fraction because the curated external annotation table has not yet been supplied, so the current heatmap is materially more readable than before but should not yet be treated as final-label manuscript output.

## 2026-03-16 00:12

### Fig 5 refined again after direct review of rendered PNG failures in B-E-F-G-D

- Reviewed the rendered PNG outputs the user attached in-thread rather than only reading code, then made only targeted changes tied to the visible failures: overly heavy top category bands in B/C/F, repeated right-side cell-type labels in E, a still-overdense D heatmap, and the still-busy G summary grammar.
- Updated [../src/Add_26/Fig_5/F5_utils.R](../src/Add_26/Fig_5/F5_utils.R) so significance now uses a cleaner blue sequential scale instead of the muddier brown ramp, `fig5_select_programs()` now explicitly penalizes `Other / unannotated` during panel program selection and caps fallback `Other` carry-through, and the brain heatmap builder now limits Panel D to `12` traits by `9` programs with single-line compact trait labels to avoid TSV row corruption from embedded line breaks.
- Updated [../src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R](../src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R) to shrink the E and F program budgets further after inspection showed those panels were still visually dominated by weakly interpretable `Other` programs; the current selected program counts are B=`10`, C=`10`, E=`3`, and F=`6`.
- Reworked [../src/Add_26/Fig_5/F5_03_system_bubble_panels.R](../src/Add_26/Fig_5/F5_03_system_bubble_panels.R) so B/C/F no longer use colored top banners at all; they now use lighter group separators, thin neutral overlines, smaller group labels, narrower widths, and a cooler point/stroke treatment. Panel E was changed again from a right-labeled single-trait dot view into a faceted ranking plot by cell type to remove the repeated inline `Other` text that remained visible in the prior version.
- Updated [../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R](../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R) so the formal heatmap now renders the reduced matrix with explicit row/column gaps at category boundaries, smaller labels, and the same cleaner blue significance palette used in the matrix panels.
- Simplified [../src/Add_26/Fig_5/F5_05_celltype_trait_summary.R](../src/Add_26/Fig_5/F5_05_celltype_trait_summary.R) again so Panel G no longer uses a rainbow-like cell-type color encoding in the bars; the current view is a single-color ranked summary bar with only end labels, keeping the panel focused on count ordering rather than decorative categorization.
- Re-executed [../src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R](../src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R), [../src/Add_26/Fig_5/F5_03_system_bubble_panels.R](../src/Add_26/Fig_5/F5_03_system_bubble_panels.R), [../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R](../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R), and [../src/Add_26/Fig_5/F5_05_celltype_trait_summary.R](../src/Add_26/Fig_5/F5_05_celltype_trait_summary.R), regenerating the current Add_26 panel files under [../figures/Add_26/Fig_5/](../figures/Add_26/Fig_5/) at approximately `2026-03-16 00:11` local time.
- Residual risk remains and should be called out plainly: kidney and digestive panels are still biologically dominated by `Other / unannotated` programs in the source data, so even after the new capping logic those panels may still need a different final figure grammar once the curated external annotation table is available.

## 2026-03-16 00:34

### Fig 5 corrected again after inspecting the new renders instead of trusting the previous code changes

- Reviewed the newly rendered [../figures/Add_26/Fig_5/Fig5C_brain_bubble.png](../figures/Add_26/Fig_5/Fig5C_brain_bubble.png), [../figures/Add_26/Fig_5/Fig5D_brain_trait_heatmap.png](../figures/Add_26/Fig_5/Fig5D_brain_trait_heatmap.png), and [../figures/Add_26/Fig_5/Fig5E_digestive_bubble.png](../figures/Add_26/Fig_5/Fig5E_digestive_bubble.png), then fixed concrete failures that were still present in those outputs rather than continuing to tune style blindly.
- Updated [../src/Add_26/Fig_5/F5_utils.R](../src/Add_26/Fig_5/F5_utils.R) so the curated system panels now build a full trait-program skeleton before plotting. This fixes a truthfulness problem in Panel C: curated traits with no significant point in the selected programs are now still kept as explicit empty rows instead of disappearing from the panel entirely.
- Updated [../src/Add_26/Fig_5/F5_03_system_bubble_panels.R](../src/Add_26/Fig_5/F5_03_system_bubble_panels.R) again after the first digestive refactor still produced left-side text collisions. Panel E now places cell-type group labels above their row blocks instead of on top of the y-axis labels, while the matrix panels use slightly larger heights so bottom legends no longer eat the last trait row.
- Replaced the [../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R](../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R) `pheatmap` layout entirely with a custom `ggplot2` heatmap. The previous heatmap technically used the reduced data but still rendered as a small tile patch surrounded by large white margins and legends that overstated absent categories. The new version uses the full canvas, a direct top cell-type strip, no misleading trait-category legend, and a single clean continuous color guide.
- Re-executed [../src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R](../src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R), [../src/Add_26/Fig_5/F5_03_system_bubble_panels.R](../src/Add_26/Fig_5/F5_03_system_bubble_panels.R), and [../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R](../src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R), regenerating the affected outputs under [../figures/Add_26/Fig_5/](../figures/Add_26/Fig_5/).
- Residual risk remains and is not being hidden: Panel A is still only modestly improved and remains the weakest formal schematic panel, while Panels E and F are still constrained by the underlying dominance of `Other / unannotated` programs in the current source annotation.

## 2026-03-16 20:03

### Deep chat guidance formalized into repository contracts and `docs/chat/` prepared for de-tracking

- Read and distilled the durable parts of [PROJECT_PLAN.md](PROJECT_PLAN.md), [../AGENT.md](../AGENT.md), [../MEMORY.md](../MEMORY.md), and [RUNTIME_SPEC.md](RUNTIME_SPEC.md) so the repository no longer depends on `docs/chat/Deep_Chat_1.md` to `Deep_Chat_3.md` for figure-review logic, evidence-chain expectations, or resource-delivery requirements.
- The formal contract layer now explicitly captures three stable lessons that had previously lived in the private chat drafts: figure revision must check truthfulness as well as aesthetics, resource-style figures should preserve table plus statistics plus HTML-style deliverables where needed, and durable review rules must be promoted into official docs before any private archive is discarded.
- Updated [../.gitignore](../.gitignore) to ignore `docs/chat/`, preparing the chat archive to remain local-only rather than repository-visible on GitHub.

## 2026-03-16 08:39

### Fig 6 resource-browser plan, canonical data bundle, and static UI draft added

- Updated [PROJECT_PLAN.md](PROJECT_PLAN.md) and [RUNTIME_SPEC.md](RUNTIME_SPEC.md) so `Fig 6` is now part of the active Add_26 delivery scope rather than a reserved placeholder; the project contract now explicitly treats `src/Add_26/Fig_6/` as the landing zone for resource-browser code and adds Fig 6 to the cross-figure planning sequence.
- Added [designs/Fig_6.md](designs/Fig_6.md) as the formal Fig 6 design contract, defining a `resource scope + browser screenshot + gene query example + cell-type query example` structure instead of leaving the interactive delivery layer implicit.
- Added [../src/Add_26/Fig_6/F6_01_build_resource_browser.py](../src/Add_26/Fig_6/F6_01_build_resource_browser.py) to build a canonical Fig 6 data layer from `data/Human.GPD.xlsx`, `data/census_human/Pannetwork.modules.txt`, `data/census_human/Pannetwork.programs.txt`, and `data/census_human/gep.gene.annotation.txt`; the script writes [../data/Add_26/Fig_6/fig6_program_catalog.tsv](../data/Add_26/Fig_6/fig6_program_catalog.tsv), [../data/Add_26/Fig_6/fig6_module_catalog.tsv](../data/Add_26/Fig_6/fig6_module_catalog.tsv), [../data/Add_26/Fig_6/fig6_gene_program_index.tsv](../data/Add_26/Fig_6/fig6_gene_program_index.tsv), [../data/Add_26/Fig_6/fig6_celltype_summary.tsv](../data/Add_26/Fig_6/fig6_celltype_summary.tsv), and [../data/Add_26/Fig_6/fig6_browser_payload.json](../data/Add_26/Fig_6/fig6_browser_payload.json).
- Added the static browser source files [../src/Add_26/Fig_6/browser/index.html](../src/Add_26/Fig_6/browser/index.html), [../src/Add_26/Fig_6/browser/app.css](../src/Add_26/Fig_6/browser/app.css), and [../src/Add_26/Fig_6/browser/app.js](../src/Add_26/Fig_6/browser/app.js), then generated the directly openable draft under [../reports/Add_26/Fig_6/ui_draft/index.html](../reports/Add_26/Fig_6/ui_draft/index.html) with the bundled [../reports/Add_26/Fig_6/ui_draft/data.js](../reports/Add_26/Fig_6/ui_draft/data.js).
- The initial Fig 6 bundle now exposes `1534` programs, `66960` linked modules, `21718` searchable genes, `1975` datasets, and `59` coarse tissue contexts, and it supports query entry by `program`, `gene`, or `cell type` with a three-column interface for search, result scan, and detail inspection.
- Added [../reports/Add_26/Fig_6/fig6_data_summary.md](../reports/Add_26/Fig_6/fig6_data_summary.md) as a compact run summary and recorded the current validation boundary honestly: data generation completed and file-level checks passed, but this turn did not include a real browser render or screenshot review, so the UI should still be treated as a first-pass draft rather than visually signed-off manuscript output.

## 2026-03-23 11:48

### Fig 6 browser restructured around strict search, deployable storage, weighted program visuals, and multi-provider annotation scaffolding

- Reworked [../src/Add_26/Fig_6/F6_01_build_resource_browser.py](../src/Add_26/Fig_6/F6_01_build_resource_browser.py) so the browser no longer writes its canonical data into the loose top-level `data/Add_26/Fig_6/fig6_*` pattern; it now builds a dedicated browser database under [../data/Add_26/Fig_6/browser_db/](../data/Add_26/Fig_6/browser_db/), splitting `catalog/`, `payload/`, and `annotations/` cleanly and generating a deployable static site under [../reports/Add_26/Fig_6/program_browser/](../reports/Add_26/Fig_6/program_browser/) plus a packaged site/server bundle under [../reports/Add_26/Fig_6/program_browser_bundle/](../reports/Add_26/Fig_6/program_browser_bundle/).
- The same builder now also exports [../data/Add_26/Fig_6/browser_db/catalog/program_gene_weights.tsv](../data/Add_26/Fig_6/browser_db/catalog/program_gene_weights.tsv), program-level weighted gene profiles, module-derived tissue distributions, a first-pass `M0001` to `M0100` annotation target table, and a provider catalog, which changes the browser payload materially: program detail is no longer text-only and can now render circular gene prominence and tissue distribution graphics directly from the packaged JSON.
- Added [../src/Add_26/Fig_6/f6_annotation_common.py](../src/Add_26/Fig_6/f6_annotation_common.py) as the shared annotation layer, defining the human-specific prompt template, current provider/model catalog for `OpenAI`, `DeepSeek`, `Anthropic / Claude`, `Gemini`, and `OpenRouter`, plus the request adapters for OpenAI `Responses`, OpenAI-compatible chat-completions APIs, and Anthropic `Messages`.
- Added [../src/Add_26/Fig_6/F6_02_generate_program_annotations.py](../src/Add_26/Fig_6/F6_02_generate_program_annotations.py) for batch annotation generation and [../src/Add_26/Fig_6/F6_03_annotation_service.py](../src/Add_26/Fig_6/F6_03_annotation_service.py) for a local `/api/annotate` service, so the browser now has a concrete path for both stored annotations and user-supplied live API queries instead of only a UI placeholder.
- Rebuilt [../src/Add_26/Fig_6/browser/index.html](../src/Add_26/Fig_6/browser/index.html), [../src/Add_26/Fig_6/browser/app.css](../src/Add_26/Fig_6/browser/app.css), and [../src/Add_26/Fig_6/browser/app.js](../src/Add_26/Fig_6/browser/app.js) so the user-facing site no longer contains manuscript-only `Fig 6` wording, program IDs are displayed canonically as `M0001`, program search only tolerates missing leading zeros, gene search only returns exact hits while still offering case-insensitive prefix suggestions, and cell / tissue search now uses stricter word-level matching against lineage, annotation, category, and observed tissue provenance.
- The new detail view now includes two browser-native visual summaries instead of only pills and tables: a circular weighted gene prominence chart driven by within-program normalized `SampleNum` plus secondary `Degree`, and a horizontal tissue-distribution bar chart derived from linked module counts. This means the browser can now communicate program structure visually even before formal manuscript panel export.
- Updated [PROJECT_PLAN.md](PROJECT_PLAN.md) and [designs/Fig_6.md](designs/Fig_6.md) so the formal Fig 6 contract now matches the new implementation reality: stricter search behavior, richer detail panels, dual annotation pathways, and the dedicated browser database plus deployment bundle layout are now treated as canonical rather than ad hoc local choices.
- Validation completed this turn: `python3 -m py_compile` passed for the new Python files, the full browser build re-ran successfully and regenerated the new `browser_db/` and `program_browser_bundle/` outputs, and prompt/context assembly was smoke-tested locally from the new catalog exports. Honest remaining limits: the environment had no `node`, so browser-side JavaScript syntax could not be checked with `node --check`; no live external API call was executed because no provider key was supplied; and there was still no real browser screenshot review, so visual polish should be treated as implemented but not yet visually signed off.

## 2026-03-24 12:07

### Fig 6 chart visuals upgraded from placeholder glyphs to review-checked browser graphics

- Reworked [../src/Add_26/Fig_6/browser/app.js](../src/Add_26/Fig_6/browser/app.js) so the two main detail graphics are no longer thin placeholder SVGs. The weighted gene panel is now a ranked radial “gene prominence wheel” with explicit reference rings, outer-band frequency encoding, inner-node degree encoding, and clickable gene sectors / labels / side rows that jump directly into exact gene search. The tissue panel is now a “tissue footprint map” with summary cards, a composition strip, and ranked tissue bars that can launch strict tissue-context queries from the visualization itself.
- Updated [../src/Add_26/Fig_6/browser/app.css](../src/Add_26/Fig_6/browser/app.css) and [../src/Add_26/Fig_6/browser/index.html](../src/Add_26/Fig_6/browser/index.html) so these graphics sit inside a more deliberate chart system instead of generic cards: chart titles and captions now describe the real encodings, charts carry their own summary statistics and interaction hints, and the detail view stacks the two visual panels vertically so each graphic gets enough width to read cleanly in the actual browser layout.
- Validation quality improved materially this turn. `node --check` now passed for the browser JavaScript, the Fig 6 browser build was regenerated again, a localhost static server was launched successfully, and a real Chrome headless screenshot was captured from [../reports/Add_26/Fig_6/program_browser/](../reports/Add_26/Fig_6/program_browser/) rather than relying on code-only judgment. This means the current visual state has had one true page-level review pass instead of only a source inspection pass.

## 2026-03-24 12:37

### Fig 6 browser density reduced further and chart tooltips added after a second real screenshot pass

- Tightened the information density in [../src/Add_26/Fig_6/browser/app.css](../src/Add_26/Fig_6/browser/app.css) and [../src/Add_26/Fig_6/browser/app.js](../src/Add_26/Fig_6/browser/app.js) so the results column now reads as a compact scan list instead of a wall of pills. The middle panel uses slimmer cards, structured metric blocks, a single dominant-tissue cue, and a shorter lead-hub row, which frees horizontal space for the selected-program detail area.
- Rebalanced the main browser layout by shrinking the fixed search and result columns in [../src/Add_26/Fig_6/browser/app.css](../src/Add_26/Fig_6/browser/app.css), giving the rightmost detail pane more width on desktop without changing the mobile stacking behavior. This materially improves the readability of the gene wheel and tissue footprint panels in the real rendered page.
- Added a dedicated tooltip layer in [../src/Add_26/Fig_6/browser/index.html](../src/Add_26/Fig_6/browser/index.html) plus pointer/focus handlers in [../src/Add_26/Fig_6/browser/app.js](../src/Add_26/Fig_6/browser/app.js), so chart sectors, ranked gene rows, tissue composition segments, and tissue ranking rows now expose exact numeric summaries on hover and focus instead of forcing users to infer values from the surrounding text.
- Validation completed again after the new density changes: `node --check` still passed, the browser bundle was rebuilt, a refreshed localhost preview server was launched, and a second Chrome headless screenshot was captured from the generated [../reports/Add_26/Fig_6/program_browser/](../reports/Add_26/Fig_6/program_browser/) output to confirm that the tighter middle column and wider detail region improved the actual page rather than only the source code.
