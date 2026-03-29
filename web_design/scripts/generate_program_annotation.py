#!/usr/bin/env python3
# Environment:
# - Run from repository root: `Fig_Plot`
# - Python >= 3.10
# - Packages: pandas
# Inputs:
# - `web_design/data/reference/browser/catalog/*.tsv`
# - provider API key from CLI or environment
# Outputs:
# - `web_design/data/reference/browser/annotations/program_annotations.json`

from __future__ import annotations

import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Generate or refresh a stored annotation for one web_design browser program."
    )
    parser.add_argument(
        "--provider",
        required=True,
        choices=["openai", "deepseek", "anthropic", "gemini", "openrouter"],
        help="Provider key.",
    )
    parser.add_argument("--model", required=True, help="Model identifier for the chosen provider.")
    parser.add_argument(
        "--program",
        required=True,
        help="One program ID such as M0001 or 1. Missing leading zeros are accepted.",
    )
    parser.add_argument(
        "--api-key",
        default="",
        help="Explicit API key. If omitted, the provider-specific environment variable is used.",
    )
    return parser.parse_args()


def main() -> None:
    args = parse_args()

    from web_design.backend.app.services.annotation import (
        annotate_program,
        canonical_program_id,
        load_annotation_store,
        resolve_api_key,
        upsert_annotation_record,
        write_annotation_store,
    )

    program_id = canonical_program_id(args.program)
    api_key = resolve_api_key(args.provider, args.api_key)
    if not api_key:
        raise SystemExit(f"Missing API key for provider `{args.provider}`.")

    print(f"[annotate] {program_id} via {args.provider}:{args.model}")
    record = annotate_program(
        program_id=program_id,
        provider=args.provider,
        model=args.model,
        api_key=api_key,
    )

    store = load_annotation_store()
    upsert_annotation_record(store, record)
    write_annotation_store(store)

    print(
        "[saved] "
        f"{program_id} "
        f"confidence={record.get('confidence_level') or 'NA'} "
        f"mode={record.get('program_mode') or 'NA'}"
    )


if __name__ == "__main__":
    main()
