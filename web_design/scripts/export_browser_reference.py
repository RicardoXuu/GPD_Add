#!/usr/bin/env python3
# Environment:
# - Run from repository root: `Fig_Plot`
# - Python >= 3.10
# - Packages: standard library only
# Inputs:
# - `data/Add_26/Fig_6/browser_db/payload/browser_payload.json`
# - `data/Add_26/Fig_6/browser_db/payload/program_details/*.json`
# - `web_design/data/reference/browser/annotations/program_annotations.json`
# - `web_design/data/reference/browser/annotations/provider_catalog.json`
# Outputs:
# - `web_design/data/reference/browser/browser_manifest.json`
# - `web_design/data/reference/browser/display_payload.js`
# - `web_design/data/reference/browser/program_details/*.json`

from __future__ import annotations

import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
SOURCE_PAYLOAD = ROOT / "data" / "Add_26" / "Fig_6" / "browser_db" / "payload" / "browser_payload.json"
SOURCE_DETAIL_DIR = ROOT / "data" / "Add_26" / "Fig_6" / "browser_db" / "payload" / "program_details"
TARGET_DIR = ROOT / "web_design" / "data" / "reference" / "browser"
TARGET_DETAIL_DIR = TARGET_DIR / "program_details"
ANNOTATION_DIR = TARGET_DIR / "annotations"
ANNOTATION_STORE_PATH = ANNOTATION_DIR / "program_annotations.json"
PROVIDER_CATALOG_PATH = ANNOTATION_DIR / "provider_catalog.json"
DISPLAY_PAYLOAD_PATH = TARGET_DIR / "display_payload.js"
SITE_BROWSER_DIR = ROOT / "web_design" / "site" / "assets" / "data" / "browser"
SITE_BROWSER_DETAIL_DIR = SITE_BROWSER_DIR / "program_details"
SITE_BROWSER_MANIFEST_JSON = SITE_BROWSER_DIR / "browser_manifest.json"
SITE_BROWSER_MANIFEST_JS = SITE_BROWSER_DIR / "browser_manifest.js"
SITE_DISPLAY_PAYLOAD_PATH = SITE_BROWSER_DIR / "display_payload.js"

REPRESENTATIVE_MODULE_LIMIT = 24


def load_payload() -> dict:
    payload = json.loads(SOURCE_PAYLOAD.read_text(encoding="utf-8"))
    payload["annotations"] = load_annotation_records(payload.get("annotations", {}))
    payload["annotation_runtime"] = build_annotation_runtime(payload.get("annotation_runtime", {}))
    stats = dict(payload.get("stats", {}))
    stats["stored_annotations"] = len(payload.get("annotations", {}))
    payload["stats"] = stats
    return payload


def load_annotation_records(fallback: dict | None = None) -> dict[str, dict]:
    if ANNOTATION_STORE_PATH.exists():
        store = json.loads(ANNOTATION_STORE_PATH.read_text(encoding="utf-8"))
        records = {}
        for record in store.get("records", []):
            if not isinstance(record, dict):
                continue
            program_id = str(record.get("program_id", "")).strip()
            if not program_id:
                continue
            records[program_id] = record
        return records
    return dict(fallback or {})


def build_annotation_runtime(fallback: dict | None = None) -> dict:
    runtime = dict(fallback or {})
    if PROVIDER_CATALOG_PATH.exists():
        provider_catalog = json.loads(PROVIDER_CATALOG_PATH.read_text(encoding="utf-8"))
        runtime["schema_version"] = provider_catalog.get("schema_version", runtime.get("schema_version", ""))
        runtime["providers"] = provider_catalog.get("providers", runtime.get("providers", {}))
    runtime.setdefault("live_api_path", "/api/annotate")
    runtime.setdefault("default_provider", "openai")
    runtime.setdefault("pipeline_version", "2026-03-26")
    return runtime


def build_manifest(payload: dict, program_detail_asset_dir: str) -> dict:
    annotation_map = payload.get("annotations", {})
    manifest_programs = []

    for program in payload.get("programs", []):
        annotation_record = annotation_map.get(program["program_id"], {})
        structured_summary = annotation_record.get("structured", {}).get("summary", {})
        manifest_programs.append(
            {
                "program_id": program["program_id"],
                "display_program_id": program.get("display_program_id", program["program_id"]),
                "annotation": program.get("annotation", ""),
                "category": program.get("category", ""),
                "cell_type_group": program.get("cell_type_group", ""),
                "note": program.get("note", ""),
                "rare": bool(program.get("rare", False)),
                "module_count": int(program.get("module_count", 0)),
                "network_count": int(program.get("network_count", 0)),
                "program_size": int(program.get("program_size", 0)),
                "top_hubs": program.get("top_hubs", []),
                "top_genes": program.get("top_genes", []),
                "top_tissues": program.get("top_tissues", []),
                "tissue_distribution": program.get("tissue_distribution", []),
                "annotation_summary": {
                    "verdict_title": structured_summary.get("verdict_title", ""),
                    "confidence_level": annotation_record.get("confidence_level", ""),
                    "program_mode": annotation_record.get("program_mode", ""),
                    "dominant_implication": structured_summary.get("dominant_implication", ""),
                },
            }
        )

    return {
        "generated_at": payload.get("generated_at"),
        "source_generated_at": payload.get("generated_at"),
        "source_payload": str(SOURCE_PAYLOAD.relative_to(ROOT)),
        "stats": payload.get("stats", {}),
        "program_detail_asset_dir": program_detail_asset_dir,
        "programs": manifest_programs,
        "gene_index": payload.get("gene_index", {}),
    }


