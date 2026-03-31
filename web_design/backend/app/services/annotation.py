#!/usr/bin/env python3
# Shared helpers for the Add_26 Fig_6 program browser annotation workflow.

from __future__ import annotations

import json
import os
import re
import socket
import shutil
import urllib.error
import urllib.request
from datetime import datetime
from pathlib import Path
from typing import Any

import pandas as pd

from .paths import DATA_ROOT


ROOT = Path(__file__).resolve().parents[4]
WEB_BROWSER_REFERENCE_DIR = DATA_ROOT / "reference" / "browser"
CATALOG_DIR = WEB_BROWSER_REFERENCE_DIR / "catalog"
ANNOTATION_DIR = WEB_BROWSER_REFERENCE_DIR / "annotations"
PROGRAM_CATALOG_PATH = CATALOG_DIR / "program_catalog.tsv"
PROGRAM_GENE_WEIGHTS_PATH = CATALOG_DIR / "program_gene_weights.tsv"
MODULE_CATALOG_PATH = CATALOG_DIR / "module_catalog.tsv"
PROGRAM_ANNOTATIONS_PATH = ANNOTATION_DIR / "program_annotations.json"
PROVIDER_CATALOG_PATH = ANNOTATION_DIR / "provider_catalog.json"

LEGACY_BROWSER_DB_DIR = ROOT / "data" / "Add_26" / "Fig_6" / "browser_db"
LEGACY_CATALOG_DIR = LEGACY_BROWSER_DB_DIR / "catalog"
LEGACY_ANNOTATION_DIR = LEGACY_BROWSER_DB_DIR / "annotations"
LEGACY_PROGRAM_CATALOG_PATH = LEGACY_CATALOG_DIR / "program_catalog.tsv"
LEGACY_PROGRAM_GENE_WEIGHTS_PATH = LEGACY_CATALOG_DIR / "program_gene_weights.tsv"
LEGACY_MODULE_CATALOG_PATH = LEGACY_CATALOG_DIR / "module_catalog.tsv"
LEGACY_PROGRAM_ANNOTATIONS_PATH = LEGACY_ANNOTATION_DIR / "program_annotations.json"
LEGACY_PROVIDER_CATALOG_PATH = LEGACY_ANNOTATION_DIR / "provider_catalog.json"

ANNOTATION_SCHEMA_VERSION = "2026-03-26"
ANNOTATION_PIPELINE_VERSION = "2026-03-26"
DEFAULT_TIMEOUT_SECONDS = int(os.environ.get("GPD_ANNOTATION_TIMEOUT_SECONDS", "420"))
OPENROUTER_TIMEOUT_SECONDS = int(os.environ.get("GPD_OPENROUTER_TIMEOUT_SECONDS", "540"))
DEFAULT_PROVIDER_RETRY_COUNT = int(os.environ.get("GPD_ANNOTATION_RETRY_COUNT", "2"))
DEFAULT_TEMPERATURE = 0.1
DEFAULT_MAX_OUTPUT_TOKENS = 2400

PROMPT_GENE_LIMIT = 50
PROMPT_HUB_GENE_LIMIT = 15
PROMPT_MODULE_LIMIT = 12
PROMPT_MODULE_TOP_GENE_LIMIT = 6

PROGRAM_MODES = {
    "identity": "identity",
    "cell identity": "identity",
    "lineage": "identity",
    "state": "state",
    "cell state": "state",
    "subtype": "state",
    "subtype/state": "state",
    "activity": "activity",
    "process": "activity",
    "pathway": "activity",
    "developmental": "developmental",
    "development": "developmental",
    "morphogenesis": "developmental",
    "disease-response": "disease-response",
    "disease response": "disease-response",
    "stress": "disease-response",
    "stress-response": "disease-response",
    "mixed": "mixed",
}
EVIDENCE_GROUP_ORDER = [
    ("identity_markers", "Identity markers"),
    ("process_markers", "Process / pathway markers"),
    ("state_markers", "State / stress markers"),
    ("developmental_markers", "Developmental markers"),
    ("generic_or_housekeeping", "Generic / housekeeping genes"),
]
PIPELINE_STAGE_ORDER = [
    "evidence",
    "hypotheses",
    "validation",
    "refinement",
    "report",
]


PROVIDER_CATALOG: dict[str, dict[str, Any]] = {
    "openai": {
        "label": "ChatGPT / OpenAI",
        "protocol": "openai_responses",
        "endpoint": "https://api.openai.com/v1/responses",
        "api_key_env": "OPENAI_API_KEY",
        "default_model": "gpt-5",
        "models": [
            {"id": "gpt-5", "label": "GPT-5", "note": "Full frontier reasoning model."},
            {"id": "gpt-5-mini", "label": "GPT-5 Mini", "note": "Lower cost, faster turnaround."},
        ],
    },
    "deepseek": {
        "label": "DeepSeek",
        "protocol": "openai_chat_completions",
        "endpoint": "https://api.deepseek.com/chat/completions",
        "api_key_env": "DEEPSEEK_API_KEY",
        "default_model": "deepseek-chat",
        "models": [
            {"id": "deepseek-chat", "label": "DeepSeek Chat", "note": "DeepSeek-V3.2 non-thinking mode."},
            {"id": "deepseek-reasoner", "label": "DeepSeek Reasoner", "note": "DeepSeek-V3.2 thinking mode."},
        ],
    },
    "anthropic": {
        "label": "Claude / Anthropic",
        "protocol": "anthropic_messages",
        "endpoint": "https://api.anthropic.com/v1/messages",
        "api_key_env": "ANTHROPIC_API_KEY",
        "default_model": "claude-sonnet-4-20250514",
        "models": [
            {"id": "claude-sonnet-4-20250514", "label": "Claude Sonnet 4", "note": "Fast balanced Claude model."},
            {"id": "claude-opus-4-1-20250805", "label": "Claude Opus 4.1", "note": "Highest-capability Anthropic model."},
            {"id": "claude-3-7-sonnet-20250219", "label": "Claude Sonnet 3.7", "note": "Older but still useful fallback."},
        ],
    },
    "gemini": {
        "label": "Gemini / Google",
        "protocol": "openai_chat_completions",
        "endpoint": "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions",
        "api_key_env": "GEMINI_API_KEY",
        "default_model": "gemini-2.5-pro",
        "models": [
            {"id": "gemini-2.5-pro", "label": "Gemini 2.5 Pro", "note": "State-of-the-art reasoning model."},
            {"id": "gemini-2.5-flash", "label": "Gemini 2.5 Flash", "note": "Balanced speed and reasoning."},
            {"id": "gemini-2.5-flash-lite", "label": "Gemini 2.5 Flash-Lite", "note": "Fastest low-cost option."},
        ],
    },
    "openrouter": {
        "label": "OpenRouter",
        "protocol": "openai_chat_completions",
        "endpoint": "https://openrouter.ai/api/v1/chat/completions",
        "api_key_env": "OPENROUTER_API_KEY",
        "default_model": "anthropic/claude-sonnet-4.6",
        "models": [
            {"id": "minimax/minimax-m2.7", "label": "MiniMax M2.7", "note": "Agentic productivity model on OpenRouter."},
            {"id": "anthropic/claude-sonnet-4.6", "label": "Claude Sonnet 4.6", "note": "High-usage frontier coding model on OpenRouter."},
            {"id": "anthropic/claude-opus-4.6", "label": "Claude Opus 4.6", "note": "Highest-capability Claude choice on OpenRouter."},
            {"id": "openai/gpt-5.1", "label": "GPT-5.1", "note": "Current OpenAI frontier option on OpenRouter."},
            {"id": "google/gemini-2.5-pro", "label": "Gemini 2.5 Pro", "note": "Long-context scientific reasoning."},
            {"id": "google/gemini-2.5-flash", "label": "Gemini 2.5 Flash", "note": "Faster lower-cost Google option."},
            {"id": "deepseek/deepseek-chat-v3.1", "label": "DeepSeek V3.1", "note": "Strong open-weight-style reasoning option."},
            {"id": "x-ai/grok-4-fast", "label": "Grok 4 Fast", "note": "Large-context fast reasoning option."},
        ],
    },
}


