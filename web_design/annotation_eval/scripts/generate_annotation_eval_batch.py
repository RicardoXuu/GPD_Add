#!/usr/bin/env python3
from __future__ import annotations

import argparse
import sys
import time
from pathlib import Path


ROOT = Path(__file__).resolve().parents[3]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from web_design.annotation_eval.scripts.annotation_eval_common import (  # noqa: E402
    build_eval_record,
    load_eval_store,
    parse_program_tokens,
    parse_target_tokens,
    upsert_eval_record,
    write_eval_store,
)
from web_design.annotation_eval.scripts.export_annotation_eval_page import (  # noqa: E402
    export_annotation_eval_payload,
)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Generate standalone annotation-eval records for multiple programs and models."
    )
    parser.add_argument(
        "--programs",
        required=True,
        help="Comma-separated program IDs or ranges, e.g. M0001,M0003-M0010",
    )
    parser.add_argument(
        "--provider",
        default="",
        help="Provider key when using one provider with multiple models.",
    )
    parser.add_argument(
        "--models",
        default="",
        help="Comma-separated model identifiers for a single provider.",
    )
    parser.add_argument(
        "--targets",
        default="",
        help="Comma-separated provider:model pairs for mixed-provider batches.",
    )
    parser.add_argument(
        "--api-key",
        default="",
        help="Optional explicit API key. Only applies when all targets share one provider.",
    )
    parser.add_argument(
        "--retry-count",
        type=int,
        default=2,
        help="Extra retries after the first failed attempt for one program/model pair.",
    )
    parser.add_argument(
        "--retry-delay-seconds",
        type=float,
        default=6.0,
        help="Sleep interval between retries.",
    )
    parser.add_argument(
        "--fail-fast",
        action="store_true",
        help="Stop the batch immediately after the first permanent failure.",
    )
    parser.add_argument(
        "--skip-export",
        action="store_true",
        help="Do not rebuild the standalone page payload after the batch.",
    )
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    from web_design.backend.app.services.annotation import (
        PROVIDER_CATALOG,
        annotate_program,
        resolve_api_key,
    )

    program_ids = parse_program_tokens(args.programs)
    targets = parse_target_tokens(
        provider=args.provider,
        models=args.models,
        targets=args.targets,
    )

    if args.api_key and len({provider for provider, _ in targets}) != 1:
        raise SystemExit("--api-key can only be used when all targets share one provider.")

    resolved_keys: dict[str, str] = {}
    for provider, _ in targets:
        if provider not in PROVIDER_CATALOG:
            raise SystemExit(f"Unsupported provider: {provider}")
        api_key = resolve_api_key(provider, args.api_key if args.api_key else None)
        if not api_key:
            raise SystemExit(f"Missing API key for provider `{provider}`.")
        resolved_keys[provider] = api_key

    print(
        f"[batch] programs={len(program_ids)} "
        f"targets={len(targets)} "
        f"operations={len(program_ids) * len(targets)}"
    )

    store = load_eval_store()
    successes = 0
    failures: list[str] = []

    for provider, model in targets:
        for program_id in program_ids:
            attempts_allowed = max(0, int(args.retry_count)) + 1
            for attempt in range(1, attempts_allowed + 1):
                try:
                    print(f"[annotate] {program_id} via {provider}:{model} (attempt {attempt}/{attempts_allowed})")
                    record = annotate_program(
                        program_id=program_id,
                        provider=provider,
                        model=model,
                        api_key=resolved_keys[provider],
                    )
                    upsert_eval_record(store, build_eval_record(record))
                    write_eval_store(store)
                    successes += 1
                    print(
                        f"[saved] {program_id} "
                        f"provider={provider} model={model} "
                        f"confidence={record.get('confidence_level') or 'NA'}"
                    )
                    break
                except Exception as error:  # pragma: no cover - runtime-oriented
                    if attempt < attempts_allowed:
                        print(
                            f"[retry] {program_id} via {provider}:{model} failed: {error}. "
                            f"Sleeping {args.retry_delay_seconds:g}s before retry."
                        )
                        time.sleep(max(0.0, float(args.retry_delay_seconds)))
                        continue
                    failure_text = f"{program_id} via {provider}:{model}: {error}"
                    failures.append(failure_text)
                    print(f"[failed] {failure_text}")
                    if args.fail_fast:
                        if not args.skip_export and successes:
                            export_annotation_eval_payload()
                        raise SystemExit(1) from error

    if not args.skip_export:
        export_annotation_eval_payload()
        print("[exported] standalone annotation-eval payload refreshed")

    print(f"[summary] success={successes} failed={len(failures)}")
    if failures:
        for failure_text in failures:
            print(f"[summary][failed] {failure_text}")
        raise SystemExit(1)


if __name__ == "__main__":
    main()
