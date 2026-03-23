#!/usr/bin/env python3
# Shared helpers for the Add_26 Fig_6 program browser annotation workflow.

from __future__ import annotations

import json
import os
import re
import urllib.error
import urllib.request
from datetime import datetime
from pathlib import Path
from typing import Any

import pandas as pd


ROOT = Path(__file__).resolve().parents[3]
BROWSER_DB_DIR = ROOT / "data" / "Add_26" / "Fig_6" / "browser_db"
CATALOG_DIR = BROWSER_DB_DIR / "catalog"
ANNOTATION_DIR = BROWSER_DB_DIR / "annotations"
PROGRAM_CATALOG_PATH = CATALOG_DIR / "program_catalog.tsv"
PROGRAM_GENE_WEIGHTS_PATH = CATALOG_DIR / "program_gene_weights.tsv"
PROGRAM_ANNOTATIONS_PATH = ANNOTATION_DIR / "program_annotations.json"
PROVIDER_CATALOG_PATH = ANNOTATION_DIR / "provider_catalog.json"

ANNOTATION_SCHEMA_VERSION = "2026-03-23"
DEFAULT_TIMEOUT_SECONDS = 240
DEFAULT_TEMPERATURE = 0.2
DEFAULT_MAX_OUTPUT_TOKENS = 1800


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
    ANNOTATION_DIR.mkdir(parents=True, exist_ok=True)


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
        weights[column] = pd.to_numeric(weights[column], errors="coerce").fillna(0)
    for column in ("sample_weight_norm", "degree_weight_norm", "combined_weight"):
        weights[column] = pd.to_numeric(weights[column], errors="coerce").fillna(0.0)
    return weights


def load_annotation_store() -> dict[str, Any]:
    ensure_annotation_dirs()
    if not PROGRAM_ANNOTATIONS_PATH.exists():
        return {
            "schema_version": ANNOTATION_SCHEMA_VERSION,
            "generated_at": "",
            "records": [],
        }
    return json.loads(PROGRAM_ANNOTATIONS_PATH.read_text(encoding="utf-8"))


