#!/usr/bin/env python3

from __future__ import annotations

import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
RUN_ROOT = ROOT / "web_design" / "data" / "derived" / "expression_runs"
REF_DIR = ROOT / "web_design" / "data" / "reference" / "expression"
SITE_DIR = ROOT / "web_design" / "site" / "assets" / "data" / "expression"
REF_JSON = REF_DIR / "expression_demo.json"
SITE_JS = SITE_DIR / "expression_demo.js"


def load_demo_payload() -> dict:
    uploads: dict[str, dict] = {}
    if not RUN_ROOT.exists():
        return {"uploads": {}}

    for run_dir in sorted(path for path in RUN_ROOT.iterdir() if path.is_dir()):
        inspect_path = run_dir / "inspect.json"
        if not inspect_path.exists():
            continue
        inspect_record = json.loads(inspect_path.read_text(encoding="utf-8"))
        program_payloads = {}
        for result_path in sorted(run_dir.glob("M*.json")):
            program_payloads[result_path.stem] = json.loads(result_path.read_text(encoding="utf-8"))
        uploads[run_dir.name] = {
            "inspect": inspect_record,
            "programs": program_payloads,
        }

    preferred_uploads = [
        "demo_pbmc_labeled_gsm7048570",
        "demo_pbmc3k_final",
    ]
    default_upload_id = ""
    for upload_id in preferred_uploads:
        if upload_id in uploads:
            default_upload_id = upload_id
            break
    if not default_upload_id:
        default_upload_id = next(iter(uploads.keys()), "")
    return {
        "default_upload_id": default_upload_id,
        "upload_count": len(uploads),
        "uploads": uploads,
    }


def main() -> None:
    REF_DIR.mkdir(parents=True, exist_ok=True)
    SITE_DIR.mkdir(parents=True, exist_ok=True)
    payload = load_demo_payload()
    REF_JSON.write_text(json.dumps(payload, ensure_ascii=True, separators=(",", ":")), encoding="utf-8")
    SITE_JS.write_text(
        "window.GPD_EXPRESSION_DEMO = "
        + json.dumps(payload, ensure_ascii=True, separators=(",", ":"))
        + ";\n",
        encoding="utf-8",
    )
    print(f"Wrote expression demo JSON to {REF_JSON}")
    print(f"Wrote expression demo JS to {SITE_JS}")


if __name__ == "__main__":
    main()
