# Git Push Log

This file is reserved for `GPD-Git` pre-commit update checks and append-only execution records.

## Rules

- Only `GPD-Git` may append to this file.
- Codex or other AI agents must not edit this file during normal development turns.
- If workflow ownership changes, update [../AGENT.md](../AGENT.md) and [PROJECT_PLAN.md](PROJECT_PLAN.md) first.

The current live split is:

- `docs/GIT_PUSH_LOG.md`: `GPD-Git` only
- `docs/AI_CHANGELOG.md`: AI-generated update history

## Entry Format (Append-Only)

Each new entry should capture:

- a heading in the form `## YYYY-MM-DD HH:MM`
- what changed
- which scripts or contracts were affected
- whether the change is stable, partial, or compatibility-only
- which document in `docs/` was updated alongside the code

Each new entry must be appended at the end of this file so repeated updates on the same day remain in true chronological order.

## Additional `GPD-Git` Requirements

- The staged file must keep all existing content byte-identical and add the new entry only at EOF.
- The first non-empty appended line must be the timestamp heading for the new entry.
- Each new entry must contain at least two non-heading lines that actually describe the commit.
- Do not use placeholder-only summaries, filename inventories, or generic text such as `update files`.
- If staged changes touch `src/` or `skills/`, the entry must explicitly describe input/output impact, key paths, written files, exported artifacts, or runtime implications.
- The changelog must be written from the real staged diff and project context, not from a mechanical file list.

## 2026-03-15 20:51

- Added a dedicated `docs/designs/` execution layer so each main figure now has a panel-level upgrade brief, expected source tables, Add_26 landing paths, and a validation checklist for later implementation.
- The governance docs now treat those design specs as the standard onboarding route for future AI sessions, and they explicitly keep the manuscript target aligned with publication-grade figure composition, annotation density, and visual consistency.
- The repository git workflow is now maintained under `skills/GPD-Git/`, with `GPD-Git` treated as the only active skill name in governance files and runtime prompts.
- Runtime impact: the global Codex entry resolves through a symlink to `/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/skills/GPD-Git`, so commit scripts, push behavior, and later skill edits all read one shared source of truth.

## 2026-03-15 23:32

- Added the Add_26 Fig 5 script set under `src/Add_26/Fig_5/`, including shared enrichment-table preparation, workflow, system-panel, brain-heatmap, summary, and alternative-view scripts, and aligned the main governance docs with the Add_26 output contract.
- Current status is `partial / not yet acceptable`: the Fig 5 plotting code and contracts are now versioned, but the latest rendered panels still need another review-first visual cleanup pass before they can be treated as publication-grade outputs.
- Runtime impact: the canonical Fig 5 workflow now writes intermediate tables to `data/Add_26/Fig_5/`, result tables to `results/Add_26/Fig_5/`, reports to `reports/Add_26/Fig_5/`, and panel or optional comparison figures to `figures/Add_26/Fig_5/`.
- Documentation impact: `AGENT.md`, `MEMORY.md`, `docs/RUNTIME_SPEC.md`, `docs/designs/Fig_5.md`, and `docs/AI_CHANGELOG.md` were updated together so future figure iterations must inspect rendered output, summarize visible failures, and avoid random style churn before editing code.

## 2026-03-15 23:39

- The repository-local `GPD-Git` skill now treats one invocation as a full sync operation, so the normal path no longer stops after the local `--no-push` commit and wait for a second manual skill call.
- The push step is now defined as a separate safely escalated command that runs only after the local commit succeeds, which keeps approval scope narrow and makes commit and push outcomes independently visible.
- Runtime impact: future `GPD-Git` executions in this repository will still create the local commit through `bash skills/GPD-Git/scripts/push_local.sh --no-push ...`, but they must continue with an immediate `git push -u origin local` step in the same skill flow.
- Documentation impact: the human-readable skill contract, the UI-facing default prompt, and the AI changelog now all describe the same behavior, so future sessions should no longer split one requested sync into two separate `GPD-Git` runs.

## 2026-03-16 19:45