def write_annotation_store(store: dict[str, Any]) -> None:
    ensure_annotation_dirs()
    PROGRAM_ANNOTATIONS_PATH.write_text(
        json.dumps(store, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )


def upsert_annotation_record(store: dict[str, Any], record: dict[str, Any]) -> dict[str, Any]:
    records = [item for item in store.get("records", []) if item.get("program_id") != record.get("program_id")]
    records.append(record)
    records.sort(key=lambda item: item.get("program_id", ""))
    store["schema_version"] = ANNOTATION_SCHEMA_VERSION
    store["generated_at"] = datetime.now().strftime("%Y-%m-%d %H:%M")
    store["records"] = records
    return store


def build_program_context(program_id: str, top_gene_limit: int = 40) -> dict[str, Any]:
    canonical_id = canonical_program_id(program_id)
    catalog = load_program_catalog()
    weights = load_program_gene_weights()

    program_row = catalog.loc[catalog["program_id"] == canonical_id, :]
    if program_row.empty:
        raise KeyError(f"Program {canonical_id} not found in {PROGRAM_CATALOG_PATH}")
    row = program_row.iloc[0]

    gene_rows = (
        weights.loc[weights["program_id"] == canonical_id, :]
        .sort_values(["rank", "sample_num", "degree", "symbol"], ascending=[True, False, False, True])
        .head(top_gene_limit)
    )
    gene_records = [
        {
            "symbol": str(item.symbol),
            "rank": int(item.rank),
            "sample_num": int(item.sample_num),
            "degree": int(item.degree),
            "sample_weight_norm": round(float(item.sample_weight_norm), 4),
            "degree_weight_norm": round(float(item.degree_weight_norm), 4),
            "combined_weight": round(float(item.combined_weight), 4),
        }
        for item in gene_rows.itertuples(index=False)
    ]

    tissues = []
    for token in clean_text(row.get("tissue_distribution_str", "")).split(";"):
        token = clean_text(token)
        if token:
            tissues.append(token)

    return {
        "program_id": canonical_id,
        "annotation": clean_text(row.get("annotation", "")),
        "category": clean_text(row.get("category", "")),
        "cell_type_group": clean_text(row.get("cell_type_group", "")),
        "note": clean_text(row.get("note", "")),
        "module_count": int(row.get("module_count", 0)),
        "network_count": int(row.get("network_count", 0)),
        "program_size": int(row.get("program_size", 0)),
        "genes": gene_records,
        "tissue_distribution": tissues,
    }


def build_prompt(context: dict[str, Any]) -> tuple[str, str]:
    gene_lines = []
    for gene in context["genes"]:
        gene_lines.append(
            "- {symbol}: normalized_frequency={sample_weight_norm:.3f}, "
            "normalized_degree={degree_weight_norm:.3f}, combined_weight={combined_weight:.3f}, "
            "sample_num={sample_num}, degree={degree}, rank={rank}".format(**gene)
        )

    tissue_text = ", ".join(context["tissue_distribution"][:10]) or "No tissue distribution summary available."

    system_prompt = (
        "You are an expert computational biologist and single-cell transcriptomics annotator. "
        "Interpret human gene programs conservatively, distinguish pathway evidence from cell-state evidence, "
        "and do not overclaim beyond the provided weighted gene set and tissue context."
    )

    user_prompt = f"""
For the following human gene program, each gene is provided with a normalized occurrence frequency and a normalized connectivity score derived from the human GPD resource.

Interpretation rules:
1. Prioritize higher normalized occurrence frequency when deciding the dominant biology.
2. Use normalized connectivity and rank as secondary support.
3. Consider multiple plausible pathways or cell types, then contrast them before the final conclusion.
4. Treat the existing annotation, category, and tissue distribution as weak priors rather than unquestionable truth.
5. The output must mention genes with weights, and gene references should be written in bold using this style: **GENE (freq=0.95, degree=0.82)**.
6. Focus on human biology, not mouse biology.
7. If evidence is mixed, say so explicitly.

Output format:
Program - {context["program_id"]}
Possible pathways or cell types with genes and evidences
    1. ...
    2. ...
    3. ...

Cell type implications and contrast
    1. ...
    2. ...
    3. ...

Final Verdict
    Confidence level: Low / Medium / High
    ...

Program metadata:
- Program: {context["program_id"]}
- Existing annotation: {context["annotation"] or "None"}
- Existing category: {context["category"] or "None"}
- Broad cell group: {context["cell_type_group"] or "None"}
- Modules linked: {context["module_count"]}
- Networks linked: {context["network_count"]}
- Program size: {context["program_size"]}
- Tissue distribution: {tissue_text}

Weighted genes:
{os.linesep.join(gene_lines)}
""".strip()

    return system_prompt, user_prompt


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
    message = choices[0].get("message", {})
    content = message.get("content", "")
    if isinstance(content, list):
        text_chunks = []
        for item in content:
            if isinstance(item, dict) and item.get("type") in {"text", "output_text"}:
                text_chunks.append(item.get("text", ""))
        content = "\n".join(chunk for chunk in text_chunks if chunk)
    return str(content).strip()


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
) -> tuple[str, dict[str, Any]]:
    if provider not in PROVIDER_CATALOG:
        raise KeyError(f"Unsupported provider: {provider}")
    if not api_key:
        raise ValueError(f"Missing API key for provider: {provider}")

    config = PROVIDER_CATALOG[provider]
    protocol = config["protocol"]

    if protocol == "openai_responses":
        payload = {
            "model": model,
            "input": [
                {"role": "system", "content": [{"type": "input_text", "text": system_prompt}]},
                {"role": "user", "content": [{"type": "input_text", "text": user_prompt}]},
            ],
            "max_output_tokens": DEFAULT_MAX_OUTPUT_TOKENS,
            "text": {"format": {"type": "text"}},
        }
        headers = {
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
        }
        extractor = _extract_openai_responses_text
    elif protocol == "openai_chat_completions":
        payload = _openai_compatible_payload(model, system_prompt, user_prompt)
        payload["max_tokens"] = DEFAULT_MAX_OUTPUT_TOKENS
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
            "max_tokens": DEFAULT_MAX_OUTPUT_TOKENS,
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

    try:
        with urllib.request.urlopen(request, timeout=timeout_seconds) as response:
            response_json = json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as error:
        body = error.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"{provider} API error {error.code}: {body}") from error
    except urllib.error.URLError as error:
        raise RuntimeError(f"{provider} network error: {error}") from error

    return extractor(response_json), response_json


def annotate_program(
    program_id: str,
    provider: str,
    model: str,
    api_key: str,
) -> dict[str, Any]:
    context = build_program_context(program_id)
    system_prompt, user_prompt = build_prompt(context)
    response_text, raw_response = call_provider(
        provider=provider,
        model=model,
        api_key=api_key,
        system_prompt=system_prompt,
        user_prompt=user_prompt,
    )

    confidence_match = re.search(
        r"Confidence level:\s*(Low|Medium|High)",
        response_text,
        flags=re.IGNORECASE,
    )

    return {
        "program_id": context["program_id"],
        "provider": provider,
        "provider_label": PROVIDER_CATALOG[provider]["label"],
        "model": model,
        "generated_at": datetime.now().strftime("%Y-%m-%d %H:%M"),
        "confidence_level": confidence_match.group(1).title() if confidence_match else "",
        "prompt_context": {
            "annotation": context["annotation"],
            "category": context["category"],
            "cell_type_group": context["cell_type_group"],
            "module_count": context["module_count"],
            "network_count": context["network_count"],
            "program_size": context["program_size"],
            "tissue_distribution": context["tissue_distribution"],
            "genes": context["genes"],
        },
        "markdown": response_text,
        "raw_response": raw_response,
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
