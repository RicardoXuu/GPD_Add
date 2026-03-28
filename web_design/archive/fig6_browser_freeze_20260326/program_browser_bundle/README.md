# Program Browser Bundle

## Static site

- Open `site/index.html` directly for the packaged browser preview.
- `site/assets/data.js` contains the bundled payload generated from `data/Add_26/Fig_6/browser_db/`.

## Live annotation backend

- `server/F6_03_annotation_service.py` exposes `/api/annotate` for user-supplied API keys.
- Responses include a structured interpretation object and a synchronized markdown rendering.
- Stored annotation records live under `data/Add_26/Fig_6/browser_db/annotations/`.
