from pathlib import Path


WEB_ROOT = Path(__file__).resolve().parents[3]
DATA_ROOT = WEB_ROOT / "data"


def data_layout_manifest() -> dict:
    return {
        "web_root": str(WEB_ROOT),
        "data_root": str(DATA_ROOT),
        "reference_browser": str(DATA_ROOT / "reference" / "browser"),
        "reference_browser_catalog": str(DATA_ROOT / "reference" / "browser" / "catalog"),
        "reference_browser_annotations": str(DATA_ROOT / "reference" / "browser" / "annotations"),
        "reference_gwas": str(DATA_ROOT / "reference" / "gwas"),
        "uploads": str(DATA_ROOT / "uploads"),
        "derived_expression_runs": str(DATA_ROOT / "derived" / "expression_runs"),
        "derived_gwas_views": str(DATA_ROOT / "derived" / "gwas_views"),
        "cache": str(DATA_ROOT / "cache"),
        "exports": str(DATA_ROOT / "exports"),
    }
