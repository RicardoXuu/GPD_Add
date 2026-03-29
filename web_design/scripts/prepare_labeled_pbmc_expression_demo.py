#!/usr/bin/env python3

from __future__ import annotations

import shutil
import sys
from pathlib import Path

import anndata as ad
import pandas as pd
from pandas.api.types import CategoricalDtype

ROOT = Path(__file__).resolve().parents[2]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from web_design.backend.app.services.expression import (
    UPLOAD_DIR,
    ensure_expression_dirs,
    get_cached_program_payload,
    inspect_existing_h5ad,
    prepare_expression_cache,
)


RAW_DIR = ROOT / "web_design" / "data" / "reference" / "expression" / "raw"
PROCESSED_DIR = ROOT / "web_design" / "data" / "reference" / "expression" / "processed"
RAW_PATH = RAW_DIR / "GSM7048570_pbmc_seq.h5ad"
PROCESSED_PATH = PROCESSED_DIR / "GSM7048570_pbmc_seq_demo.h5ad"
UPLOAD_ID = "demo_pbmc_labeled_gsm7048570"
UPLOAD_PATH = UPLOAD_DIR / f"{UPLOAD_ID}.h5ad"
CHECK_PROGRAMS = ["M0001", "M0011"]


def _standardize_annotation(adata: ad.AnnData) -> ad.AnnData:
    if "celltype" not in adata.obs:
        raise ValueError("GSM7048570_pbmc_seq.h5ad does not contain the expected `celltype` column.")

    annotation = adata.obs["celltype"]
    if not isinstance(annotation.dtype, CategoricalDtype):
        annotation = annotation.astype("category")
    adata.obs["annotation"] = annotation
    adata.uns["gpd_demo_annotation_note"] = (
        "This bundled demo uses `GSM7048570_pbmc_seq.h5ad` from GSE225431. "
        "The displayed `annotation` column is copied from the source `celltype` labels."
    )
    adata.uns["gpd_demo_source"] = "GSE225431 / GSM7048570_pbmc_seq.h5ad"
    return adata


def prepare_demo_file() -> Path:
    if not RAW_PATH.exists():
        raise FileNotFoundError(f"Raw labeled PBMC source file is missing: {RAW_PATH}")

    PROCESSED_DIR.mkdir(parents=True, exist_ok=True)
    adata = ad.read_h5ad(RAW_PATH)

    if "X_umap" not in adata.obsm:
        raise ValueError("GSM7048570_pbmc_seq.h5ad does not contain `X_umap` and cannot serve as the expression demo.")
    if adata.raw is None:
        raise ValueError("GSM7048570_pbmc_seq.h5ad does not contain `raw` counts and cannot serve as the expression demo.")

    adata = _standardize_annotation(adata)
    adata.write_h5ad(PROCESSED_PATH)
    return PROCESSED_PATH


def publish_demo_upload(prepared_path: Path) -> Path:
    ensure_expression_dirs()
    shutil.copy2(prepared_path, UPLOAD_PATH)
    return UPLOAD_PATH


def main() -> None:
    prepared_path = prepare_demo_file()
    upload_path = publish_demo_upload(prepared_path)
    inspect_payload = inspect_existing_h5ad(upload_path, filename="GSM7048570_pbmc_seq_demo.h5ad", upload_id=UPLOAD_ID)
    prepare_payload = prepare_expression_cache(UPLOAD_ID, force=True)

    print(f"Prepared demo h5ad: {prepared_path}")
    print(
        "Inspection:",
        f"{inspect_payload['n_obs']} cells,",
        f"{inspect_payload['score_gene_universe']} score genes,",
        f"coords={','.join(inspect_payload['available_coordinates'])},",
        f"annotation={inspect_payload['annotation']['column'] if inspect_payload['annotation'] else 'missing'}",
    )
    print(
        "Prepared cache:",
        f"{prepare_payload['ready_program_count']}/{prepare_payload['program_count']} ready,",
        f"{prepare_payload['empty_match_program_count']} empty-match,",
        f"matrix={prepare_payload['dataset_summary']['matrix_source']}",
    )

    for program_id in CHECK_PROGRAMS:
        payload = get_cached_program_payload(UPLOAD_ID, program_id)
        print(
            f"Checked {program_id}:",
            f"{payload['gene_match']['matched_gene_count']}/{payload['gene_match']['candidate_gene_count']} genes matched,",
            f"status={payload['cache_status']},",
            f"coord={payload['plot_payload']['coordinate_key']}",
        )


if __name__ == "__main__":
    main()
