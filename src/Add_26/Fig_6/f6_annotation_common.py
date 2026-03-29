#!/usr/bin/env python3
"""Compatibility shim for the migrated annotation backend.

The canonical implementation now lives under:
`web_design/backend/app/services/annotation.py`
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from web_design.backend.app.services.annotation import *  # noqa: F401,F403
