# Annotation Eval

This subtree hosts a standalone lightweight page for comparing different LLM annotation outputs for the same program.

Scope:

- does not modify the main `Display` page data contract
- stores its own annotation-evaluation records
- exports its own static payload for a standalone page
- provides its own batch generation script for multi-model, multi-program runs

Directory layout:

- `data/`
  - source-of-truth evaluation records and exported JSON payloads
- `page/`
  - standalone static page served at `/annotation-eval/`
- `scripts/`
  - batch annotation generation and static payload export

Primary runtime:

- page URL: `/annotation-eval/`
- record store: `web_design/annotation_eval/data/annotation_eval_records.json`
- exported payload: `web_design/annotation_eval/page/annotation_eval_payload.js`

Key scripts:

- run under `conda activate gpd_web`
- export static page payload
  - `python web_design/annotation_eval/scripts/export_annotation_eval_page.py`
- batch-generate evaluation records for multiple programs and models
  - `python web_design/annotation_eval/scripts/generate_annotation_eval_batch.py --programs M0001-M0003 --provider openrouter --models minimax/minimax-m2.7,anthropic/claude-sonnet-4.6`
  - `python web_design/annotation_eval/scripts/generate_annotation_eval_batch.py --programs M0001,M0011 --targets openrouter:minimax/minimax-m2.7,openai:gpt-5`
- export a copy-paste chat prompt for ChatGPT / Claude web UI
  - `python web_design/annotation_eval/scripts/export_annotation_eval_chat_prompt.py --program M0001`
- import a copied chat JSON reply into the eval store
  - `python web_design/annotation_eval/scripts/import_annotation_eval_chat_json.py --program M0001 --provider chatgpt-web --model "GPT-5.4 Chat" --json-file /path/to/reply.json`

Behavior:

- this subtree stores multiple annotation records per program
- records are keyed by `program_id + provider + model`, so rerunning the same provider/model pair refreshes that version instead of overwriting the whole program
- the standalone page reads only `annotation_eval` payloads and does not alter the main Display page
- chat-only workflow is supported: export one canonical prompt packet, paste it into ChatGPT or Claude, then import the returned JSON into `annotation_eval`
