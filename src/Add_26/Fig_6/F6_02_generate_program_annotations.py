#!/usr/bin/env python3
"""Compatibility wrapper for the migrated web_design annotation CLI."""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from web_design.scripts.generate_program_annotation import main


if __name__ == "__main__":
    main()
