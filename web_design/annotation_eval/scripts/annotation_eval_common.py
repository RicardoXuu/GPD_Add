#!/usr/bin/env python3
from __future__ import annotations

import json
import re
import sys
from datetime import datetime
from pathlib import Path
from typing import Any


ROOT = Path(__file__).resolve().parents[3]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

EVAL_ROOT = ROOT / "web_design" / "annotation_eval"
EVAL_DATA_DIR = EVAL_ROOT / "data"
EVAL_PAGE_DIR = EVAL_ROOT / "page"
EVAL_RECORD_STORE_PATH = EVAL_DATA_DIR / "annotation_eval_records.json"
EVAL_PAYLOAD_JSON_PATH = EVAL_DATA_DIR / "annotation_eval_payload.json"
EVAL_PAYLOAD_JS_PATH = EVAL_PAGE_DIR / "annotation_eval_payload.js"
PROVIDER_CATALOG_PATH = (
    ROOT / "web_design" / "data" / "reference" / "browser" / "annotations" / "provider_catalog.json"
)

ANNOTATION_EVAL_SCHEMA_VERSION = "2026-03-31"


def ensure_eval_dirs() -> None:
    EVAL_DATA_DIR.mkdir(parents=True, exist_ok=True)
    EVAL_PAGE_DIR.mkdir(parents=True, exist_ok=True)


def empty_eval_store() -> dict[str, Any]:
    return {
        "schema_version": ANNOTATION_EVAL_SCHEMA_VERSION,
        "generated_at": "",
        "records": [],
    }


def canonical_program_id(value: str) -> str:
    match = re.search(r"(\d+)", str(value))
    if not match:
        raise ValueError(f"Invalid program identifier: {value}")
    return f"M{int(match.group(1)):04d}"


def load_provider_catalog() -> dict[str, Any]:
    if not PROVIDER_CATALOG_PATH.exists():
        return {}
    loaded = json.loads(PROVIDER_CATALOG_PATH.read_text(encoding="utf-8"))
    return loaded.get("providers", {})


def sanitize_eval_record(record: dict[str, Any]) -> dict[str, Any]:
    program_id = canonical_program_id(record.get("program_id", ""))
    provider = str(record.get("provider", "")).strip()
    provider_label = str(record.get("provider_label", "")).strip() or load_provider_catalog().get(provider, {}).get("label", provider)
    model = str(record.get("model", "")).strip()
    generated_at = str(record.get("generated_at", "")).strip()
    safe_model = re.sub(r"[^a-zA-Z0-9._-]+", "-", model).strip("-") or "model"
    stamp = re.sub(r"[^0-9]", "", generated_at)[:12] or datetime.now().strftime("%Y%m%d%H%M")
    return {
        "record_id": str(record.get("record_id", "")).strip()
        or f"{program_id}__{provider}__{safe_model}__{stamp}",
        "program_id": program_id,
        "provider": provider,
        "provider_label": provider_label,
        "model": model,
        "generated_at": generated_at,
        "confidence_level": str(record.get("confidence_level", "")).strip(),
        "program_mode": str(record.get("program_mode", "")).strip(),
        "prompt_context": record.get("prompt_context", {}),
        "pipeline_trace": record.get("pipeline_trace", {}),
        "stage_outputs": record.get("stage_outputs", {}),
        "structured": record.get("structured", {}),
        "markdown": str(record.get("markdown", "")).strip(),
    }


def build_eval_record(record: dict[str, Any]) -> dict[str, Any]:
    return sanitize_eval_record(record)


def load_eval_store() -> dict[str, Any]:
    ensure_eval_dirs()
    if not EVAL_RECORD_STORE_PATH.exists():
        return empty_eval_store()
    loaded = json.loads(EVAL_RECORD_STORE_PATH.read_text(encoding="utf-8"))
    loaded["schema_version"] = ANNOTATION_EVAL_SCHEMA_VERSION
    loaded["records"] = [
        sanitize_eval_record(item)
        for item in loaded.get("records", [])
        if isinstance(item, dict)
    ]
    return loaded


def write_eval_store(store: dict[str, Any]) -> None:
    ensure_eval_dirs()
    store["schema_version"] = ANNOTATION_EVAL_SCHEMA_VERSION
    store["records"] = [
        sanitize_eval_record(item)
        for item in store.get("records", [])
        if isinstance(item, dict)
    ]
    EVAL_RECORD_STORE_PATH.write_text(
        json.dumps(store, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )


def upsert_eval_record(store: dict[str, Any], record: dict[str, Any]) -> dict[str, Any]:
    normalized = sanitize_eval_record(record)
    filtered = []
    for item in store.get("records", []):
        if (
            item.get("program_id") == normalized["program_id"]
            and item.get("provider") == normalized["provider"]
            and item.get("model") == normalized["model"]
        ):
            continue
        filtered.append(item)
    filtered.append(normalized)
    filtered.sort(
        key=lambda item: (
            item.get("program_id", ""),
            item.get("provider", ""),
            item.get("model", ""),
            item.get("generated_at", ""),
        )
    )
    store["generated_at"] = datetime.now().strftime("%Y-%m-%d %H:%M")
    store["records"] = filtered
    return store


def parse_program_tokens(raw_value: str) -> list[str]:
    tokens = [token.strip() for token in str(raw_value or "").split(",") if token.strip()]
    if not tokens:
        raise ValueError("At least one program token is required.")

    program_ids: list[str] = []
    seen: set[str] = set()
    for token in tokens:
        if "-" not in token:
            canonical = canonical_program_id(token)
            if canonical not in seen:
                program_ids.append(canonical)
                seen.add(canonical)
            continue

        start_text, end_text = [part.strip() for part in token.split("-", 1)]
        start_id = canonical_program_id(start_text)
        end_id = canonical_program_id(end_text)
        start_num = int(start_id[1:])
        end_num = int(end_id[1:])
        if end_num < start_num:
            raise ValueError(f"Range end precedes start: {token}")
        for numeric in range(start_num, end_num + 1):
            canonical = f"M{numeric:04d}"
            if canonical in seen:
                continue
            program_ids.append(canonical)
            seen.add(canonical)
    return program_ids


def parse_target_tokens(
    *,
    provider: str | None,
    models: str | None,
    targets: str | None,
) -> list[tuple[str, str]]:
    parsed: list[tuple[str, str]] = []
    seen: set[tuple[str, str]] = set()

    if targets:
        for token in [item.strip() for item in targets.split(",") if item.strip()]:
            provider_name, separator, model_name = token.partition(":")
            if not separator or not provider_name.strip() or not model_name.strip():
                raise ValueError(f"Invalid target token: {token}")
            pair = (provider_name.strip(), model_name.strip())
            if pair not in seen:
                parsed.append(pair)
                seen.add(pair)
        return parsed

    provider_name = str(provider or "").strip()
    model_tokens = [item.strip() for item in str(models or "").split(",") if item.strip()]
    if not provider_name or not model_tokens:
        raise ValueError("Provide either --targets or both --provider and --models.")
    for model_name in model_tokens:
        pair = (provider_name, model_name)
        if pair not in seen:
            parsed.append(pair)
            seen.add(pair)
    return parsed
