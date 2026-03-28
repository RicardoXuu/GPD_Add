from __future__ import annotations

from .gpd_reference import get_program_summary, list_program_summaries, load_program_detail


def _deep_links(program_id: str) -> dict:
    return {
        "browser": f"/site/browser.html?program={program_id}",
        "expression": f"/site/expression.html?program={program_id}",
        "gwas": f"/site/gwas.html?program={program_id}",
    }


def get_browser_program(program_id: str) -> dict:
    summary = get_program_summary(program_id)
    if summary is None:
        return {
            "program_id": program_id,
            "status": "not_found",
            "deep_links": _deep_links(program_id),
        }

    detail = load_program_detail(program_id)
    return {
        "status": "ready",
        "summary": summary,
        "detail": detail,
        "deep_links": _deep_links(program_id),
    }


def get_browser_manifest() -> dict:
    return {
        "status": "ready",
        "programs": list_program_summaries(),
    }
