#!/usr/bin/env python3
from __future__ import annotations

import argparse
import json
import sys
from datetime import datetime
from pathlib import Path


ROOT = Path(__file__).resolve().parents[3]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from web_design.annotation_eval.scripts.annotation_eval_common import (  # noqa: E402
    build_eval_record,
    load_eval_store,
    upsert_eval_record,
    write_eval_store,
)
from web_design.annotation_eval.scripts.export_annotation_eval_page import (  # noqa: E402
    export_annotation_eval_payload,
)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Import a ChatGPT/Claude JSON reply into the standalone annotation-eval store."
    )
    parser.add_argument("--program", required=True, help="Program ID such as M0001.")
    parser.add_argument("--provider", required=True, help="Provider label, e.g. chatgpt-web or claude-web.")
    parser.add_argument("--model", required=True, help="Human-readable model label, e.g. GPT-5.4 Chat.")
    parser.add_argument(
        "--json-file",
        required=True,
        help="Path to the copied chat JSON response.",
    )
    parser.add_argument(
        "--generated-at",
        default="",
        help="Optional explicit timestamp. Defaults to now.",
    )
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    from web_design.backend.app.services.annotation import (
        build_annotation_markdown,
        build_gene_reference_map,
        build_program_context,
        canonical_program_id,
        parse_json_response,
        sanitize_evidence_stage,
        sanitize_hypothesis_stage,
        sanitize_report_stage,
        sanitize_validation_stage,
    )

    program_id = canonical_program_id(args.program)
    raw_text = Path(args.json_file).read_text(encoding="utf-8")
    parsed = parse_json_response(raw_text)

    context = build_program_context(program_id)
    gene_map = build_gene_reference_map(context)

    structured_candidate = parsed.get("structured", parsed)
    stage_outputs_raw = parsed.get("stage_outputs", {}) if isinstance(parsed.get("stage_outputs", {}), dict) else {}

    evidence_stage = sanitize_evidence_stage(stage_outputs_raw.get("evidence", {}), gene_map)
    hypotheses_stage = sanitize_hypothesis_stage(stage_outputs_raw.get("hypotheses", {}), gene_map)
    validation_stage = sanitize_validation_stage(stage_outputs_raw.get("validation", {}))
    refinement_raw = stage_outputs_raw.get("refinement")
    refinement_stage = (
        sanitize_hypothesis_stage(refinement_raw, gene_map)
        if isinstance(refinement_raw, dict)
        else None
    )
    report_raw = stage_outputs_raw.get("report", structured_candidate)
    structured = sanitize_report_stage(
        report_raw,
        gene_map,
        evidence_stage=evidence_stage,
        validation_stage=validation_stage,
    )

    if not structured["possible_interpretations"]:
        structured["possible_interpretations"] = hypotheses_stage.get("possible_interpretations", [])
    if not structured["cell_type_state_implications"]:
        first = structured["possible_interpretations"][0] if structured["possible_interpretations"] else None
        if first:
            structured["cell_type_state_implications"] = first.get("cell_type_or_state_implications", [])

    markdown = str(parsed.get("markdown", "")).strip() or build_annotation_markdown(program_id, structured)
    generated_at = args.generated_at.strip() or datetime.now().strftime("%Y-%m-%d %H:%M")

    record = build_eval_record(
        {
            "program_id": program_id,
            "provider": args.provider.strip(),
            "provider_label": args.provider.strip(),
            "model": args.model.strip(),
            "generated_at": generated_at,
            "confidence_level": structured.get("summary", {}).get("confidence_level", ""),
            "program_mode": structured.get("summary", {}).get("program_mode", ""),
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
            "pipeline_trace": {
                "schema_version": "2026-03-31-chat",
                "source": "manual_chat_import",
                "validator_requested_revision": bool(validation_stage.get("revision_needed", False)),
                "stages": [
                    {"name": "evidence", "status": "completed" if evidence_stage else "missing"},
                    {"name": "hypotheses", "status": "completed" if hypotheses_stage else "missing"},
                    {"name": "validation", "status": "completed" if validation_stage else "missing"},
                    {"name": "refinement", "status": "completed" if refinement_stage else "skipped"},
                    {"name": "report", "status": "completed"},
                ],
            },
            "stage_outputs": {
                "evidence": evidence_stage,
                "hypotheses": hypotheses_stage,
                "validation": validation_stage,
                "refinement": refinement_stage,
                "report": structured,
            },
            "structured": structured,
            "markdown": markdown,
        }
    )

    store = load_eval_store()
    upsert_eval_record(store, record)
    write_eval_store(store)
    export_annotation_eval_payload()

    print(f"Imported chat annotation for {program_id}")
    print(f"Provider={record['provider']} Model={record['model']}")
    print(f"Confidence={record['confidence_level']} Mode={record['program_mode']}")


if __name__ == "__main__":
    main()