- Refined the Add_26 Fig 5 pipeline after direct review of rendered outputs rather than code-only inspection, fixing concrete panel failures such as missing curated trait rows in Panel C, colliding left-side labels in Panel E, and the undersized pheatmap-based Panel D layout. Current status is `partial / still under active review`: the renders are structurally more truthful and cleaner, but the figure set is not yet being claimed as final publication-grade output.
- Runtime impact: `src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R`, `F5_utils.R`, `F5_03_system_bubble_panels.R`, `F5_04_brain_trait_heatmap.R`, and `F5_05_celltype_trait_summary.R` now regenerate Add_26 panel files with explicit trait-program skeleton rows, reduced `Other / unannotated` carry-through, a custom ggplot heatmap, and revised legend/layout behavior under `figures/Add_26/Fig_5/`, `data/Add_26/Fig_5/`, and `results/Add_26/Fig_5/`.
- Added the first formal Fig 6 resource-browser track by introducing `docs/designs/Fig_6.md`, extending the Add_26 runtime contract to `src/Add_26/Fig_6/`, and creating the initial static browser prototype in `src/Add_26/Fig_6/F6_01_build_resource_browser.py` plus `src/Add_26/Fig_6/browser/`. This new path builds program/module/gene browser payloads and a screenshot-ready three-column draft UI for `reports/Add_26/Fig_6/ui_draft/`.
- Documentation impact: `docs/AI_CHANGELOG.md`, `docs/PROJECT_PLAN.md`, and `docs/RUNTIME_SPEC.md` were updated alongside the code so future sessions treat Fig 6 as an active Add_26 delivery target and keep the Fig 5 work explicitly marked as review-driven and still incomplete.

## 2026-03-16 19:54

- Formalized the durable guidance from the private `docs/chat/` review notes into the repository contract layer, so figure-review truthfulness checks, resource-delivery expectations, and the “private chat is not canonical project memory” rule now live in `AGENT.md`, `MEMORY.md`, `docs/PROJECT_PLAN.md`, and `docs/RUNTIME_SPEC.md` instead of depending on local-only notes.
- Repository visibility impact: `docs/chat/` is now ignored in `.gitignore` and removed from git tracking while keeping the local files on disk, so those private deep-chat files will not remain visible on GitHub after this sync.
- Documentation impact: `docs/AI_CHANGELOG.md` was updated alongside the contract changes to record that the chat-derived figure-review rules were promoted into the formal docs before the archive was de-tracked.

## 2026-03-16 20:56

- Tightened the Add_26 Fig 5 visual system again after render review, with softer workflow boxes, lighter top annotation bands in the B/C/F matrix panels, a cleaner single-trait digestive ranking panel, a heatmap that now shares the same significance palette and lighter category strip treatment, a cell-type summary that uses the curated palette directly, and alternative tile or bipartite views that now carry stronger program context instead of reading like generic layout experiments.
- Added the first Add_26 Figure 4 Python scaffold under `src/Add_26/Fig_4/`, including one shared helper layer plus separate export, workflow, structural-map, domain-program, and tumor/TME zoom scripts, so later server runs can write figure-ready CRC domain tables to `results/Add_26/Fig_4/` and panel outputs to `figures/Add_26/Fig_4/` without relying on the old monolithic `src/Fig_4/Fig4A_CRC_show.py`.
- Current status is `partial / awaiting first server render` for Figure 4 and `improved but still review-driven` for Figure 5: the code and documentation path are now in version control, but the new Figure 4 pipeline has not been executed in this repository yet and the latest Figure 5 visuals still need another round of output inspection before they should be treated as final manuscript panels.
- Documentation impact: `docs/designs/Fig_4.md` and `docs/AI_CHANGELOG.md` were updated together with the code so the Figure 4 landing plan, Add_26 output contract, and current validation boundary are explicit for the next session.

## 2026-03-16 21:00

- Added a dedicated server-side runner for the Add_26 Figure 4 pipeline, so `src/Add_26/Fig_4/F4_run_pipeline.sh` now executes the Python steps in order, supports partial reruns via `--steps`, accepts the main AnnData and optional mapping-table overrides as explicit flags, and prints the concrete commands in `--dry-run` mode before any real server execution.
- Compatibility impact: the bash runner was written against a conservative shell baseline rather than newer Bash-only conveniences, so the final version avoids nameref and lowercase-expansion features that would break on older system shells while still driving the same `results/Add_26/Fig_4/` and `figures/Add_26/Fig_4/` outputs.
- Current status is `stable scaffold / not yet executed on the real CRC server input`: the orchestration layer is now versioned and documented, but the repository has still not performed the first true Figure 4 render pass from the new server path.
- Documentation impact: `docs/designs/Fig_4.md` and `docs/AI_CHANGELOG.md` were updated alongside the new runner so future sessions can treat the bash entrypoint as part of the formal Figure 4 delivery contract rather than an undocumented convenience wrapper.

## 2026-03-23 22:14