def build_display_payload(payload: dict, program_detail_asset_dir: str) -> dict:
    runtime_payload = dict(payload)
    runtime_payload["program_detail_asset_dir"] = program_detail_asset_dir
    return runtime_payload


def build_program_detail_map(payload: dict) -> dict[str, dict]:
    datasets = {
        dataset["dataset_key"]: dataset
        for dataset in payload.get("datasets", [])
    }
    modules_by_program: dict[str, list[dict]] = {}
    for module in payload.get("modules", []):
        merged = dict(module)
        dataset = datasets.get(module.get("dataset_key", ""), {})
        merged["dataset_title"] = dataset.get("dataset_title", "")
        merged["publication"] = dataset.get("publication", "")
        merged["collection_url"] = dataset.get("collection_url", "")
        modules_by_program.setdefault(module["program_id"], []).append(merged)

    for program_id, modules in modules_by_program.items():
        modules.sort(
            key=lambda item: (
                item.get("tissue", ""),
                -int(item.get("module_size", 0)),
                item.get("module_id", ""),
            )
        )
        modules_by_program[program_id] = modules[:REPRESENTATIVE_MODULE_LIMIT]

    details: dict[str, dict] = {}
    for program in payload.get("programs", []):
        program_id = program["program_id"]
        existing_detail_path = SOURCE_DETAIL_DIR / f"{program_id}.json"
        existing_detail = (
            json.loads(existing_detail_path.read_text(encoding="utf-8"))
            if existing_detail_path.exists()
            else {"program_id": program_id, "modules": {}}
        )
        details[program_id] = {
            "program_id": program_id,
            "program": program,
            "annotation_record": payload.get("annotations", {}).get(program_id),
            "representative_modules": modules_by_program.get(program_id, []),
            "modules": existing_detail.get("modules", {}),
            "module_gene_lists": existing_detail.get("modules", {}),
        }
    return details


def main() -> None:
    TARGET_DETAIL_DIR.mkdir(parents=True, exist_ok=True)
    SITE_BROWSER_DETAIL_DIR.mkdir(parents=True, exist_ok=True)
    payload = load_payload()
    manifest = build_manifest(payload, "program_details")
    site_manifest = build_manifest(payload, "assets/data/browser/program_details")
    display_payload = build_display_payload(payload, "../data/reference/browser/program_details")
    site_display_payload = build_display_payload(payload, "assets/data/browser/program_details")
    details = build_program_detail_map(payload)

    (TARGET_DIR / "browser_manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=True, separators=(",", ":")),
        encoding="utf-8",
    )
    DISPLAY_PAYLOAD_PATH.write_text(
        "window.GPD_BROWSER_DATA = "
        + json.dumps(display_payload, ensure_ascii=True, separators=(",", ":"))
        + ";\n",
        encoding="utf-8",
    )
    SITE_BROWSER_MANIFEST_JSON.write_text(
        json.dumps(site_manifest, ensure_ascii=True, separators=(",", ":")),
        encoding="utf-8",
    )
    SITE_BROWSER_MANIFEST_JS.write_text(
        "window.GPD_BROWSER_MANIFEST = "
        + json.dumps(site_manifest, ensure_ascii=True, separators=(",", ":"))
        + ";\n",
        encoding="utf-8",
    )
    SITE_DISPLAY_PAYLOAD_PATH.write_text(
        "window.GPD_BROWSER_DATA = "
        + json.dumps(site_display_payload, ensure_ascii=True, separators=(",", ":"))
        + ";\n",
        encoding="utf-8",
    )

    for program_id, detail in details.items():
        (TARGET_DETAIL_DIR / f"{program_id}.json").write_text(
            json.dumps(detail, ensure_ascii=True, separators=(",", ":")),
            encoding="utf-8",
        )
        (SITE_BROWSER_DETAIL_DIR / f"{program_id}.json").write_text(
            json.dumps(detail, ensure_ascii=True, separators=(",", ":")),
            encoding="utf-8",
        )
        (SITE_BROWSER_DETAIL_DIR / f"{program_id}.js").write_text(
            "window.GPD_BROWSER_PROGRAM_DETAILS = window.GPD_BROWSER_PROGRAM_DETAILS || {};\n"
            + f'window.GPD_BROWSER_PROGRAM_DETAILS["{program_id}"] = '
            + json.dumps(detail, ensure_ascii=True, separators=(",", ":"))
            + ";\n",
            encoding="utf-8",
        )

    print(f"Wrote browser manifest to {TARGET_DIR / 'browser_manifest.json'}")
    print(f"Wrote display runtime payload to {DISPLAY_PAYLOAD_PATH}")
    print(f"Wrote {len(details)} program detail assets to {TARGET_DETAIL_DIR}")
    print(f"Wrote site browser assets to {SITE_BROWSER_DIR}")


if __name__ == "__main__":
    main()
