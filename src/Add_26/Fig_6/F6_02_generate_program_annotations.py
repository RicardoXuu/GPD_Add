#!/usr/bin/env python3
# Environment:
# - Run from repository root: `Fig_Plot`
# - Python >= 3.10
# - Packages: pandas
# Inputs:
# - `data/Add_26/Fig_6/browser_db/catalog/program_catalog.tsv`
# - `data/Add_26/Fig_6/browser_db/catalog/program_gene_weights.tsv`
# - provider API key from CLI or environment
# Outputs:
# - `data/Add_26/Fig_6/browser_db/annotations/program_annotations.json`

from __future__ import annotations

import argparse
from typing import Iterable

from f6_annotation_common import (
    annotate_program,
    canonical_program_id,
    load_annotation_store,
    resolve_api_key,
    upsert_annotation_record,
    write_annotation_store,
)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Generate stored program annotations for the Add_26 Fig_6 program browser."
    )
    parser.add_argument(
        "--provider",
        required=True,
        choices=["openai", "deepseek", "anthropic", "gemini", "openrouter"],
        help="Provider key.",
    )
    parser.add_argument("--model", required=True, help="Model identifier for the chosen provider.")
    parser.add_argument(
        "--programs",
        nargs="*",
        default=[],
        help="Explicit program IDs such as M0001 M0002. Missing leading zeros are accepted.",
    )
    parser.add_argument(
        "--program-range",
        nargs=2,
        type=int,
        metavar=("START", "END"),
        help="Inclusive numeric program range, for example `--program-range 1 100`.",
    )
    parser.add_argument(
        "--api-key",
        default="",
        help="Explicit API key. If omitted, the provider-specific environment variable is used.",
    )
    parser.add_argument(
        "--skip-existing",
        action="store_true",
        help="Do not regenerate annotations that already exist in the store.",
    )
    return parser.parse_args()


def expand_programs(programs: list[str], program_range: tuple[int, int] | None) -> list[str]:
    requested: list[str] = []

    if programs:
        requested.extend(canonical_program_id(item) for item in programs)

    if program_range:
        start, end = program_range
        if start > end:
            raise ValueError("Program range must satisfy START <= END.")
        requested.extend(f"M{number:04d}" for number in range(start, end + 1))

    if not requested:
        raise ValueError("No programs requested. Use --programs or --program-range.")

    deduplicated = []
    seen = set()
    for program_id in requested:
        if program_id not in seen:
            seen.add(program_id)
            deduplicated.append(program_id)
    return deduplicated


def iterate_programs(program_ids: Iterable[str], *, provider: str, model: str, api_key: str, skip_existing: bool) -> None:
    store = load_annotation_store()
    existing_ids = {
        record.get("program_id")
        for record in store.get("records", [])
        if record.get("program_id")
    }

    for program_id in program_ids:
        if skip_existing and program_id in existing_ids:
            print(f"[skip] {program_id} already exists in the annotation store.")
            continue

        print(f"[annotate] {program_id} via {provider}:{model}")
        record = annotate_program(
            program_id=program_id,
            provider=provider,
            model=model,
            api_key=api_key,
        )
        upsert_annotation_record(store, record)
        write_annotation_store(store)
        print(f"[saved] {program_id} confidence={record.get('confidence_level') or 'NA'}")


def main() -> None:
    args = parse_args()
    program_ids = expand_programs(args.programs, tuple(args.program_range) if args.program_range else None)
    api_key = resolve_api_key(args.provider, args.api_key)
    if not api_key:
        raise SystemExit(f"Missing API key for provider `{args.provider}`.")

    iterate_programs(
        program_ids,
        provider=args.provider,
        model=args.model,
        api_key=api_key,
        skip_existing=args.skip_existing,
    )


if __name__ == "__main__":
    main()