- Reworked the Add_26 program browser into a stricter user-facing resource site: program lookup now only tolerates missing leading zeros on canonical IDs, gene lookup requires exact program membership while offering case-insensitive prefix suggestions, cell and tissue search use tighter term matching, and the UI now surfaces clearer empty-state feedback instead of loose fuzzy hits.
- Runtime impact: `src/Add_26/Fig_6/F6_01_build_resource_browser.py` now writes the browser database into `data/Add_26/Fig_6/browser_db/` with dedicated `catalog/`, `payload/`, and `annotations/` layers, publishes the static site to `reports/Add_26/Fig_6/program_browser/`, and assembles a deployable bundle under `reports/Add_26/Fig_6/program_browser_bundle/` so the Fig 6 browser can be packaged without mixing unrelated files.
- Added browser-side weighted gene and tissue visuals plus multi-provider annotation scaffolding through `src/Add_26/Fig_6/browser/`, `src/Add_26/Fig_6/f6_annotation_common.py`, `src/Add_26/Fig_6/F6_02_generate_program_annotations.py`, and `src/Add_26/Fig_6/F6_03_annotation_service.py`, covering stored-annotation display, live API-based annotation requests, and provider catalogs for OpenAI, DeepSeek, Anthropic, Gemini, and OpenRouter.
- Current status is `implemented / build-verified but not fully signed off`: Python syntax checks and the resource build were rerun successfully, but there is still no real browser screenshot review, no `node`-based frontend lint in this environment, and no live external annotation call because API credentials were not provided.

## 2026-03-24 12:41

- Upgraded the Add_26 Fig 6 browser visuals from first-pass chart placeholders into denser user-facing graphics that now survive real browser review: the weighted-gene panel was rebuilt into a ranked gene-prominence wheel with explicit dual encodings and clickable gene targets, while the module-provenance panel became a tissue-footprint view with composition strips, ranked bars, and direct context-query entry points.
- Runtime impact: the current browser source in `src/Add_26/Fig_6/browser/` now allocates less width to the query and result columns, restructures the result cards into lower-noise scan blocks, and adds a dedicated tooltip layer so hover and focus on gene sectors, ranked rows, and tissue footprints reveal exact values instead of forcing users to infer them from surrounding text.
- Validation impact: `node --check` passed after the front-end rewrites, the Fig 6 browser build was regenerated under `reports/Add_26/Fig_6/program_browser/` and `reports/Add_26/Fig_6/program_browser_bundle/`, and the page was reviewed through real localhost Chrome headless screenshots rather than code-only inspection, so this round is visually checked rather than merely implemented.
- Current status is `substantially improved / still open for another polish round if needed`: the browser is now materially cleaner and more legible than the previous draft, but this sync does not claim that the interaction layer, annotation panel, or module table are final publication-ready designs.

## 2026-03-24 19:15

- Refined the Add_26 Fig 6 browser again around one consistent goal: stop repeating the same information across the gene panel, detail header, results list, and footer. The weighted-gene area now behaves more like a real figure, while the surrounding copy is shorter and less self-duplicating.
- Runtime impact: `src/Add_26/Fig_6/browser/app.js`, `app.css`, and `index.html` now default the browser to `M0001`, make the gene orbit respond more cleanly to container width, replace the repeated per-gene card deck below the orbit with a short interpretation strip, compress the result cards and selected-program summary, and remove extra user-facing provenance copy that did not help navigation.
- Validation impact: `node --check` continued to pass, the browser bundle was rebuilt through `src/Add_26/Fig_6/F6_01_build_resource_browser.py`, and refreshed localhost Chrome headless screenshots were captured again to verify that the rendered page now reads more like a compact product surface than a stacked figure-plus-explanation dump.
- Current status is `improved / still visually iterative`: the browser is materially less redundant and the weighted-gene section now has clearer role separation, but more aesthetic tuning is still possible if a later pass wants an even stronger publication-export look.

## 2026-03-24 20:23

- Reworked the Add_26 Fig 6 browser into a fuller program-level exploration surface instead of a top-gene teaser. The browser now carries complete per-program gene profiles, lazily loads complete module gene lists, keeps orbit-gene clicks scoped to the currently selected program, and uses exact-gene highlighting to trace the same symbol through program and module views without jumping users into unrelated programs.
- Runtime impact: `src/Add_26/Fig_6/F6_01_build_resource_browser.py` now exports dedicated per-program detail assets under the Fig 6 browser database and deployable site bundle, while `src/Add_26/Fig_6/browser/` now renders scrollable all-gene windows, a renamed `Program gene overview`, a non-navigational `Tissue distribution` panel, a two-column selected-program header, a tighter first-page result cap of `25`, and exact-gene result ordering based on the queried gene's within-program frequency rank.
- Validation impact: the browser bundle was rebuilt again under `reports/Add_26/Fig_6/program_browser/` and `reports/Add_26/Fig_6/program_browser_bundle/`, `node --check` passed after the front-end changes, and localhost Chrome headless screenshots plus a payload-level gene-search check were rerun to confirm that the current page shows the expanded gene browser and that exact-symbol searches prioritize the most relevant program first.
- Current status is `implemented and review-checked / still open to later visual refinement`: the Fig 6 browser now behaves much more like a publishable interactive resource than a figure mockup, but this sync still treats annotation API usage and later aesthetic tuning as separate follow-up work rather than claiming them finished here.

