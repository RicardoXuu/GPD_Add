from __future__ import annotations

import json
from pathlib import Path
import sys

import anndata as ad
import pandas as pd

REPO_ROOT = Path(__file__).resolve().parents[2]
if str(REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(REPO_ROOT))

from web_design.backend.app.services.expression import inspect_existing_h5ad
RAW_DIR = REPO_ROOT / "web_design" / "data" / "reference" / "expression" / "raw"
PROCESSED_DIR = REPO_ROOT / "web_design" / "data" / "reference" / "expression" / "processed"
MANIFEST_PATH = PROCESSED_DIR / "test_dataset_manifest.json"

DATASETS = [
    {
        "dataset_id": "pbmc_gsm7048570",
        "title": "Human PBMC split-sample benchmark",
        "source_url": "https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSM7048570",
        "citation_url": "https://www.nature.com/articles/s41597-024-03399-6",
        "raw_filename": "GSM7048570_pbmc_seq.h5ad",
        "output_filename": "pbmc_gsm7048570_upload_ready.h5ad",
        "annotation_column": "celltype",
        "coordinate_key": "X_umap",
        "annotation_note": "The upload-ready annotation column is copied from the source `celltype` labels.",
    },
    {
        "dataset_id": "gbm_mgh105_gsm6190775",
        "title": "Human GBM infiltrating T-cell sample MGH105",
        "source_url": "https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSM6190775",
        "citation_url": "https://pmc.ncbi.nlm.nih.gov/articles/PMC8675181/",
        "raw_filename": "GSM6190775_MGH105.h5ad",
        "output_filename": "gbm_mgh105_gsm6190775_upload_ready.h5ad",
        "annotation_column": "Cell type granular",
        "coordinate_key": "X_umap",
        "annotation_note": "The upload-ready annotation column is copied from the source `Cell type granular` labels.",
    },
    {
        "dataset_id": "visium_dlpfc_151673",
        "title": "Classic Visium DLPFC slice 151673",
        "source_url": "https://research.libd.org/spatialLIBD/",
        "citation_url": "https://www.nature.com/articles/s41593-020-00787-0",
        "raw_filename": "DLPFC_151673.h5ad",
        "output_filename": "visium_dlpfc_151673_upload_ready.h5ad",
        "annotation_column": "truth",
        "coordinate_key": "spatial",
        "drop_missing_annotation": True,
        "annotation_note": "The upload-ready annotation column is copied from the source `truth` layer labels; unlabeled spots are excluded.",
        "annotation_transform": "dlpfc_layers",
    },
]

SCREENED_OUT = [
    {
        "raw_filename": "pbmc3k_final.h5ad",
        "reason": "The local file contains `leiden` clusters but no explicit cell-type label column.",
    },
    {
        "raw_filename": "GSM5289504_HRO_sc_Control2.h5ad",
        "reason": "The `Celltype` field contains numeric codes only; it does not provide clear semantic cell-type labels without an external mapping table.",
    },
]


def _clean_annotation(series: pd.Series, mode: str | None = None) -> pd.Series:
    cleaned = series.copy()
    cleaned = cleaned.astype("string")
    cleaned = cleaned.replace({"nan": pd.NA, "None": pd.NA, "NA": pd.NA, "": pd.NA})
    if mode == "dlpfc_layers":
        cleaned = cleaned.str.replace("_", " ", regex=False)
    return cleaned


def _prepare_one(spec: dict) -> dict:
    input_path = RAW_DIR / spec["raw_filename"]
    output_path = PROCESSED_DIR / spec["output_filename"]
    if not input_path.exists():
        raise FileNotFoundError(f"Missing raw dataset: {input_path}")

    adata = ad.read_h5ad(input_path)
    adata.var_names_make_unique()
    adata.obs_names_make_unique()

    coord_key = spec["coordinate_key"]
    if coord_key not in adata.obsm:
        raise ValueError(f"{input_path.name} does not contain `{coord_key}`.")

    annotation_col = spec["annotation_column"]
    if annotation_col not in adata.obs:
        raise ValueError(f"{input_path.name} does not contain `{annotation_col}`.")

    annotation = _clean_annotation(adata.obs[annotation_col], mode=spec.get("annotation_transform"))
    if spec.get("drop_missing_annotation"):
        keep = annotation.notna().to_numpy()
        adata = adata[keep].copy()
        annotation = annotation.loc[annotation.notna()].copy()
    annotation = annotation.astype("category")
    adata.obs["annotation"] = annotation

    adata.uns["gpd_upload_test_dataset"] = {
        "dataset_id": spec["dataset_id"],
        "title": spec["title"],
        "source_url": spec["source_url"],
        "citation_url": spec["citation_url"],
        "annotation_source_column": annotation_col,
        "coordinate_key": coord_key,
        "annotation_note": spec["annotation_note"],
    }

    output_path.parent.mkdir(parents=True, exist_ok=True)
    adata.write_h5ad(output_path)

    inspect_payload = inspect_existing_h5ad(
        output_path,
        filename=output_path.name,
        upload_id=f"test_{spec['dataset_id']}",
    )
    annotation_levels = annotation.cat.categories.astype(str).tolist()

    return {
        "dataset_id": spec["dataset_id"],
        "title": spec["title"],
        "source_url": spec["source_url"],
        "citation_url": spec["citation_url"],
        "raw_filename": spec["raw_filename"],
        "processed_filename": spec["output_filename"],
        "n_obs": int(adata.n_obs),
        "n_vars": int(adata.n_vars),
        "available_coordinates": inspect_payload["available_coordinates"],
        "preferred_coordinate": coord_key,
        "annotation_column": "annotation",
        "annotation_levels": annotation_levels,
        "annotation_level_count": len(annotation_levels),
        "matrix_source": inspect_payload["matrix_source"],
        "score_gene_universe": inspect_payload["score_gene_universe"],
        "annotation_note": spec["annotation_note"],
    }


def main() -> None:
    records = [_prepare_one(spec) for spec in DATASETS]
    payload = {
        "selected_datasets": records,
        "screened_out": SCREENED_OUT,
    }
    MANIFEST_PATH.write_text(json.dumps(payload, ensure_ascii=True, indent=2), encoding="utf-8")
    print(f"Wrote dataset manifest: {MANIFEST_PATH}")
    for record in records:
        print(
            f"{record['dataset_id']}: {record['n_obs']} obs, "
            f"{record['preferred_coordinate']}, "
            f"{record['annotation_level_count']} annotation levels"
        )


if __name__ == "__main__":
    main()
