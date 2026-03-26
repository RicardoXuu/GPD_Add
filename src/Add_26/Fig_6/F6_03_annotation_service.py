#!/usr/bin/env python3
# Environment:
# - Run from repository root: `Fig_Plot`
# - Python >= 3.10
# - Packages: pandas
# Inputs:
# - `reports/Add_26/Fig_6/program_browser/*`
# - provider API key from browser input or environment
# Outputs:
# - serves the static browser and `/api/annotate`
# - optionally updates `data/Add_26/Fig_6/browser_db/annotations/program_annotations.json`

from __future__ import annotations

import argparse
import json
from functools import partial
from http import HTTPStatus
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any

from f6_annotation_common import (
    ROOT,
    annotate_program,
    load_annotation_store,
    resolve_api_key,
    upsert_annotation_record,
    write_annotation_store,
)


DEFAULT_SITE_DIR = ROOT / "reports" / "Add_26" / "Fig_6" / "program_browser"


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Serve the Add_26 Fig_6 program browser and enable live program annotation."
    )
    parser.add_argument("--host", default="127.0.0.1", help="Bind host.")
    parser.add_argument("--port", type=int, default=8765, help="Bind port.")
    parser.add_argument(
        "--site-dir",
        default=str(DEFAULT_SITE_DIR),
        help="Static browser directory to serve.",
    )
    return parser.parse_args()


class ProgramBrowserHandler(SimpleHTTPRequestHandler):
    def __init__(self, *args: Any, directory: str | None = None, **kwargs: Any) -> None:
        super().__init__(*args, directory=directory, **kwargs)

    def _send_json(self, payload: dict[str, Any], status: int = HTTPStatus.OK) -> None:
        encoded = (json.dumps(payload, ensure_ascii=False) + "\n").encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(encoded)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.end_headers()
        self.wfile.write(encoded)

    def do_OPTIONS(self) -> None:  # noqa: N802
        self.send_response(HTTPStatus.NO_CONTENT)
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.end_headers()

    def do_GET(self) -> None:  # noqa: N802
        if self.path == "/api/health":
            self._send_json({"ok": True, "status": "ready"})
            return
        super().do_GET()

    def do_POST(self) -> None:  # noqa: N802
        if self.path != "/api/annotate":
            self._send_json({"ok": False, "error": "Unknown API endpoint."}, status=HTTPStatus.NOT_FOUND)
            return

        try:
            length = int(self.headers.get("Content-Length", "0"))
            raw_body = self.rfile.read(length).decode("utf-8")
            payload = json.loads(raw_body or "{}")
        except json.JSONDecodeError:
            self._send_json({"ok": False, "error": "Request body must be valid JSON."}, status=HTTPStatus.BAD_REQUEST)
            return

        provider = str(payload.get("provider", "")).strip()
        model = str(payload.get("model", "")).strip()
        program_id = str(payload.get("program_id", "")).strip()
        save_record = bool(payload.get("save_record", False))
        api_key = resolve_api_key(provider, str(payload.get("api_key", "")).strip())

        if not provider or not model or not program_id:
            self._send_json(
                {
                    "ok": False,
                    "error": "Fields `provider`, `model`, and `program_id` are required.",
                },
                status=HTTPStatus.BAD_REQUEST,
            )
            return

        if not api_key:
            self._send_json(
                {"ok": False, "error": f"Missing API key for provider `{provider}`."},
                status=HTTPStatus.BAD_REQUEST,
            )
            return

        try:
            record = annotate_program(
                program_id=program_id,
                provider=provider,
                model=model,
                api_key=api_key,
            )
            if save_record:
                store = load_annotation_store()
                upsert_annotation_record(store, record)
                write_annotation_store(store)

            self._send_json(
                {
                    "ok": True,
                    "record": {
                        "program_id": record["program_id"],
                        "provider": record["provider"],
                        "provider_label": record["provider_label"],
                        "model": record["model"],
                        "generated_at": record["generated_at"],
                        "confidence_level": record["confidence_level"],
                        "quality_score": record.get("quality_score", 0),
                        "quality_band": record.get("quality_band", ""),
                        "program_mode": record.get("program_mode", ""),
                        "pipeline_trace": record.get("pipeline_trace", {}),
                        "structured": record.get("structured", {}),
                        "markdown": record["markdown"],
                    },
                    "saved": save_record,
                }
            )
        except Exception as error:  # noqa: BLE001
            self._send_json({"ok": False, "error": str(error)}, status=HTTPStatus.INTERNAL_SERVER_ERROR)


def main() -> None:
    args = parse_args()
    site_dir = Path(args.site_dir).resolve()
    handler = partial(ProgramBrowserHandler, directory=str(site_dir))

    with ThreadingHTTPServer((args.host, args.port), handler) as server:
        print(f"Serving program browser at http://{args.host}:{args.port}")
        print(f"Static directory: {site_dir}")
        print("Live annotation endpoint: POST /api/annotate")
        server.serve_forever()


if __name__ == "__main__":
    main()
