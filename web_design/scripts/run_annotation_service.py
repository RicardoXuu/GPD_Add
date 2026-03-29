#!/usr/bin/env python3
# Environment:
# - Run from repository root: `Fig_Plot`
# - Python >= 3.10
# - Packages: fastapi, uvicorn, pandas
# Inputs:
# - `web_design/data/reference/browser/*`
# - provider API key from browser input or environment
# Outputs:
# - serves the website backend, including `/api/annotate`

from __future__ import annotations

import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Run the web_design backend with live program annotation enabled."
    )
    parser.add_argument("--host", default="127.0.0.1", help="Bind host.")
    parser.add_argument("--port", type=int, default=8000, help="Bind port.")
    parser.add_argument("--reload", action="store_true", help="Enable auto-reload for local development.")
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    import uvicorn

    uvicorn.run(
        "web_design.backend.app.main:app",
        host=args.host,
        port=args.port,
        reload=args.reload,
    )


if __name__ == "__main__":
    main()