## 2026-03-26 21:23

- Rebuilt the Add_26 Fig 6 program-annotation stack around a staged interpretation pipeline instead of one-shot prose generation. `src/Add_26/Fig_6/f6_annotation_common.py` now decomposes each request into evidence assembly, candidate hypotheses, validation, optional refinement, and final reporting so the annotation output is anchored to explicit evidence groups, competing interpretations, and reviewable reasoning rather than a single unstructured model answer.
- Runtime impact: the annotation contract is now dual-track and shared across the CLI, local service, browser build, and front-end panel. Single-program annotation requests now emit structured JSON plus derived markdown, expose quality score / band, program mode, and pipeline trace fields, and the Fig 6 browser surfaces those fields through a redesigned annotation panel that separates final verdict, evidence groups, implications, validation notes, applications, and raw markdown instead of collapsing everything into one text block.
- Reliability impact: the OpenRouter path was hardened after malformed JSON surfaced during local MiniMax testing. The provider request layer now asks OpenRouter for `json_object` responses, enables the `response-healing` plugin for JSON stages, retries once through an internal repair pass when the first parse fails, and updates the local model catalog to include `minimax/minimax-m2.7` so the current browser and CLI contract can target the same provider options.
- Validation impact: Python compilation checks and `node --check` both passed after the refactor, the browser bundle was rebuilt again through `src/Add_26/Fig_6/F6_01_build_resource_browser.py`, and localhost Chrome headless review was rerun to confirm that the new structured annotation interface renders correctly in the deployable site. Current status is `implemented and locally review-checked / live provider execution still depends on a real API call in the user's environment`: the staged annotation system and UI contract are in place, but the external-model path is only hardened and prepared here rather than claimed as fully end-to-end validated from this session alone.

## 2026-03-26 22:58

- Simplified the Add_26 Fig 6 annotation contract after the first real local annotation records exposed an important reliability problem: the quality-scoring branch was producing misleading zero-valued `quality_score` / `quality_band` fields even when the textual interpretation itself was good. The current sync removes that pseudo-stable score layer entirely so stored and live annotations now focus on verdict, confidence, mode, evidence, validation, and markdown without pretending to provide a trustworthy numeric quality assessment.
- Runtime impact: `src/Add_26/Fig_6/f6_annotation_common.py`, `src/Add_26/Fig_6/F6_02_generate_program_annotations.py`, `src/Add_26/Fig_6/F6_03_annotation_service.py`, and `src/Add_26/Fig_6/F6_01_build_resource_browser.py` now strip the legacy score fields from both newly generated and previously stored annotation records, rewrite the browser payload without those fields, and keep the single-program annotation path aligned with the leaner annotation schema.
- Front-end impact: `src/Add_26/Fig_6/browser/` was re-polished around the same simplification. The annotation verdict header now carries compact `Confidence` and `Mode` chips inline with the title instead of using a detached score strip, the live-output pane is collapsed until the user actually runs an online interpretation, the browser-side disclosure widgets now follow one consistent summary-and-toggle pattern across additional interpretations, implications, validation, raw markdown, and live output, and the supporting-gene chips inside candidate interpretations were tightened so they stop crowding the supporting-evidence section below them.
- Validation impact: Python compilation checks and `node --check` continued to pass, the stored annotation JSON was normalized and rewritten so legacy score fields were physically removed from `program_annotations.json`, the browser bundle was regenerated again, and fresh localhost Chrome headless screenshots were captured to verify the no-score annotation layout, the inline verdict metadata chips, the unified disclosure styling, and the collapsed-by-default live workspace behavior.

## 2026-03-28 11:18

