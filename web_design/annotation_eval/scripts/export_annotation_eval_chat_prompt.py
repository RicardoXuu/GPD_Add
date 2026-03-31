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


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Export a copy-paste chat prompt for manual ChatGPT/Claude annotation of one program."
    )
    parser.add_argument(
        "--program",
        required=True,
        help="One program ID such as M0001 or 1.",
    )
    parser.add_argument(
        "--out-prefix",
        default="",
        help="Optional file prefix. Defaults to web_design/annotation_eval/data/chat_packets/<program_id>_<timestamp>.",
    )
    return parser.parse_args()


def build_chat_prompt(program_id: str, prompt_context: dict) -> str:
    schema_text = """{
  "structured": {
    "summary": {
      "verdict_title": "...",
      "verdict": "...",
      "program_mode": "...",
      "confidence_level": "...",
      "dominant_implication": "..."
    },
    "possible_interpretations": [
      {
        "rank": 1,
        "title": "...",
        "program_mode": "...",
        "confidence": "...",
        "summary": "...",
        "supporting_genes": [{"symbol": "...", "rank": 0, "frequency": 0, "degree": 0}],
        "supporting_evidence": ["...", "..."],
        "counter_evidence": ["...", "..."]
      }
    ],
    "cell_type_state_implications": ["...", "..."],
    "evidence_groups": [
      {"label": "...", "summary": "...", "genes": [{"symbol": "...", "rank": 0, "frequency": 0, "degree": 0}]}
    ],
    "validation_notes": {
      "supported_points": ["...", "..."],
      "overreach_risks": ["...", "..."],
      "ambiguity_notes": ["...", "..."],
      "review_recommendation": "..."
    },
    "potential_applications": ["...", "..."]
  },
  "stage_outputs": {
    "evidence": {
      "program_mode_candidates": [{"mode": "...", "confidence": "...", "reason": "..."}],
      "identity_markers": [{"symbol": "...", "rank": 0, "frequency": 0, "degree": 0, "reason": "..."}],
      "process_markers": [{"symbol": "...", "rank": 0, "frequency": 0, "degree": 0, "reason": "..."}],
      "state_markers": [{"symbol": "...", "rank": 0, "frequency": 0, "degree": 0, "reason": "..."}],
      "developmental_markers": [{"symbol": "...", "rank": 0, "frequency": 0, "degree": 0, "reason": "..."}],
      "generic_or_housekeeping": [{"symbol": "...", "rank": 0, "frequency": 0, "degree": 0, "reason": "..."}],
      "context_summary": "...",
      "ambiguity_notes": ["...", "..."]
    },
    "hypotheses": {
      "possible_interpretations": [
        {
          "rank": 1,
          "title": "...",
          "program_mode": "...",
          "confidence": "...",
          "summary": "...",
          "supporting_genes": [{"symbol": "...", "rank": 0, "frequency": 0, "degree": 0}],
          "supporting_evidence": ["...", "..."],
          "counter_evidence": ["...", "..."],
          "cell_type_or_state_implications": ["...", "..."],
          "potential_uses": ["...", "..."]
        }
      ],
      "provisional_best_interpretation": "..."
    },
    "validation": {
      "supported_points": ["...", "..."],
      "overreach_risks": ["...", "..."],
      "missing_evidence": ["...", "..."],
      "ambiguity_notes": ["...", "..."],
      "revision_needed": true,
      "revision_focus": ["...", "..."]
    },
    "refinement": null,
    "report": "repeat the same object used in structured"
  },
  "markdown": "..."
}"""

    return (
        "You are acting as a conservative computational biologist interpreting one human gene program.\n\n"
        "Work internally through the same sequence as the local annotation pipeline:\n"
        "1. evidence review\n"
        "2. three candidate hypotheses\n"
        "3. conservative validation\n"
        "4. refinement only if needed\n"
        "5. final report assembly\n\n"
        "Rules:\n"
        "- Use only the supplied program context.\n"
        "- Treat existing annotation/category/cell group as weak priors.\n"
        "- Distinguish identity from shared activity/state/stress/developmental signals.\n"
        "- Do not force a precise cell subtype when the evidence is broad or mixed.\n"
        "- Return one valid JSON object only.\n"
        "- Do not wrap the JSON in markdown fences.\n"
        "- Keep gene symbols exactly as given.\n"
        "- Use confidence labels High / Medium / Low.\n"
        "- Use program modes from: identity, state, activity, developmental, disease-response, mixed.\n\n"
        "Return JSON with this exact shape:\n"
        f"{schema_text}\n\n"
        "Program context JSON:\n"
        f"{json.dumps(prompt_context, ensure_ascii=False, indent=2)}"
    )


def main() -> None:
    args = parse_args()
    from web_design.backend.app.services.annotation import (
        build_program_context,
        canonical_program_id,
        context_for_prompt,
    )

    program_id = canonical_program_id(args.program)
    context = build_program_context(program_id)
    prompt_context = context_for_prompt(context)
    prompt_text = build_chat_prompt(program_id, prompt_context)

    timestamp = datetime.now().strftime("%Y%m%d_%H%M")
    if args.out_prefix:
        out_prefix = Path(args.out_prefix)
    else:
        out_prefix = ROOT / "web_design" / "annotation_eval" / "data" / "chat_packets" / f"{program_id}_{timestamp}"
    out_prefix.parent.mkdir(parents=True, exist_ok=True)

    packet = {
        "generated_at": datetime.now().strftime("%Y-%m-%d %H:%M"),
        "program_id": program_id,
        "prompt_context": prompt_context,
        "chat_prompt": prompt_text,
    }

    json_path = out_prefix.with_suffix(".json")
    txt_path = out_prefix.with_suffix(".txt")
    json_path.write_text(json.dumps(packet, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    txt_path.write_text(prompt_text + "\n", encoding="utf-8")

    print(f"Wrote chat packet JSON to {json_path}")
    print(f"Wrote chat prompt TXT to {txt_path}")


if __name__ == "__main__":
    main()
