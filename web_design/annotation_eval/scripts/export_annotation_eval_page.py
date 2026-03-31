#!/usr/bin/env python3
from __future__ import annotations

import csv
import json
import re
import sys
from datetime import datetime
from pathlib import Path


ROOT = Path(__file__).resolve().parents[3]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from web_design.annotation_eval.scripts.annotation_eval_common import (  # noqa: E402
    EVAL_PAYLOAD_JS_PATH,
    EVAL_PAYLOAD_JSON_PATH,
    load_eval_store,
    load_provider_catalog,
)


PROGRAM_CATALOG_PATH = (
    ROOT / "web_design" / "data" / "reference" / "browser" / "catalog" / "program_catalog.tsv"
)


def clean_text(value: object) -> str:
    return " ".join(str(value or "").split()).strip()


def parse_simple_list(value: object, limit: int = 6) -> list[str]:
    items: list[str] = []
    for token in str(value or "").split(","):
        text = clean_text(token)
        if not text or text in items:
            continue
        items.append(text)
        if len(items) >= limit:
            break
    return items


def parse_module_genes(value: object, limit: int = 6) -> list[str]:
    return parse_simple_list(value, limit=limit)


def parse_tissue_distribution(value: object) -> list[dict[str, int]]:
    tissues: list[dict[str, int]] = []
    for name, count in re.findall(r"([^()]+)\((\d+)\)", clean_text(value)):
        tissue = clean_text(name)
        if not tissue:
            continue
        tissues.append({"tissue": tissue, "count": int(count)})
    return tissues


def load_program_catalog() -> list[dict[str, object]]:
    if not PROGRAM_CATALOG_PATH.exists():
        raise FileNotFoundError(f"Missing {PROGRAM_CATALOG_PATH}")
    rows: list[dict[str, object]] = []
    with PROGRAM_CATALOG_PATH.open("r", encoding="utf-8", newline="") as handle:
        reader = csv.DictReader(handle, delimiter="\t")
        for row in reader:
            rows.append(
                {
                    "program_id": clean_text(row.get("program_id", "")),
                    "display_program_id": clean_text(row.get("display_program_id", "")),
                    "annotation": clean_text(row.get("annotation", "")),
                    "category": clean_text(row.get("category", "")),
                    "cell_type_group": clean_text(row.get("cell_type_group", "")),
                    "note": clean_text(row.get("note", "")),
                    "module_count": int(row.get("module_count", 0) or 0),
                    "network_count": int(row.get("network_count", 0) or 0),
                    "program_size": int(row.get("program_size", 0) or 0),
                    "top_genes_str": row.get("top_genes_str", ""),
                    "top_tissues_str": row.get("top_tissues_str", ""),
                    "tissue_distribution_str": row.get("tissue_distribution_str", ""),
                }
            )
    rows.sort(key=lambda item: item["program_id"])
    return rows


def export_annotation_eval_payload() -> dict:
    store = load_eval_store()
    catalog = load_program_catalog()
    provider_catalog = load_provider_catalog()

    records_by_program: dict[str, list[dict]] = {}
    for record in store.get("records", []):
        program_id = str(record.get("program_id", "")).strip()
        if not program_id:
            continue
        records_by_program.setdefault(program_id, []).append(
            {
                "record_id": record.get("record_id", ""),
                "program_id": program_id,
                "provider": record.get("provider", ""),
                "provider_label": record.get("provider_label", ""),
                "model": record.get("model", ""),
                "generated_at": record.get("generated_at", ""),
                "confidence_level": record.get("confidence_level", ""),
                "program_mode": record.get("program_mode", ""),
                "structured": record.get("structured", {}),
                "markdown": record.get("markdown", ""),
            }
        )

    for program_id, records in records_by_program.items():
        records.sort(
            key=lambda item: (
                item.get("generated_at", ""),
                item.get("provider", ""),
                item.get("model", ""),
            ),
            reverse=True,
        )

    programs = []
    for row in catalog:
        program_id = row["program_id"]
        versions = records_by_program.get(program_id, [])
        latest = versions[0] if versions else {}
        latest_summary = latest.get("structured", {}).get("summary", {}) if latest else {}
        programs.append(
            {
                "program_id": program_id,
                "display_program_id": row.get("display_program_id", program_id),
                "annotation": clean_text(row.get("annotation", "")),
                "category": clean_text(row.get("category", "")),
                "cell_type_group": clean_text(row.get("cell_type_group", "")),
                "note": clean_text(row.get("note", "")),
                "module_count": int(row.get("module_count", 0)),
                "network_count": int(row.get("network_count", 0)),
                "program_size": int(row.get("program_size", 0)),
                "top_genes": parse_module_genes(row.get("top_genes_str", ""), limit=8),
                "top_tissues": parse_simple_list(row.get("top_tissues_str", ""), limit=5),
                "tissue_distribution": parse_tissue_distribution(row.get("tissue_distribution_str", ""))[:8],
                "annotation_versions": len(versions),
                "latest_annotation": {
                    "provider": latest.get("provider", ""),
                    "provider_label": latest.get("provider_label", ""),
                    "model": latest.get("model", ""),
                    "generated_at": latest.get("generated_at", ""),
                    "confidence_level": latest.get("confidence_level", ""),
                    "program_mode": latest.get("program_mode", ""),
                    "verdict_title": latest_summary.get("verdict_title", ""),
                    "dominant_implication": latest_summary.get("dominant_implication", ""),
                },
            }
        )

    annotated_program_ids = [program["program_id"] for program in programs if program["annotation_versions"] > 0]
    default_program_id = (
        annotated_program_ids[0]
        if annotated_program_ids
        else (programs[0]["program_id"] if programs else "")
    )

    payload = {
        "schema_version": store.get("schema_version", ""),
        "generated_at": datetime.now().strftime("%Y-%m-%d %H:%M"),
        "stats": {
            "programs": len(programs),
            "annotated_programs": len(annotated_program_ids),
            "annotation_records": sum(len(records) for records in records_by_program.values()),
        },
        "default_program_id": default_program_id,
        "providers": provider_catalog,
        "programs": programs,
        "records_by_program": records_by_program,
    }

    EVAL_PAYLOAD_JSON_PATH.write_text(
        json.dumps(payload, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    EVAL_PAYLOAD_JS_PATH.write_text(
        "window.GPD_ANNOTATION_EVAL = "
        + json.dumps(payload, ensure_ascii=False, separators=(",", ":"))
        + ";\n",
        encoding="utf-8",
    )
    return payload


def main() -> None:
    payload = export_annotation_eval_payload()
    print(f"Wrote annotation eval payload JSON to {EVAL_PAYLOAD_JSON_PATH}")
    print(f"Wrote annotation eval payload JS to {EVAL_PAYLOAD_JS_PATH}")
    print(
        f"Programs={payload['stats']['programs']} "
        f"annotated={payload['stats']['annotated_programs']} "
        f"records={payload['stats']['annotation_records']}"
    )


if __name__ == "__main__":
    main()
