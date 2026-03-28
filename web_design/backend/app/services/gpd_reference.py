from __future__ import annotations

import json
from functools import lru_cache
from pathlib import Path

from .paths import DATA_ROOT


BROWSER_REFERENCE_DIR = DATA_ROOT / "reference" / "browser"
BROWSER_MANIFEST_PATH = BROWSER_REFERENCE_DIR / "browser_manifest.json"
PROGRAM_DETAIL_DIR = BROWSER_REFERENCE_DIR / "program_details"
TOP_PROGRAM_GENES_FOR_SCORE = 30


@lru_cache(maxsize=1)
def load_browser_manifest() -> dict:
    return json.loads(BROWSER_MANIFEST_PATH.read_text(encoding="utf-8"))


@lru_cache(maxsize=2048)
def load_program_detail(program_id: str) -> dict:
    path = PROGRAM_DETAIL_DIR / f"{program_id}.json"
    if not path.exists():
        raise FileNotFoundError(f"Program detail asset not found for {program_id}: {path}")
    return json.loads(path.read_text(encoding="utf-8"))


def list_program_summaries() -> list[dict]:
    return load_browser_manifest().get("programs", [])


def get_program_summary(program_id: str) -> dict | None:
    for program in list_program_summaries():
        if program.get("program_id") == program_id:
            return program
    return None


def get_gene_index() -> dict[str, list[str]]:
    return load_browser_manifest().get("gene_index", {})


def get_program_gene_weights(program_id: str, limit: int = TOP_PROGRAM_GENES_FOR_SCORE) -> list[dict]:
    detail = load_program_detail(program_id)
    profile = detail.get("program", {}).get("gene_frequency_profile", [])
    weights = []
    for row in profile[:limit]:
        weights.append(
            {
                "symbol": str(row.get("symbol", "")),
                "rank": int(row.get("rank", 0)),
                "sample_num": float(row.get("sample_num", 0)),
                "degree": float(row.get("degree", 0)),
            }
        )
    return weights