- Established `web_design/` as a real multi-page GPD website workspace instead of a loose front-end sketch. The new subtree now carries its own `AGENT.md`, `MEMORY.md`, architecture docs, maintenance docs, packaging script, backend scaffold, static site shell, frozen Fig6 archive snapshot, and site-local data exports so the website can be developed and packaged independently from the older `src/Add_26/Fig_6` figure-generation chain.
- Runtime impact: the new site now serves real content rather than empty shells. `web_design/scripts/export_browser_reference.py` and `export_disease_reference.py` publish real browser and Fig5 disease assets into `web_design/site/assets/data/`, the browser page reads the migrated GPD manifest plus per-program detail payloads, and the disease page browses an exported Fig5-derived program-trait table instead of placeholder rows. The original Fig6 browser state was also frozen into `web_design/archive/fig6_browser_freeze_20260326/` with its browser database, static bundle, and design snapshot preserved as a point-in-time archive.
- Expression-page impact: a labeled human PBMC demo is now bundled into the website instead of a toy placeholder. `web_design/scripts/prepare_labeled_pbmc_expression_demo.py` prepares `GSM7048570_pbmc_seq.h5ad` into a packaged demo with source `celltype` labels copied into the site contract, `web_design/backend/app/services/expression.py` now safeguards malformed legacy `raw` matrices by falling back to `adata.X` when needed, and `web_design/site/expression.html`, `site/assets/js/site.js`, and `site/assets/css/site.css` were rebuilt around a viewer-style layout with a dataset rail, a larger projection canvas, ranked annotation-group bars, and a wider matched-gene panel centered on the bundled PBMC run.
- Workflow impact: `skills/GPD-Git/scripts/push_local.sh` was hardened for very large staged file lists by replacing the `echo "$names" | rg -q ...` checks with here-string based `rg <<< "$names"` checks. This prevents the skill's append-only changelog guard from misfiring under `set -o pipefail` when a large website subtree is staged and `rg -q` exits early after the first match.
- Validation impact: the new website code and exported assets were regenerated and checked repeatedly rather than just written once. Python compilation checks passed for the expression and export scripts, `node --check` passed for the shared site JavaScript, real expression-demo runs were regenerated for the labeled PBMC dataset, and localhost Chrome headless review was used to verify the redesigned expression page layout after several spacing and hierarchy adjustments. The repository-level contract docs (`AGENT.md`, `MEMORY.md`, `docs/PROJECT_PLAN.md`, `docs/RUNTIME_SPEC.md`, `docs/AI_CHANGELOG.md`) were updated in the same round so the main repo and the new website subtree now agree on the current direction.

## 2026-03-28 23:48

- Reworked the website runtime contract so the expression page now behaves like a true backend-driven viewer rather than a two-program static preview. The bundled labeled PBMC upload is now treated as a live default dataset, program switches automatically trigger fresh `/api/expression/score` requests, and the backend now exposes `GET /api/health` in addition to `GET /health` so the front end can reliably detect when runtime scoring is available.
- Environment impact: `web_design/` now carries its own website-specific Conda environment under `web_design/env/`. The new `gpd_web` definition plus its `mamba` installer script capture the FastAPI, AnnData, Scanpy, numerical, graph-clustering, and local front-end dependencies needed to run the website independently from `m6a_c`, and the website README / backend README / expression-page maintenance doc now point to that environment as the default runtime.
- Repository hygiene impact: the `web_design` subtree was split cleanly between trackable engineering assets and local heavy runtime data. Root and local `.gitignore` rules were updated so `web_design/env/` and lightweight directory skeletons remain versioned, while `web_design/archive/`, uploads, derived expression runs, regenerated reference data, and generated `site/assets/data/` payloads are removed from Git tracking and kept local for regeneration through the existing export scripts.
- Validation impact: the expression-page JavaScript and backend entrypoint passed syntax checks again after the runtime rewrite, the bundled labeled PBMC upload was smoke-tested through the backend scoring path for additional non-precomputed programs (`M0002`, `M0047`, `M0113`), and a follow-up index audit confirmed that no files larger than 5 MB remain tracked anywhere under `web_design/` after the Git cleanup.

## 2026-03-29 11:46

- Reworked the website expression stack around one reusable dataset cache instead of repeated per-program recomputation. The backend now inspects an uploaded or bundled `h5ad` once, prepares a persistent `program x cell` cache, and serves later program views by reading cached rows directly, which stabilizes runtime behavior and avoids the earlier heavy repeated-read pattern on local machines.
- Website runtime impact: `web_design/backend/app/` now mounts the static site and serves the expression API from the same FastAPI process, while the expression front end was rebuilt around `inspect -> prepare -> cached program view` and uses the labeled PBMC demo as a real default dataset rather than a two-program placeholder.
- Local-operations impact: `web_design/env/` and `web_design/scripts/` now define a dedicated `gpd_web` environment, project-scoped cache wrapper, and backend launcher so website dependencies and project runtime variables are separated cleanly. The backend launcher now defaults to stable non-reload mode, and the expression page now probes both same-origin `/api` and `http://127.0.0.1:8000/api` so local pages can still find the backend when opened from another local origin.
- Documentation impact: the `web_design/` README set, architecture docs, maintenance docs, and expression-page spec were refreshed to match the cache-backed viewer contract, the dedicated environment workflow, and the current site entrypoints instead of the earlier transitional wording.