def clean_text(value: object) -> str:
    if pd.isna(value):
        return ""
    return re.sub(r"\s+", " ", str(value)).strip()


def canonical_program_id(value: str) -> str:
    match = re.search(r"(\d+)", str(value))
    if not match:
        raise ValueError(f"Invalid program identifier: {value}")
    return f"M{int(match.group(1)):04d}"


def ensure_annotation_dirs() -> None:
    CATALOG_DIR.mkdir(parents=True, exist_ok=True)
    ANNOTATION_DIR.mkdir(parents=True, exist_ok=True)
    LEGACY_ANNOTATION_DIR.mkdir(parents=True, exist_ok=True)
    _ensure_reference_file(PROGRAM_CATALOG_PATH, LEGACY_PROGRAM_CATALOG_PATH)
    _ensure_reference_file(PROGRAM_GENE_WEIGHTS_PATH, LEGACY_PROGRAM_GENE_WEIGHTS_PATH)
    _ensure_reference_file(MODULE_CATALOG_PATH, LEGACY_MODULE_CATALOG_PATH)
    _ensure_reference_file(PROGRAM_ANNOTATIONS_PATH, LEGACY_PROGRAM_ANNOTATIONS_PATH)
    _ensure_reference_file(PROVIDER_CATALOG_PATH, LEGACY_PROVIDER_CATALOG_PATH)


def _ensure_reference_file(target: Path, legacy_source: Path) -> None:
    if target.exists() or not legacy_source.exists():
        return
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(legacy_source, target)


def _mirror_to_legacy(source: Path, legacy_target: Path) -> None:
    if not source.exists():
        return
    legacy_target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source, legacy_target)


def load_program_catalog() -> pd.DataFrame:
    if not PROGRAM_CATALOG_PATH.exists():
        raise FileNotFoundError(
            f"Missing {PROGRAM_CATALOG_PATH}. Re-run F6_01_build_resource_browser.py first."
        )
    catalog = pd.read_csv(PROGRAM_CATALOG_PATH, sep="\t", dtype=str)
    for column in ("module_count", "network_count", "program_size"):
        if column in catalog.columns:
            catalog[column] = pd.to_numeric(catalog[column], errors="coerce").fillna(0).astype(int)
    return catalog


def load_program_gene_weights() -> pd.DataFrame:
    if not PROGRAM_GENE_WEIGHTS_PATH.exists():
        raise FileNotFoundError(
            f"Missing {PROGRAM_GENE_WEIGHTS_PATH}. Re-run F6_01_build_resource_browser.py first."
        )
    weights = pd.read_csv(PROGRAM_GENE_WEIGHTS_PATH, sep="\t")
    weights["program_id"] = weights["program_id"].astype(str)
    weights["symbol"] = weights["symbol"].map(clean_text)
    for column in ("rank", "sample_num", "degree"):
        weights[column] = pd.to_numeric(weights[column], errors="coerce").fillna(0).astype(int)
    for column in ("sample_weight_norm", "degree_weight_norm", "combined_weight"):
        if column in weights.columns:
            weights[column] = pd.to_numeric(weights[column], errors="coerce").fillna(0.0)
    return weights


def load_module_catalog() -> pd.DataFrame:
    if not MODULE_CATALOG_PATH.exists():
        raise FileNotFoundError(
            f"Missing {MODULE_CATALOG_PATH}. Re-run F6_01_build_resource_browser.py first."
        )
    modules = pd.read_csv(MODULE_CATALOG_PATH, sep="\t", dtype=str)
    for column in ("module_size",):
        if column in modules.columns:
            modules[column] = pd.to_numeric(modules[column], errors="coerce").fillna(0).astype(int)
    modules["top_genes"] = modules.get("top_genes_str", "").map(parse_module_genes)
    return modules


def load_annotation_store() -> dict[str, Any]:
    ensure_annotation_dirs()
    if not PROGRAM_ANNOTATIONS_PATH.exists():
        return {
            "schema_version": ANNOTATION_SCHEMA_VERSION,
            "generated_at": "",
            "records": [],
        }
    loaded = json.loads(PROGRAM_ANNOTATIONS_PATH.read_text(encoding="utf-8"))
    normalized_records = [
        normalize_annotation_record(item)
        for item in loaded.get("records", [])
        if isinstance(item, dict)
    ]
    loaded["records"] = normalized_records
    loaded["schema_version"] = ANNOTATION_SCHEMA_VERSION
    return loaded


