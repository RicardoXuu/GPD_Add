#!/usr/bin/env python3

from __future__ import annotations

import csv
import json
from collections import defaultdict
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
SOURCE_ENRICHMENT = ROOT / "data" / "Add_26" / "Fig_5" / "fig5_enrichment_long.tsv"
SOURCE_TRAIT_META = ROOT / "data" / "Add_26" / "Fig_5" / "fig5_trait_metadata.tsv"
REF_DIR = ROOT / "web_design" / "data" / "reference" / "disease"
SITE_DIR = ROOT / "web_design" / "site" / "assets" / "data" / "disease"
REF_JSON = REF_DIR / "disease_reference.json"
SITE_JS = SITE_DIR / "disease_reference.js"


def load_tsv(path: Path) -> list[dict]:
    with path.open(encoding="utf-8", newline="") as handle:
        return list(csv.DictReader(handle, delimiter="\t"))


def as_float(value: str, default: float = 0.0) -> float:
    try:
        return float(value)
    except (TypeError, ValueError):
        return default


def as_int(value: str, default: int = 0) -> int:
    try:
        return int(float(value))
    except (TypeError, ValueError):
        return default


def build_payload() -> dict:
    enrichment_rows = load_tsv(SOURCE_ENRICHMENT)
    trait_rows = load_tsv(SOURCE_TRAIT_META)
    trait_meta = {
        (row.get("system", ""), row.get("trait", "")): row
        for row in trait_rows
    }

    by_program: dict[str, list[dict]] = defaultdict(list)
    system_counts: dict[str, dict] = defaultdict(lambda: {"system_label": "", "row_count": 0, "traits": set()})

    for row in enrichment_rows:
        program_id = row.get("program_id", "")
        if not program_id:
            continue

        trait = row.get("trait", "")
        system = row.get("system", "")
        meta = trait_meta.get((system, trait), {})
        system_label = row.get("system_label") or meta.get("system_label", system)
        trait_category = row.get("trait_category") or meta.get("trait_category", "")

        system_counts[system]["system_label"] = system_label
        system_counts[system]["row_count"] += 1
        if trait:
            system_counts[system]["traits"].add(trait)

        by_program[program_id].append(
            {
                "program_id": program_id,
                "display_program_id": row.get("display_program_id", program_id),
                "program_label": row.get("program_label", ""),
                "annotation": row.get("annotation", ""),
                "cell_type": row.get("cell_type", ""),
                "trait": trait,
                "trait_category": trait_category,
                "system": system,
                "system_label": system_label,
                "panel": row.get("panel", ""),
                "q_value": as_float(row.get("q_value")),
                "p_value": as_float(row.get("p_value")),
                "log10_q": as_float(row.get("log10_q")),
                "log10_q_capped": as_float(row.get("log10_q_capped")),
                "effect_ratio": as_float(row.get("effect_ratio")),
                "effect_ratio_capped": as_float(row.get("effect_ratio_capped")),
                "odds_ratio": as_float(row.get("odds_ratio")),
                "ci_low": as_float(row.get("ci_low")),
                "ci_high": as_float(row.get("ci_high")),
                "n_overlap": as_int(row.get("n_overlap")),
                "n_prog_genes": as_int(row.get("n_prog_genes")),
                "n_trait_genes": as_int(row.get("n_trait_genes")),
                "significant": str(row.get("significant", "")).upper() == "TRUE",
                "hub_label": row.get("hub_label", ""),
                "tissues": row.get("tissues", ""),
            }
        )

    for program_id, rows in by_program.items():
        rows.sort(
            key=lambda item: (
                not item["significant"],
                -item["log10_q_capped"],
                -item["effect_ratio_capped"],
                item["trait"],
            )
        )
        by_program[program_id] = rows

    systems = [
        {
            "system": system,
            "system_label": info["system_label"] or system,
            "row_count": info["row_count"],
            "trait_count": len(info["traits"]),
        }
        for system, info in sorted(system_counts.items())
        if system
    ]

    return {
        "source_file": str(SOURCE_ENRICHMENT.relative_to(ROOT)),
        "trait_metadata_file": str(SOURCE_TRAIT_META.relative_to(ROOT)),
        "row_count": len(enrichment_rows),
        "program_count": len(by_program),
        "systems": systems,
        "by_program": by_program,
    }


def main() -> None:
    REF_DIR.mkdir(parents=True, exist_ok=True)
    SITE_DIR.mkdir(parents=True, exist_ok=True)
    payload = build_payload()
    REF_JSON.write_text(json.dumps(payload, ensure_ascii=True, separators=(",", ":")), encoding="utf-8")
    SITE_JS.write_text(
        "window.GPD_DISEASE_REFERENCE = "
        + json.dumps(payload, ensure_ascii=True, separators=(",", ":"))
        + ";\n",
        encoding="utf-8",
    )
    print(f"Wrote disease reference JSON to {REF_JSON}")
    print(f"Wrote disease reference JS to {SITE_JS}")


if __name__ == "__main__":
    main()