## 2026-03-29 17:31

- Reworked the website expression-page workflow and supporting docs around actual upload-ready reference datasets instead of only the labeled PBMC demo. The site-facing expression UI was tightened repeatedly in the same round so the upload bar, dataset summary strip, left-side `Program / Groups / Genes` stack, and right-side projection card now reflect a clearer end-user workflow with less redundant status noise.
- Data-preparation impact: added maintained fetch-and-prepare scripts for both standard expression-page test datasets and larger brain / LUAD / kidney reference datasets. `web_design/scripts/prepare_expression_reference_datasets.py` now standardizes each source into an upload-ready `h5ad`, computes `X_umap` when a source does not provide one, normalizes annotation columns into `obs["annotation"]`, sanitizes write-time string dtypes for AnnData compatibility, and reuses existing outputs by default unless `--force` is requested.
- Reference-data impact: three additional large human datasets were fully standardized under `web_design/data/reference/expression/processed/` and summarized in `reference_dataset_manifest.json`: a brain snRNA-seq reference (`122606` observations, `7` annotation levels), a LUAD T-cell reference (`41637` observations, `6` annotation levels), and a kidney SHARE-seq reference (`39631` observations, `29` annotation levels). Matching maintenance docs under `web_design/docs/maintenance/` now describe both the standard upload-test set and the larger reference set.
- Repository-hygiene impact: `web_design/.gitignore` was tightened again so nested raw and processed dataset payloads remain local-only while script, doc, and directory skeleton changes stay versioned. This keeps the website repository portable without accidentally staging the newly downloaded raw archives or the generated upload-ready reference files.

## 2026-03-29 21:50

- Repaired the website expression pipeline and local data layout around one stricter rule: program scoring now only accepts count-like matrices stored in `adata.X`, and the default PBMC demo must be source-labeled, biologically coherent, and light enough for the website runtime. The old PBMC demo chain was retired, a new `GSM6416058`-based default demo was generated, and the expression-page method documentation was rewritten around the updated scoring contract.
- Data-hygiene impact: cleaned `web_design/data/reference/expression/`, `web_design/data/uploads/`, and `web_design/data/derived/expression_runs/` so only the active default PBMC demo, current processed upload-ready references, and the single active runtime cache remain. Redundant `.gz` copies under `raw/` were removed after extracting their working files, and the reference/test fetch scripts were updated so future downloads do not recreate those compressed duplicates.
- Site-integrity impact: audited the live `web_design` entrypoints, manifests, exporters, and asset references for drift after the cleanup. The browser exporter now writes both `program_details/*.json` and `program_details/*.js` into the site bundle so the multi-page site and the frozen Fig6-style browser can consume the same detail assets without format mismatch, and the expression demo export was regenerated so it now advertises only `demo_pbmc_gsm6416058`.
- Validation impact: this round included direct audits of marker behavior on the PBMC demo, regeneration of the browser and expression manifests, HTML asset-path checks for the active site entrypoints, and syntax validation for the touched backend and script files. The resulting `web_design` tree is now materially cleaner and its active runtime paths are aligned with the current website logic rather than stale demo remnants.

## 2026-03-29 22:24

- Aligned the expression page with the browser-style default program behavior by changing its no-parameter fallback from `M0011` to `M0001`. This keeps the initial program view consistent across the site and avoids opening the expression viewer on a narrower lineage-specific program when users land on the page without an explicit query string.
- Runtime impact: [web_design/site/assets/js/site.js](../web_design/site/assets/js/site.js) now resolves the initial expression-page selection to `M0001` unless the URL already provides a canonical `program` parameter, while the existing PBMC demo and cache-backed program-view logic remain unchanged.
- Validation impact: `node --check web_design/site/assets/js/site.js` passed after the change, confirming that this round only adjusts the expression-page default selection state and does not alter the surrounding front-end runtime contract.

## 2026-03-29 23:39