def write_annotation_store(store: dict[str, Any]) -> None:
    ensure_annotation_dirs()
    records = [
        normalize_annotation_record(item)
        for item in store.get("records", [])
        if isinstance(item, dict)
    ]
    store["records"] = records
    store["schema_version"] = ANNOTATION_SCHEMA_VERSION
    PROGRAM_ANNOTATIONS_PATH.write_text(
        json.dumps(store, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    _mirror_to_legacy(PROGRAM_ANNOTATIONS_PATH, LEGACY_PROGRAM_ANNOTATIONS_PATH)


def upsert_annotation_record(store: dict[str, Any], record: dict[str, Any]) -> dict[str, Any]:
    normalized_record = normalize_annotation_record(record)
    records = [item for item in store.get("records", []) if item.get("program_id") != normalized_record.get("program_id")]
    records.append(normalized_record)
    records.sort(key=lambda item: item.get("program_id", ""))
    store["schema_version"] = ANNOTATION_SCHEMA_VERSION
    store["generated_at"] = datetime.now().strftime("%Y-%m-%d %H:%M")
    store["records"] = records
    return store


def normalize_annotation_record(record: dict[str, Any]) -> dict[str, Any]:
    normalized = json.loads(json.dumps(record, ensure_ascii=False))

    normalized.pop("quality_score", None)
    normalized.pop("quality_band", None)

    structured = normalized.get("structured", {})
    if isinstance(structured, dict):
        summary = structured.get("summary", {})
        if isinstance(summary, dict):
            summary.pop("quality_rationale", None)
            summary.pop("quality_score", None)
            summary.pop("quality_band", None)
        structured.pop("quality_scoring", None)

    stage_outputs = normalized.get("stage_outputs", {})
    if isinstance(stage_outputs, dict):
        report_stage = stage_outputs.get("report", {})
        if isinstance(report_stage, dict):
            report_summary = report_stage.get("summary", {})
            if isinstance(report_summary, dict):
                report_summary.pop("quality_rationale", None)
                report_summary.pop("quality_score", None)
                report_summary.pop("quality_band", None)
            report_stage.pop("quality_scoring", None)

    return normalized


def parse_module_genes(value: object, limit: int = PROMPT_MODULE_TOP_GENE_LIMIT) -> list[str]:
    genes: list[str] = []
    for token in str(value or "").split(","):
        gene = clean_text(token)
        if not gene or gene in genes:
            continue
        genes.append(gene)
        if len(genes) >= limit:
            break
    return genes


def parse_tissue_distribution(value: object) -> list[dict[str, int]]:
    tissues: list[dict[str, int]] = []
    for name, count in re.findall(r"([^()]+)\((\d+)\)", clean_text(value)):
        tissue = clean_text(name)
        if not tissue:
            continue
        tissues.append({"tissue": tissue, "count": int(count)})
    return tissues


def build_module_contexts(modules: pd.DataFrame, limit: int = PROMPT_MODULE_LIMIT) -> list[dict[str, Any]]:
    if modules.empty:
        return []

    ranked = modules.sort_values(
        ["module_size", "tissue", "disease", "module_id"],
        ascending=[False, True, True, True],
    )
    selected: list[dict[str, Any]] = []
    seen_tissues: set[str] = set()

    for row in ranked.itertuples(index=False):
        tissue = clean_text(getattr(row, "tissue", "")) or "Unknown"
        if tissue in seen_tissues and len(selected) >= max(4, limit // 2):
            continue
        seen_tissues.add(tissue)
        selected.append(
            {
                "module_id": str(row.module_id),
                "dataset_key": clean_text(getattr(row, "dataset_key", "")),
                "tissue": tissue,
                "disease": clean_text(getattr(row, "disease", "")) or "normal",
                "module_size": int(getattr(row, "module_size", 0)),
                "top_genes": list(getattr(row, "top_genes", [])[:PROMPT_MODULE_TOP_GENE_LIMIT]),
            }
        )
        if len(selected) >= limit:
            return selected

    return selected[:limit]


def build_program_context(
    program_id: str,
    *,
    gene_limit: int = PROMPT_GENE_LIMIT,
    hub_limit: int = PROMPT_HUB_GENE_LIMIT,
    module_limit: int = PROMPT_MODULE_LIMIT,
) -> dict[str, Any]:
    canonical_id = canonical_program_id(program_id)
    catalog = load_program_catalog()
    weights = load_program_gene_weights()
    modules = load_module_catalog()

    program_row = catalog.loc[catalog["program_id"] == canonical_id, :]
    if program_row.empty:
        raise KeyError(f"Program {canonical_id} not found in {PROGRAM_CATALOG_PATH}")
    row = program_row.iloc[0]

    gene_rows = (
        weights.loc[weights["program_id"] == canonical_id, :]
        .sort_values(["rank", "sample_num", "degree", "symbol"], ascending=[True, False, False, True])
        .copy()
    )
    if gene_rows.empty:
        raise KeyError(f"Program {canonical_id} has no gene entries in {PROGRAM_GENE_WEIGHTS_PATH}")

    prompt_gene_rows = gene_rows.head(gene_limit)
    prompt_gene_records = [
        {
            "symbol": str(item.symbol),
            "rank": int(item.rank),
            "sample_num": int(item.sample_num),
            "degree": int(item.degree),
        }
        for item in prompt_gene_rows.itertuples(index=False)
    ]

    included_symbols = {record["symbol"] for record in prompt_gene_records}
    hub_gene_rows = (
        gene_rows.sort_values(["degree", "sample_num", "rank", "symbol"], ascending=[False, False, True, True])
        .loc[~gene_rows["symbol"].isin(included_symbols), :]
        .head(hub_limit)
    )
    hub_gene_records = [
        {
            "symbol": str(item.symbol),
            "rank": int(item.rank),
            "sample_num": int(item.sample_num),
            "degree": int(item.degree),
        }
        for item in hub_gene_rows.itertuples(index=False)
    ]

    tissue_distribution = parse_tissue_distribution(row.get("tissue_distribution_str", ""))
    program_modules = modules.loc[modules["program_id"] == canonical_id, :].copy()

    return {
        "program_id": canonical_id,
        "annotation": clean_text(row.get("annotation", "")),
        "category": clean_text(row.get("category", "")),
        "cell_type_group": clean_text(row.get("cell_type_group", "")),
        "note": clean_text(row.get("note", "")),
        "module_count": int(row.get("module_count", 0)),
        "network_count": int(row.get("network_count", 0)),
        "program_size": int(row.get("program_size", 0)),
        "genes": prompt_gene_records,
        "hub_genes": hub_gene_records,
        "tissue_distribution": tissue_distribution,
        "module_contexts": build_module_contexts(program_modules, module_limit),
    }


def build_gene_reference_map(context: dict[str, Any]) -> dict[str, dict[str, Any]]:
    gene_map: dict[str, dict[str, Any]] = {}
    for gene in [*context.get("genes", []), *context.get("hub_genes", [])]:
        symbol = clean_text(gene.get("symbol", ""))
        if symbol:
            gene_map[symbol.upper()] = {
                "symbol": symbol,
                "rank": int(gene.get("rank", 0)),
                "sample_num": int(gene.get("sample_num", 0)),
                "degree": int(gene.get("degree", 0)),
            }
    return gene_map


def context_for_prompt(context: dict[str, Any]) -> dict[str, Any]:
    return {
        "program_id": context["program_id"],
        "existing_annotation": context["annotation"] or None,
        "existing_category": context["category"] or None,
        "broad_cell_group": context["cell_type_group"] or None,
        "note": context["note"] or None,
        "module_count": context["module_count"],
        "network_count": context["network_count"],
        "program_size": context["program_size"],
        "top_genes_by_frequency": context["genes"],
        "additional_hub_genes_by_degree": context["hub_genes"],
        "tissue_distribution": context["tissue_distribution"],
        "representative_module_contexts": context["module_contexts"],
    }


def build_base_system_prompt() -> str:
    return (
        "You are an expert computational biologist interpreting human gene programs from "
        "aggregated single-cell resources. A gene program may represent cell identity, subtype/state, "
        "shared biological activity, developmental biology, disease or stress response, or mixed biology. "
        "Work conservatively. Separate identity evidence from process or state evidence. "
        "Every claim must be grounded only in the supplied genes, raw frequency, raw degree, rank, "
        "module provenance, tissue distribution, and weak priors. Return valid JSON only with no markdown fences."
    )


def build_evidence_stage_prompt(context: dict[str, Any]) -> str:
    payload = context_for_prompt(context)
    return (
        "Task: read the program evidence before proposing any final interpretation.\n\n"
        "Rules:\n"
        "1. Use only the supplied human program evidence.\n"
        "2. Existing annotation, category, and cell group are weak priors only.\n"
        "3. Separate genes into identity markers, process/pathway markers, state/stress markers, "
        "developmental markers, and generic or housekeeping genes.\n"
        "4. Do not force every program into a concrete cell subtype.\n"
        "5. Return strict JSON with the exact top-level keys listed below.\n\n"
        "Return JSON schema:\n"
        "{\n"
        '  "program_mode_candidates": [{"mode": "...", "confidence": "...", "reason": "..."}],\n'
        '  "identity_markers": [{"symbol": "...", "rank": 0, "frequency": 0, "degree": 0, "reason": "..."}],\n'
        '  "process_markers": [{"symbol": "...", "rank": 0, "frequency": 0, "degree": 0, "reason": "..."}],\n'
        '  "state_markers": [{"symbol": "...", "rank": 0, "frequency": 0, "degree": 0, "reason": "..."}],\n'
        '  "developmental_markers": [{"symbol": "...", "rank": 0, "frequency": 0, "degree": 0, "reason": "..."}],\n'
        '  "generic_or_housekeeping": [{"symbol": "...", "rank": 0, "frequency": 0, "degree": 0, "reason": "..."}],\n'
        '  "context_summary": "...",\n'
        '  "ambiguity_notes": ["...", "..."]\n'
        "}\n\n"
        f"Program evidence JSON:\n{json.dumps(payload, ensure_ascii=False, indent=2)}"
    )


def build_hypothesis_stage_prompt(context: dict[str, Any], evidence: dict[str, Any], revision_focus: list[str] | None = None) -> str:
    payload = context_for_prompt(context)
    revision_text = (
        f"\nAdditional revision focus from validator:\n{json.dumps(revision_focus, ensure_ascii=False, indent=2)}\n"
        if revision_focus
        else ""
    )
    return (
        "Task: propose the strongest program-level biological interpretations.\n\n"
        "Rules:\n"
        "1. Generate exactly 3 candidate interpretations.\n"
        "2. Each candidate must identify whether the program is mainly identity, state, activity, developmental, disease-response, or mixed.\n"
        "3. Each candidate must include supporting genes and counter-evidence.\n"
        "4. If the evidence is shared or generic, say so explicitly.\n"
        "5. Return strict JSON only.\n\n"
        "Return JSON schema:\n"
        "{\n"
        '  "possible_interpretations": [\n'
        "    {\n"
        '      "rank": 1,\n'
        '      "title": "...",\n'
        '      "program_mode": "...",\n'
        '      "confidence": "...",\n'
        '      "summary": "...",\n'
        '      "supporting_genes": [{"symbol": "...", "rank": 0, "frequency": 0, "degree": 0}],\n'
        '      "supporting_evidence": ["...", "..."],\n'
        '      "counter_evidence": ["...", "..."],\n'
        '      "cell_type_or_state_implications": ["...", "..."],\n'
        '      "potential_uses": ["...", "..."]\n'
        "    }\n"
        "  ],\n"
        '  "provisional_best_interpretation": "..."\n'
        "}\n\n"
        f"Program context JSON:\n{json.dumps(payload, ensure_ascii=False, indent=2)}\n\n"
        f"Evidence stage JSON:\n{json.dumps(evidence, ensure_ascii=False, indent=2)}"
        f"{revision_text}"
    )


def build_validation_stage_prompt(context: dict[str, Any], evidence: dict[str, Any], hypotheses: dict[str, Any]) -> str:
    payload = context_for_prompt(context)
    return (
        "Task: validate the candidate interpretations conservatively.\n\n"
        "Rules:\n"
        "1. Flag claims that are unsupported, overly specific, or that confuse identity with shared biological activity.\n"
        "2. If the evidence does not justify a precise cell subtype, say so.\n"
        "3. Return strict JSON only.\n\n"
        "Return JSON schema:\n"
        "{\n"
        '  "supported_points": ["...", "..."],\n'
        '  "overreach_risks": ["...", "..."],\n'
        '  "missing_evidence": ["...", "..."],\n'
        '  "ambiguity_notes": ["...", "..."],\n'
        '  "revision_needed": true,\n'
        '  "revision_focus": ["...", "..."]\n'
        "}\n\n"
        f"Program context JSON:\n{json.dumps(payload, ensure_ascii=False, indent=2)}\n\n"
        f"Evidence stage JSON:\n{json.dumps(evidence, ensure_ascii=False, indent=2)}\n\n"
        f"Hypothesis stage JSON:\n{json.dumps(hypotheses, ensure_ascii=False, indent=2)}"
    )


def build_report_stage_prompt(
    context: dict[str, Any],
    evidence: dict[str, Any],
    hypotheses: dict[str, Any],
    validation: dict[str, Any],
) -> str:
    payload = context_for_prompt(context)
    return (
        "Task: assemble the final program interpretation as structured output.\n\n"
        "Rules:\n"
        "1. Keep the final verdict conservative and aligned with the supplied evidence.\n"
        "2. Distinguish cell identity implications from broader activity, state, developmental, or disease-response signals.\n"
        "3. The final verdict may be broader than a cell type if the evidence is broad.\n"
        "4. Return strict JSON only.\n\n"
        "Return JSON schema:\n"
        "{\n"
        '  "summary": {\n'
        '    "verdict_title": "...",\n'
        '    "verdict": "...",\n'
        '    "program_mode": "...",\n'
        '    "confidence_level": "...",\n'
        '    "dominant_implication": "..."\n'
        "  },\n"
        '  "possible_interpretations": [\n'
        "    {\n"
        '      "rank": 1,\n'
        '      "title": "...",\n'
        '      "program_mode": "...",\n'
        '      "confidence": "...",\n'
        '      "summary": "...",\n'
        '      "supporting_genes": [{"symbol": "...", "rank": 0, "frequency": 0, "degree": 0}],\n'
        '      "supporting_evidence": ["...", "..."],\n'
        '      "counter_evidence": ["...", "..."]\n'
        "    }\n"
        "  ],\n"
        '  "cell_type_state_implications": ["...", "..."],\n'
        '  "evidence_groups": [\n'
        '    {"label": "...", "summary": "...", "genes": [{"symbol": "...", "rank": 0, "frequency": 0, "degree": 0}]}\n'
        "  ],\n"
        '  "validation_notes": {\n'
        '    "supported_points": ["...", "..."],\n'
        '    "overreach_risks": ["...", "..."],\n'
        '    "ambiguity_notes": ["...", "..."],\n'
        '    "review_recommendation": "..."\n'
        "  },\n"
        '  "potential_applications": ["...", "..."]\n'
        "}\n\n"
        f"Program context JSON:\n{json.dumps(payload, ensure_ascii=False, indent=2)}\n\n"
        f"Evidence stage JSON:\n{json.dumps(evidence, ensure_ascii=False, indent=2)}\n\n"
        f"Validated hypotheses JSON:\n{json.dumps(hypotheses, ensure_ascii=False, indent=2)}\n\n"
        f"Validation stage JSON:\n{json.dumps(validation, ensure_ascii=False, indent=2)}"
    )


def _openai_compatible_payload(model: str, system_prompt: str, user_prompt: str) -> dict[str, Any]:
    return {
        "model": model,
        "messages": [
            {"role": "system", "content": system_prompt},
            {"role": "user", "content": user_prompt},
        ],
        "temperature": DEFAULT_TEMPERATURE,
    }


def _extract_openai_chat_text(response_json: dict[str, Any]) -> str:
    choices = response_json.get("choices", [])
    if not choices:
        raise RuntimeError(f"Empty choices in response: {response_json}")
    choice = choices[0] if isinstance(choices[0], dict) else {}
    message = choice.get("message", {}) if isinstance(choice.get("message", {}), dict) else {}
    content = message.get("content", "")
    if isinstance(content, list):
        text_chunks = []
        for item in content:
            if isinstance(item, dict) and item.get("type") in {"text", "output_text"}:
                text_chunks.append(item.get("text", ""))
        content = "\n".join(chunk for chunk in text_chunks if chunk)
    elif isinstance(content, dict):
        content = content.get("text", "")

    text = str(content or "").strip()
    if not text:
        fallback_candidates = [
            choice.get("text", ""),
            response_json.get("output_text", ""),
        ]
        for candidate in fallback_candidates:
            if isinstance(candidate, list):
                candidate_text = "\n".join(str(item).strip() for item in candidate if str(item).strip())
            else:
                candidate_text = str(candidate or "").strip()
            if candidate_text:
                text = candidate_text
                break
    if not text:
        raise RuntimeError(f"Could not extract text from response: {response_json}")
    return text


def _extract_openai_responses_text(response_json: dict[str, Any]) -> str:
    outputs = response_json.get("output", [])
    text_chunks: list[str] = []
    for output in outputs:
        if output.get("type") != "message":
            continue
        for item in output.get("content", []):
            if item.get("type") in {"output_text", "text"}:
                text_chunks.append(item.get("text", ""))
    text = "\n".join(chunk for chunk in text_chunks if chunk).strip()
    if not text and "output_text" in response_json:
        text = str(response_json["output_text"]).strip()
    if not text:
        raise RuntimeError(f"Could not extract text from response: {response_json}")
    return text


def _extract_anthropic_text(response_json: dict[str, Any]) -> str:
    content = response_json.get("content", [])
    text_chunks = [item.get("text", "") for item in content if item.get("type") == "text"]
    text = "\n".join(chunk for chunk in text_chunks if chunk).strip()
    if not text:
        raise RuntimeError(f"Could not extract text from Anthropic response: {response_json}")
    return text


def call_provider(
    provider: str,
    model: str,
    api_key: str,
    system_prompt: str,
    user_prompt: str,
    *,
    timeout_seconds: int = DEFAULT_TIMEOUT_SECONDS,
    max_output_tokens: int = DEFAULT_MAX_OUTPUT_TOKENS,
    response_format: dict[str, Any] | None = None,
    plugins: list[dict[str, Any]] | None = None,
) -> tuple[str, dict[str, Any]]:
    if provider not in PROVIDER_CATALOG:
        raise KeyError(f"Unsupported provider: {provider}")
    if not api_key:
        raise ValueError(f"Missing API key for provider: {provider}")

    config = PROVIDER_CATALOG[provider]
    protocol = config["protocol"]
    effective_timeout_seconds = timeout_seconds
    retry_count = max(1, DEFAULT_PROVIDER_RETRY_COUNT)

    if provider == "openrouter":
        effective_timeout_seconds = max(timeout_seconds, OPENROUTER_TIMEOUT_SECONDS)
        retry_count = max(retry_count, 3)

    if protocol == "openai_responses":
        payload = {
            "model": model,
            "temperature": DEFAULT_TEMPERATURE,
            "input": [
                {"role": "system", "content": [{"type": "input_text", "text": system_prompt}]},
                {"role": "user", "content": [{"type": "input_text", "text": user_prompt}]},
            ],
            "max_output_tokens": max_output_tokens,
            "text": {"format": {"type": "text"}},
        }
        headers = {
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
        }
        extractor = _extract_openai_responses_text
    elif protocol == "openai_chat_completions":
        payload = _openai_compatible_payload(model, system_prompt, user_prompt)
        payload["max_tokens"] = max_output_tokens
        if response_format:
            payload["response_format"] = response_format
        if plugins:
            payload["plugins"] = plugins
        headers = {
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
        }
        if provider == "openrouter":
            headers["HTTP-Referer"] = "https://github.com/RicardoXuu/GPD_Add"
            headers["X-Title"] = "GPD Program Browser"
        extractor = _extract_openai_chat_text
    elif protocol == "anthropic_messages":
        payload = {
            "model": model,
            "system": system_prompt,
            "max_tokens": max_output_tokens,
            "temperature": DEFAULT_TEMPERATURE,
            "messages": [{"role": "user", "content": user_prompt}],
        }
        headers = {
            "x-api-key": api_key,
            "anthropic-version": "2023-06-01",
            "content-type": "application/json",
        }
        extractor = _extract_anthropic_text
    else:
        raise ValueError(f"Unsupported provider protocol: {protocol}")

    request = urllib.request.Request(
        url=config["endpoint"],
        data=json.dumps(payload).encode("utf-8"),
        headers=headers,
        method="POST",
    )

    last_error: Exception | None = None
    for attempt in range(1, retry_count + 1):
        try:
            with urllib.request.urlopen(request, timeout=effective_timeout_seconds) as response:
                response_json = json.loads(response.read().decode("utf-8"))
            return extractor(response_json), response_json
        except urllib.error.HTTPError as error:
            body = error.read().decode("utf-8", errors="replace")
            if attempt < retry_count and error.code in {408, 429, 500, 502, 503, 504}:
                last_error = RuntimeError(
                    f"{provider} API error {error.code} on attempt {attempt}/{retry_count}: {body}"
                )
                continue
            raise RuntimeError(f"{provider} API error {error.code}: {body}") from error
        except (TimeoutError, socket.timeout) as error:
            last_error = error
            if attempt < retry_count:
                continue
            raise RuntimeError(
                f"{provider} request timed out after {effective_timeout_seconds}s "
                f"and {retry_count} attempt(s)."
            ) from error
        except urllib.error.URLError as error:
            last_error = error
            if attempt < retry_count:
                continue
            raise RuntimeError(f"{provider} network error: {error}") from error

    raise RuntimeError(f"{provider} request failed after {retry_count} attempt(s): {last_error}")


def parse_json_response(response_text: str) -> dict[str, Any]:
    text = str(response_text or "").strip()
    if not text:
        raise RuntimeError("Provider returned empty text for a JSON stage.")

    text = re.sub(r"^```(?:json)?\s*", "", text, flags=re.IGNORECASE)
    text = re.sub(r"\s*```$", "", text)

    try:
        parsed = json.loads(text)
        if isinstance(parsed, dict):
            return parsed
    except json.JSONDecodeError:
        pass

    start = text.find("{")
    end = text.rfind("}")
    if start >= 0 and end > start:
        candidate = text[start:end + 1]
        try:
            parsed = json.loads(candidate)
            if isinstance(parsed, dict):
                return parsed
        except json.JSONDecodeError as error:
            raise RuntimeError(f"Could not parse JSON stage output: {error}: {text[:400]}") from error

    raise RuntimeError(f"Could not locate a valid JSON object in stage output: {text[:400]}")


def json_stage_request_options(provider: str) -> dict[str, Any]:
    if provider != "openrouter":
        return {}
    return {
        "response_format": {"type": "json_object"},
        "plugins": [{"id": "response-healing"}],
    }


def build_json_repair_system_prompt() -> str:
    return (
        "You repair malformed JSON produced by another model. "
        "Return valid JSON only. Do not wrap the result in markdown fences. "
        "Preserve the original meaning and keys as much as possible. "
        "If a field is obviously truncated or incomplete, keep the parsable part and close the structure safely."
    )


def build_json_repair_prompt(stage_name: str, raw_response_text: str, parse_error: str) -> str:
    return (
        f"Repair the following malformed JSON for the `{stage_name}` stage.\n\n"
        "Requirements:\n"
        "1. Return one valid JSON object only.\n"
        "2. Preserve existing keys and values whenever possible.\n"
        "3. If any field is cut off, keep the parsable part and finish the object cleanly.\n"
        "4. Do not add markdown fences or commentary.\n\n"
        f"Parse error:\n{parse_error}\n\n"
        f"Malformed JSON:\n{raw_response_text}"
    )


def normalize_program_mode(value: object) -> str:
    text = clean_text(value).lower()
    if not text:
        return "mixed"
    return PROGRAM_MODES.get(text, "mixed")


def normalize_confidence(value: object) -> str:
    text = clean_text(value).lower()
    if text.startswith("h"):
        return "High"
    if text.startswith("m"):
        return "Medium"
    return "Low"


def clamp_int(value: object, minimum: int, maximum: int) -> int:
    try:
        numeric = int(float(value))
    except (TypeError, ValueError):
        numeric = minimum
    return max(minimum, min(maximum, numeric))


def sanitize_string_list(value: object, *, limit: int = 6) -> list[str]:
    if not isinstance(value, list):
        return []
    output: list[str] = []
    for item in value:
        text = clean_text(item)
        if text and text not in output:
            output.append(text)
        if len(output) >= limit:
            break
    return output


def sanitize_gene_items(
    value: object,
    gene_map: dict[str, dict[str, Any]],
    *,
    limit: int = 8,
    with_reason: bool = False,
) -> list[dict[str, Any]]:
    if not isinstance(value, list):
        return []
    output: list[dict[str, Any]] = []
    seen: set[str] = set()
    for item in value:
        if isinstance(item, dict):
            symbol = clean_text(item.get("symbol", ""))
            reason = clean_text(item.get("reason", ""))
        else:
            symbol = clean_text(item)
            reason = ""
        if not symbol:
            continue
        gene_ref = gene_map.get(symbol.upper())
        if not gene_ref:
            continue
        canonical_symbol = gene_ref["symbol"]
        if canonical_symbol in seen:
            continue
        record = {
            "symbol": canonical_symbol,
            "rank": int(gene_ref["rank"]),
            "frequency": int(gene_ref["sample_num"]),
            "degree": int(gene_ref["degree"]),
        }
        if with_reason and reason:
            record["reason"] = reason
        output.append(record)
        seen.add(canonical_symbol)
        if len(output) >= limit:
            break
    return output


def sanitize_mode_candidates(value: object) -> list[dict[str, str]]:
    if not isinstance(value, list):
        return []
    output: list[dict[str, str]] = []
    for item in value[:4]:
        if not isinstance(item, dict):
            continue
        reason = clean_text(item.get("reason", ""))
        output.append(
            {
                "mode": normalize_program_mode(item.get("mode", "")),
                "confidence": normalize_confidence(item.get("confidence", "")),
                "reason": reason,
            }
        )
    return output


def sanitize_evidence_stage(raw_stage: dict[str, Any], gene_map: dict[str, dict[str, Any]]) -> dict[str, Any]:
    return {
        "program_mode_candidates": sanitize_mode_candidates(raw_stage.get("program_mode_candidates", [])),
        "identity_markers": sanitize_gene_items(raw_stage.get("identity_markers", []), gene_map, with_reason=True),
        "process_markers": sanitize_gene_items(raw_stage.get("process_markers", []), gene_map, with_reason=True),
        "state_markers": sanitize_gene_items(raw_stage.get("state_markers", []), gene_map, with_reason=True),
        "developmental_markers": sanitize_gene_items(raw_stage.get("developmental_markers", []), gene_map, with_reason=True),
        "generic_or_housekeeping": sanitize_gene_items(raw_stage.get("generic_or_housekeeping", []), gene_map, with_reason=True),
        "context_summary": clean_text(raw_stage.get("context_summary", "")),
        "ambiguity_notes": sanitize_string_list(raw_stage.get("ambiguity_notes", []), limit=6),
    }


def sanitize_interpretation_items(value: object, gene_map: dict[str, dict[str, Any]]) -> list[dict[str, Any]]:
    if not isinstance(value, list):
        return []
    output: list[dict[str, Any]] = []
    for index, item in enumerate(value[:3], start=1):
        if not isinstance(item, dict):
            continue
        output.append(
            {
                "rank": clamp_int(item.get("rank", index), 1, 3),
                "title": clean_text(item.get("title", "")) or f"Interpretation {index}",
                "program_mode": normalize_program_mode(item.get("program_mode", "")),
                "confidence": normalize_confidence(item.get("confidence", "")),
                "summary": clean_text(item.get("summary", "")),
                "supporting_genes": sanitize_gene_items(item.get("supporting_genes", []), gene_map),
                "supporting_evidence": sanitize_string_list(item.get("supporting_evidence", []), limit=5),
                "counter_evidence": sanitize_string_list(item.get("counter_evidence", []), limit=4),
                "cell_type_or_state_implications": sanitize_string_list(
                    item.get("cell_type_or_state_implications", []),
                    limit=4,
                ),
                "potential_uses": sanitize_string_list(item.get("potential_uses", []), limit=4),
            }
        )
    return sorted(output, key=lambda item: item["rank"])


def sanitize_hypothesis_stage(raw_stage: dict[str, Any], gene_map: dict[str, dict[str, Any]]) -> dict[str, Any]:
    possible = sanitize_interpretation_items(raw_stage.get("possible_interpretations", []), gene_map)
    provisional = clean_text(raw_stage.get("provisional_best_interpretation", ""))
    return {
        "possible_interpretations": possible,
        "provisional_best_interpretation": provisional or (possible[0]["title"] if possible else ""),
    }


def sanitize_validation_stage(raw_stage: dict[str, Any]) -> dict[str, Any]:
    return {
        "supported_points": sanitize_string_list(raw_stage.get("supported_points", []), limit=6),
        "overreach_risks": sanitize_string_list(raw_stage.get("overreach_risks", []), limit=6),
        "missing_evidence": sanitize_string_list(raw_stage.get("missing_evidence", []), limit=5),
        "ambiguity_notes": sanitize_string_list(raw_stage.get("ambiguity_notes", []), limit=6),
        "revision_needed": bool(raw_stage.get("revision_needed", False)),
        "revision_focus": sanitize_string_list(raw_stage.get("revision_focus", []), limit=5),
    }


def sanitize_report_stage(
    raw_stage: dict[str, Any],
    gene_map: dict[str, dict[str, Any]],
    *,
    evidence_stage: dict[str, Any],
    validation_stage: dict[str, Any],
) -> dict[str, Any]:
    summary_raw = raw_stage.get("summary", {}) if isinstance(raw_stage.get("summary", {}), dict) else {}
    evidence_groups_raw = raw_stage.get("evidence_groups", [])
    validation_raw = raw_stage.get("validation_notes", {}) if isinstance(raw_stage.get("validation_notes", {}), dict) else {}

    evidence_groups: list[dict[str, Any]] = []
    if isinstance(evidence_groups_raw, list):
        for item in evidence_groups_raw[:5]:
            if not isinstance(item, dict):
                continue
            evidence_groups.append(
                {
                    "label": clean_text(item.get("label", "")) or "Evidence group",
                    "summary": clean_text(item.get("summary", "")),
                    "genes": sanitize_gene_items(item.get("genes", []), gene_map),
                }
            )
    if not evidence_groups:
        for key, label in EVIDENCE_GROUP_ORDER:
            genes = evidence_stage.get(key, [])
            if not genes:
                continue
            evidence_groups.append(
                {
                    "label": label,
                    "summary": "",
                    "genes": sanitize_gene_items(genes, gene_map),
                }
            )

    supported_points = sanitize_string_list(
        validation_raw.get("supported_points", validation_stage.get("supported_points", [])),
        limit=6,
    )
    overreach_risks = sanitize_string_list(
        validation_raw.get("overreach_risks", validation_stage.get("overreach_risks", [])),
        limit=6,
    )
    ambiguity_notes = sanitize_string_list(
        validation_raw.get("ambiguity_notes", validation_stage.get("ambiguity_notes", [])),
        limit=6,
    )

    return {
        "summary": {
            "verdict_title": clean_text(summary_raw.get("verdict_title", "")) or "Program interpretation",
            "verdict": clean_text(summary_raw.get("verdict", "")),
            "program_mode": normalize_program_mode(summary_raw.get("program_mode", "")),
            "confidence_level": normalize_confidence(summary_raw.get("confidence_level", "")),
            "dominant_implication": clean_text(summary_raw.get("dominant_implication", "")),
        },
        "possible_interpretations": sanitize_interpretation_items(
            raw_stage.get("possible_interpretations", []),
            gene_map,
        ),
        "cell_type_state_implications": sanitize_string_list(
            raw_stage.get("cell_type_state_implications", []),
            limit=6,
        ),
        "evidence_groups": evidence_groups,
        "validation_notes": {
            "supported_points": supported_points,
            "overreach_risks": overreach_risks,
            "ambiguity_notes": ambiguity_notes,
            "review_recommendation": clean_text(validation_raw.get("review_recommendation", "")),
        },
        "potential_applications": sanitize_string_list(
            raw_stage.get("potential_applications", []),
            limit=6,
        ),
    }


def build_gene_markdown(gene: dict[str, Any]) -> str:
    return (
        f"**{gene['symbol']} "
        f"(frequency={int(gene['frequency'])}, degree={int(gene['degree'])}, rank={int(gene['rank'])})**"
    )


def build_annotation_markdown(program_id: str, structured: dict[str, Any]) -> str:
    lines = [
        f"Program - {program_id}",
        "Possible biological functions, cell types, or states with genes and evidences",
    ]

    for index, item in enumerate(structured.get("possible_interpretations", []), start=1):
        gene_text = ", ".join(build_gene_markdown(gene) for gene in item.get("supporting_genes", [])[:5])
        summary = clean_text(item.get("summary", ""))
        support_bits = sanitize_string_list(item.get("supporting_evidence", []), limit=2)
        counter_bits = sanitize_string_list(item.get("counter_evidence", []), limit=1)
        parts = [summary] if summary else []
        if gene_text:
            parts.append(f"Key genes: {gene_text}.")
        if support_bits:
            parts.append(f"Evidence: {' '.join(support_bits)}")
        if counter_bits:
            parts.append(f"Contrast: {' '.join(counter_bits)}")
        lines.append(f"    {index}. {' '.join(part for part in parts if part).strip()}")

    lines.append("")
    lines.append("Cell type / state implications and contrast")
    implications = structured.get("cell_type_state_implications", [])
    if implications:
        for index, text in enumerate(implications, start=1):
            lines.append(f"    {index}. {clean_text(text)}")
    else:
        lines.append("    1. No stronger cell type or state implication was supported beyond the broader program verdict.")

    summary = structured.get("summary", {})
    lines.extend(
        [
            "",
            "Final Verdict",
            f"    Confidence level: {summary.get('confidence_level', 'Low')}",
            f"    Program mode: {summary.get('program_mode', 'mixed')}",
            f"    {clean_text(summary.get('verdict', ''))}",
        ]
    )

    applications = structured.get("potential_applications", [])
    if applications:
        lines.extend(["", "Potential applications"])
        for index, text in enumerate(applications, start=1):
            lines.append(f"    {index}. {clean_text(text)}")

    return "\n".join(line for line in lines if line is not None).strip()


def run_json_stage(
    stage_name: str,
    *,
    provider: str,
    model: str,
    api_key: str,
    system_prompt: str,
    user_prompt: str,
    max_output_tokens: int,
) -> tuple[dict[str, Any], str]:
    request_options = json_stage_request_options(provider)
    response_text, _ = call_provider(
        provider=provider,
        model=model,
        api_key=api_key,
        system_prompt=system_prompt,
        user_prompt=user_prompt,
        max_output_tokens=max_output_tokens,
        **request_options,
    )
    try:
        return parse_json_response(response_text), response_text
    except RuntimeError as parse_error:
        relaxed_response_text = ""
        relaxed_parse_error: RuntimeError | None = None

        if provider == "openrouter" and request_options:
            relaxed_response_text, _ = call_provider(
                provider=provider,
                model=model,
                api_key=api_key,
                system_prompt=system_prompt,
                user_prompt=user_prompt,
                max_output_tokens=max_output_tokens,
            )
            try:
                return parse_json_response(relaxed_response_text), relaxed_response_text
            except RuntimeError as fallback_error:
                relaxed_parse_error = fallback_error

        repair_source_text = relaxed_response_text or response_text
        repair_source_error = relaxed_parse_error or parse_error
        repair_text, _ = call_provider(
            provider=provider,
            model=model,
            api_key=api_key,
            system_prompt=build_json_repair_system_prompt(),
            user_prompt=build_json_repair_prompt(stage_name, repair_source_text, str(repair_source_error)),
            max_output_tokens=max(1400, min(max_output_tokens + 600, 3200)),
            **({} if provider == "openrouter" else request_options),
        )
        try:
            return parse_json_response(repair_text), repair_text
        except RuntimeError as repair_error:
            raise RuntimeError(
                f"Stage `{stage_name}` returned malformed JSON and the automatic repair retry also failed. "
                f"Original parse error: {repair_source_error}. Repair parse error: {repair_error}."
            ) from repair_error


def annotate_program(
    program_id: str,
    provider: str,
    model: str,
    api_key: str,
) -> dict[str, Any]:
    context = build_program_context(program_id)
    gene_map = build_gene_reference_map(context)
    system_prompt = build_base_system_prompt()

    evidence_raw, _ = run_json_stage(
        "evidence",
        provider=provider,
        model=model,
        api_key=api_key,
        system_prompt=system_prompt,
        user_prompt=build_evidence_stage_prompt(context),
        max_output_tokens=2200,
    )
    evidence_stage = sanitize_evidence_stage(evidence_raw, gene_map)

    hypotheses_raw, _ = run_json_stage(
        "hypotheses",
        provider=provider,
        model=model,
        api_key=api_key,
        system_prompt=system_prompt,
        user_prompt=build_hypothesis_stage_prompt(context, evidence_stage),
        max_output_tokens=2400,
    )
    hypothesis_stage = sanitize_hypothesis_stage(hypotheses_raw, gene_map)

    validation_raw, _ = run_json_stage(
        "validation",
        provider=provider,
        model=model,
        api_key=api_key,
        system_prompt=system_prompt,
        user_prompt=build_validation_stage_prompt(context, evidence_stage, hypothesis_stage),
        max_output_tokens=1800,
    )
    validation_stage = sanitize_validation_stage(validation_raw)

    refinement_stage = None
    if validation_stage["revision_needed"]:
        refinement_raw, _ = run_json_stage(
            "refinement",
            provider=provider,
            model=model,
            api_key=api_key,
            system_prompt=system_prompt,
            user_prompt=build_hypothesis_stage_prompt(
                context,
                evidence_stage,
                revision_focus=validation_stage["revision_focus"],
            ),
            max_output_tokens=2400,
        )
        refinement_stage = sanitize_hypothesis_stage(refinement_raw, gene_map)

    final_hypotheses = refinement_stage or hypothesis_stage

    report_raw, _ = run_json_stage(
        "report",
        provider=provider,
        model=model,
        api_key=api_key,
        system_prompt=system_prompt,
        user_prompt=build_report_stage_prompt(context, evidence_stage, final_hypotheses, validation_stage),
        max_output_tokens=2600,
    )
    structured = sanitize_report_stage(
        report_raw,
        gene_map,
        evidence_stage=evidence_stage,
        validation_stage=validation_stage,
    )
    if not structured["possible_interpretations"]:
        structured["possible_interpretations"] = final_hypotheses.get("possible_interpretations", [])
    if not structured["cell_type_state_implications"]:
        first_interpretation = structured["possible_interpretations"][0] if structured["possible_interpretations"] else None
        if first_interpretation:
            structured["cell_type_state_implications"] = first_interpretation.get(
                "cell_type_or_state_implications",
                [],
            )

    markdown = build_annotation_markdown(context["program_id"], structured)

    pipeline_trace = {
        "schema_version": ANNOTATION_PIPELINE_VERSION,
        "validator_requested_revision": bool(validation_stage["revision_needed"]),
        "stages": [
            {"name": "evidence", "status": "completed"},
            {"name": "hypotheses", "status": "completed"},
            {"name": "validation", "status": "completed"},
            {"name": "refinement", "status": "completed" if refinement_stage else "skipped"},
            {"name": "report", "status": "completed"},
        ],
    }

    return {
        "program_id": context["program_id"],
        "provider": provider,
        "provider_label": PROVIDER_CATALOG[provider]["label"],
        "model": model,
        "generated_at": datetime.now().strftime("%Y-%m-%d %H:%M"),
        "confidence_level": structured["summary"]["confidence_level"],
        "program_mode": structured["summary"]["program_mode"],
        "prompt_context": {
            "annotation": context["annotation"],
            "category": context["category"],
            "cell_type_group": context["cell_type_group"],
            "module_count": context["module_count"],
            "network_count": context["network_count"],
            "program_size": context["program_size"],
            "tissue_distribution": context["tissue_distribution"],
            "genes": context["genes"],
            "hub_genes": context["hub_genes"],
            "module_contexts": context["module_contexts"],
        },
        "pipeline_trace": pipeline_trace,
        "stage_outputs": {
            "evidence": evidence_stage,
            "hypotheses": hypothesis_stage,
            "validation": validation_stage,
            "refinement": refinement_stage,
            "report": structured,
        },
        "structured": structured,
        "markdown": markdown,
    }


def resolve_api_key(provider: str, api_key: str | None = None) -> str:
    if api_key:
        return api_key
    config = PROVIDER_CATALOG.get(provider, {})
    env_name = config.get("api_key_env", "")
    return os.environ.get(env_name, "")


def write_provider_catalog() -> None:
    ensure_annotation_dirs()
    PROVIDER_CATALOG_PATH.write_text(
        json.dumps(
            {
                "schema_version": ANNOTATION_SCHEMA_VERSION,
                "generated_at": datetime.now().strftime("%Y-%m-%d %H:%M"),
                "providers": PROVIDER_CATALOG,
            },
            ensure_ascii=False,
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )
    _mirror_to_legacy(PROVIDER_CATALOG_PATH, LEGACY_PROVIDER_CATALOG_PATH)