- Migrated the live annotation runtime into the `web_design` website stack instead of leaving it anchored to the legacy Fig6 implementation tree. The new primary implementation now lives in `web_design/backend/app/services/annotation.py`, with companion CLI and service entrypoints under `web_design/scripts/`, and the website backend now exposes `POST /api/annotate` directly from `web_design/backend/app/main.py`.
- Compatibility impact: the old Fig6 annotation files under `src/Add_26/Fig_6/` were reduced to thin wrappers that forward into the new `web_design` implementation, so existing commands and browser integrations keep working while the website becomes the canonical home for future annotation work. The primary annotation data and provider catalog were also relocated to `web_design/data/reference/browser/annotations/`, with mirror writes back to the legacy browser-db path during the transition.
- Display-page impact: the browser workspace styling was finished around the calmer Home / Expression design language. The Display hero was tightened, the search-mode pills and sticky left rails were cleaned up, the translucent sticky detail header experiment was removed, and the `Selected program` column was returned to a simpler static scroll model after restoring the `Program snapshot` cards from the regression introduced during that experiment.
- Validation impact: the migrated annotation runtime now passes `python3 -m py_compile` across both the new `web_design` entrypoints and the old compatibility wrappers; the new and legacy annotation CLIs both return clean `--help` output again; and the Display-page cleanup was checked in live Chrome headless screenshots rather than relying only on CSS edits.

## 2026-03-29 23:55

- Added an interactive batch-annotation workflow under `web_design/scripts/` so stored program interpretation refreshes no longer depend on repeatedly invoking the single-program CLI by hand. The new `batch_generate_program_annotations.sh` now prompts for `provider`, `model`, and a mixed program list, then dispatches the migrated website annotation CLI across the requested set and refreshes browser assets once at the end of the batch.
- Input-contract impact: the batch shell entrypoint now accepts both comma-separated canonical IDs and inclusive ranges such as `M0001-M0010`, canonicalizes tokens to `M%04d`, trims whitespace, expands ranges inline, de-duplicates overlaps, and fails fast on malformed tokens or descending ranges before any model calls are made.
- Documentation impact: `web_design/scripts/README.md` and `docs/AI_CHANGELOG.md` were updated so the website-side annotation workflow is now documented as a two-level surface: one script for single-program calls and one interactive shell helper for batch refreshes.

## 2026-03-29 23:56

- Hardened the migrated website annotation runtime against slow OpenRouter responses. The transport layer inside `web_design/backend/app/services/annotation.py` now uses longer timeout budgets, gives OpenRouter a larger provider-specific read window, and retries bounded classes of transient failures such as read timeouts, `URLError`s, and retry-safe HTTP status codes instead of aborting the whole annotation after a single stalled response.
- Runtime impact: the live and CLI annotation paths still use the same multi-stage prompt pipeline and output schema, but long JSON-stage responses from `MiniMax M2.7` and similar models are now much less likely to die inside `response.read()` before the payload can be parsed. The new behavior also surfaces a clearer final timeout error when the request genuinely exceeds the configured retry budget.
- Validation impact: `python3 -m py_compile` passed for the touched annotation runtime and compatibility entrypoints, and the migrated website CLI still returns clean `--help` output after the transport-layer changes.

## 2026-03-30 00:11

- Fixed the final remaining break in the website annotation migration by changing `web_design/scripts/export_browser_reference.py` to treat `web_design/data/reference/browser/annotations/program_annotations.json` as the canonical stored-annotation source during static browser export. The exporter now merges the migrated annotation store into the rebuilt Display payload and per-program detail assets instead of continuing to trust the stale `annotations` block frozen inside the legacy Fig6 browser payload.
- Runtime impact: browser export now also rebuilds `annotation_runtime.providers` from `web_design/data/reference/browser/annotations/provider_catalog.json` and refreshes the `stored_annotations` count from the migrated store. This means that after a normal annotation run plus browser export, newly generated records such as `M0002` actually appear in the Display page's static assets rather than remaining trapped only in the annotation store.
- Validation impact: after re-export, the site payload `web_design/site/assets/data/browser/display_payload.js` reports `stored_annotations = 3`, `M0002` is present in the exported `annotations` map with its new verdict title, and `web_design/site/assets/data/browser/program_details/M0002.json` also contains the corresponding `annotation_record`.

## 2026-03-30 00:17

- Hardened the interactive batch-annotation shell workflow for the actual shell environments users will hit on macOS and Linux. `web_design/scripts/batch_generate_program_annotations.sh` no longer depends on Bash 4 associative arrays, now de-duplicates through a Bash 3-compatible ordered-array helper, and strips leading zeros before canonical numeric formatting so IDs such as `M0012` are never reinterpreted with octal semantics during range expansion.
- Input-contract impact: mixed inputs such as `M0003-M0010,M0012-M0020` now expand to the correct canonical sequence on stock macOS Bash instead of skipping or renumbering range members. The shell entrypoint still accepts comma-separated singles plus inclusive ranges, but now does so without requiring a Homebrew-upgraded shell on the client machine.
- Validation impact: the batch script passed `bash -n` again after the compatibility rewrite, and a non-network dry run using `PYTHON_BIN=echo` confirmed that `M0003-M0010,M0012-M0020` expands to the expected `M0003` through `M0010` and `M0012` through `M0020` sequence before the browser export step.

## 2026-03-31 12:40

- Tightened the website Display page result-column behavior so `MATCHED ENTRIES` now behaves like a full scrollable browser pane instead of a truncated teaser list. The default result ordering was also corrected to follow canonical program IDs for idle and strict context views, eliminating the misleading `M0012` before `M0011` jump that came from ranking by module and network counts rather than by program identifier.
- UI impact: the left result column now renders the complete matched program set inside its own scroll container, preserving the selected-program detail pane on the right while users browse larger result sets.
- Validation impact: `node --check web_design/site/assets/display/display.js` passed after the sorting and scrolling changes, and the browser manifest order was rechecked to confirm the bug came from front-end ranking rather than export data corruption.

## 2026-03-31 12:51

- Reworked the `web_design` packaging workflow for server-side testing so the generated archive now includes the current website tree plus only the default PBMC expression demo assets instead of bundling every local test AnnData and stale upload cache. The packaging script now excludes archived snapshots, previous build outputs, stray Finder metadata, the stale upload `6b65e89868b9`, its derived cache, and the non-default reference datasets for brain, lung adenocarcinoma, kidney, DLPFC, and GBM.
- Artifact impact: the new package `web_design/dist/web_design_server_test_20260331_124553.tar.gz` preserves the active website runtime and the default `GSM6416058` PBMC demo while staying materially leaner and easier to move onto another server for verification.
- Validation impact: `bash -n web_design/scripts/package_site.sh` passed, the refreshed script produced the timestamped archive successfully, and a tar listing confirmed that among the heavy expression reference assets only the default `GSM6416058` raw and processed demo files remain in the packaged result.

## 2026-03-31 23:47

- Added a standalone `web_design/annotation_eval/` subsite for comparing multiple model annotations for the same program without changing the main Display page. The new route mounts at `/annotation-eval/`, keeps its own multi-version record store, exports its own static payload, and lets one selected program switch across stored results from different providers and models.
- Workflow impact: the new evaluation workspace now supports both API-driven and chat-only annotation intake. `generate_annotation_eval_batch.py` handles multi-program multi-model batches with retries, while `export_annotation_eval_chat_prompt.py` and `import_annotation_eval_chat_json.py` let ChatGPT or Claude web-chat results be exported as prompt packets and then imported back into the local eval store with near-native structured fields.
- Runtime hardening impact: the website annotation backend now treats OpenRouter JSON stages more defensively by retrying failed strict `json_object` calls as plain chat completions before attempting JSON repair. This makes newer models such as `z-ai/glm-5` less likely to fail immediately when they return null or nonstandard content under the stricter OpenRouter JSON mode.

## 2026-04-01 00:02

- Added a new `Fig_Co_1` analysis track for evaluating program-structure reliability in module space, including the design brief under `docs/designs/Fig_CO_1.md` and a dedicated source pipeline under `src/Add_26/Fig_Co_1/`. The new workflow reframes collaboration improvement evidence around module-level recurrence, cross-study mixing, structural metric computation, and query-program projection instead of relying only on existing high-level browser figures.
- Pipeline impact: the new source bundle now covers module-space construction, structure-metric computation, structure-panel plotting, query-program projection, shared helpers, and a single run script so the full figure can be rebuilt as one coherent analysis unit from raw GPD module resources.
- Output impact: this change introduces a self-contained figure-design narrative plus reproducible scripts for generating the collaboration-improvement panels and their supporting quantitative summaries, keeping the new figure logic separate from the `web_design` website runtime.

## 2026-04-27 21:44

- Extended the Fig 2 network-side plotting script with a new top-30 circos export for program `M0212`, so the activated endothelial-cell program now produces its own PDF panel alongside the existing selected program plots.
- Data impact: refreshed `web_design/annotation_eval/page/annotation_eval_payload.js` to the latest populated evaluation snapshot, bringing the static review page to `annotated_programs = 16`, `annotation_records = 20`, and default focus on `M0003` instead of the empty initial payload.
- Validation impact: `Rscript -e "parse(file='src/Fig_2/Fig2D_Other_Programs_Network.R')"` succeeded, and `node --check web_design/annotation_eval/page/annotation_eval_payload.js` also passed.
