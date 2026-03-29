from __future__ import annotations

import argparse
import json
from pathlib import Path
import sys

import anndata as ad
import numpy as np
import pandas as pd
import scanpy as sc

REPO_ROOT = Path(__file__).resolve().parents[2]
if str(REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(REPO_ROOT))

from web_design.backend.app.services.expression import inspect_existing_h5ad

RAW_ROOT = REPO_ROOT / "web_design" / "data" / "reference" / "expression" / "raw"
PROCESSED_ROOT = REPO_ROOT / "web_design" / "data" / "reference" / "expression" / "processed"
MANIFEST_PATH = PROCESSED_ROOT / "reference_dataset_manifest.json"


DATASETS = [
    {
        "dataset_id": "brain_gse243292",
        "title": "Human brain snRNA-seq reference",
        "category": "brain",
        "source_url": "https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE243292",
        "citation_url": "https://www.nature.com/articles/s41586-024-07493-y",
        "input_path": RAW_ROOT / "brain" / "GSE243292_ADsnRNAseq_GEO.h5ad",
        "output_path": PROCESSED_ROOT / "brain" / "brain_gse243292_upload_ready.h5ad",
        "annotation_note": "Annotation is copied from `final_celltype`; `X_umap` is computed during preparation if absent.",
        "preparer": "brain",
    },
    {
        "dataset_id": "luad_bischoff_tcells",
        "title": "Human LUAD T-cell reference",
        "category": "lung_adenocarcinoma",
        "source_url": "https://figshare.com/articles/dataset/Processed_and_extracted_T_cell_scRNA-seq_lung_adenocarcinoma_datasets/25977025",
        "citation_url": "https://doi.org/10.1038/s41388-021-02054-3",
        "input_path": RAW_ROOT / "lung_adenocarcinoma" / "Bischoff_2021_lung_cancer_patient_data_processed_tcells.h5",
        "output_path": PROCESSED_ROOT / "lung_adenocarcinoma" / "luad_bischoff_tcells_upload_ready.h5ad",
        "annotation_note": "Annotation is copied from `celltype_1`; the uploaded matrix uses `layers['counts']` and preserves source `X_umap`.",
        "preparer": "luad",
    },
    {
        "dataset_id": "kidney_gsm7474780_shareseq",
        "title": "Human kidney SHARE-seq sample S2",
        "category": "kidney",
        "source_url": "https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSM7474780",
        "citation_url": "https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE234788",
        "input_path": RAW_ROOT / "kidney" / "GSM7474780_S2.rna..h5ad",
        "output_path": PROCESSED_ROOT / "kidney" / "kidney_gsm7474780_shareseq_upload_ready.h5ad",
        "meta_path": RAW_ROOT / "kidney" / "GSE234788_GEO_RNA_446267cells_meta.csv.gz",
        "annotation_note": "Annotation is joined from the series-level metadata `celltype`; `X_umap` is computed during preparation.",
        "preparer": "kidney",
    },
]


def _make_unique_strings(values: pd.Series) -> pd.Index:
    text = values.astype("string").str.strip()
    text = text.mask(text.isna() | text.eq(""), other=None)
    fallback = pd.Series([f"gene_{idx}" for idx in range(len(text))], index=text.index, dtype="string")
    merged = text.fillna(fallback)
    return pd.Index(merged.astype(str))


def _ensure_annotation(adata: ad.AnnData, column: str) -> None:
    annotation = adata.obs[column].astype("string").replace({"nan": pd.NA, "None": pd.NA, "": pd.NA})
    adata.obs["annotation"] = annotation.fillna("Unknown").astype("category")


def _sanitize_dataframe_strings(frame: pd.DataFrame) -> pd.DataFrame:
    clean = frame.copy()
    for column in clean.columns:
        if pd.api.types.is_string_dtype(clean[column].dtype):
            clean[column] = clean[column].astype(object)
    return clean


def _compute_umap(adata: ad.AnnData) -> None:
    if "X_umap" in adata.obsm:
        return

    work = adata.copy()
    sc.pp.normalize_total(work, target_sum=1e4)
    sc.pp.log1p(work)
    sc.pp.highly_variable_genes(work, n_top_genes=min(3000, max(500, work.n_vars // 4)), flavor="seurat")
    if "highly_variable" in work.var and int(work.var["highly_variable"].sum()) >= 100:
        work = work[:, work.var["highly_variable"]].copy()

    n_comps = int(min(50, max(2, work.n_obs - 1), max(2, work.n_vars - 1)))
    n_neighbors = int(min(30, max(5, work.n_obs - 1)))
    sc.tl.pca(work, n_comps=n_comps, svd_solver="arpack")
    sc.pp.neighbors(work, n_neighbors=n_neighbors, n_pcs=min(30, n_comps))
    sc.tl.umap(work)
    adata.obsm["X_umap"] = np.asarray(work.obsm["X_umap"], dtype=np.float32)


def _prepare_brain(spec: dict) -> ad.AnnData:
    adata = ad.read_h5ad(spec["input_path"])
    adata.obs_names_make_unique()
    adata.var_names_make_unique()

    if "genename" in adata.var:
        adata.var["gene_symbol"] = adata.var["genename"].astype("string")
        adata.var_names = _make_unique_strings(adata.var["gene_symbol"])
        adata.var_names_make_unique()
        adata.var_names.name = None

    _ensure_annotation(adata, "final_celltype")
    _compute_umap(adata)
    return adata


def _prepare_luad(spec: dict) -> ad.AnnData:
    adata = ad.read_h5ad(spec["input_path"])
    adata.obs_names_make_unique()
    adata.var_names_make_unique()

    if "counts" in adata.layers:
        adata.layers["log1p"] = adata.X.copy()
        adata.X = adata.layers["counts"].copy()

    _ensure_annotation(adata, "celltype_1")
    return adata


def _prepare_kidney(spec: dict) -> ad.AnnData:
    adata = ad.read_h5ad(spec["input_path"])
    adata.obs_names_make_unique()
    adata.var_names_make_unique()

    meta = pd.read_csv(spec["meta_path"])
    meta["barcode"] = (
        meta["Unnamed: 0"]
        .astype("string")
        .str.replace(",", ".", regex=False)
        .str.replace(r"\.B\d+$", "", regex=True)
    )
    meta = meta.drop_duplicates("barcode").set_index("barcode")

    shared = adata.obs_names[adata.obs_names.isin(meta.index)]
    if len(shared) == 0:
        raise ValueError("No shared barcodes were found between the kidney h5ad file and the series metadata.")
    adata = adata[shared].copy()
    meta = meta.loc[shared]

    adata.obs["renal_region"] = meta["renal_region"].astype("category")
    adata.obs["joined_celltype"] = meta["celltype"].astype("category")
    _ensure_annotation(adata, "joined_celltype")
    _compute_umap(adata)
    return adata


PREPARERS = {
    "brain": _prepare_brain,
    "luad": _prepare_luad,
    "kidney": _prepare_kidney,
}


def _build_record_from_output(spec: dict) -> dict:
    inspect_payload = inspect_existing_h5ad(
        spec["output_path"],
        filename=spec["output_path"].name,
        upload_id=f"reference_{spec['dataset_id']}",
    )
    backed = ad.read_h5ad(spec["output_path"], backed="r")
    try:
        annotation = backed.obs["annotation"]
        if isinstance(annotation.dtype, pd.CategoricalDtype):
            annotation_levels = annotation.cat.categories.astype(str).tolist()
        else:
            annotation_levels = pd.Index(annotation.astype(str)).drop_duplicates().tolist()
    finally:
        backed.file.close()
    return {
        "dataset_id": spec["dataset_id"],
        "title": spec["title"],
        "category": spec["category"],
        "source_url": spec["source_url"],
        "citation_url": spec["citation_url"],
        "raw_filename": spec["input_path"].name,
        "processed_filename": spec["output_path"].name,
        "n_obs": int(inspect_payload["n_obs"]),
        "n_vars": int(inspect_payload["n_vars"]),
        "available_coordinates": inspect_payload["available_coordinates"],
        "selected_coordinate": inspect_payload["selected_coordinate"],
        "annotation_column": "annotation",
        "annotation_levels": annotation_levels[:40],
        "annotation_level_count": len(annotation_levels),
        "matrix_source": inspect_payload["matrix_source"],
        "score_gene_universe": inspect_payload["score_gene_universe"],
        "annotation_note": spec["annotation_note"],
    }


def _prepare_one(spec: dict, force: bool = False) -> dict:
    if spec["output_path"].exists() and not force:
        return _build_record_from_output(spec)

    if not spec["input_path"].exists():
        raise FileNotFoundError(f"Missing source file: {spec['input_path']}")

    adata = PREPARERS[spec["preparer"]](spec)
    adata.uns["gpd_upload_test_dataset"] = {
        "dataset_id": spec["dataset_id"],
        "title": spec["title"],
        "source_url": spec["source_url"],
        "citation_url": spec["citation_url"],
        "annotation_note": spec["annotation_note"],
    }
    adata.obs = _sanitize_dataframe_strings(adata.obs)
    adata.var = _sanitize_dataframe_strings(adata.var)
    adata.obs_names.name = None
    adata.var_names.name = None

    spec["output_path"].parent.mkdir(parents=True, exist_ok=True)
    adata.write_h5ad(spec["output_path"])
    return _build_record_from_output(spec)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--dataset",
        choices=["all"] + [spec["dataset_id"] for spec in DATASETS],
        default="all",
        help="Prepare one reference dataset or all of them.",
    )
    parser.add_argument(
        "--force",
        action="store_true",
        help="Recompute even if the standardized output already exists.",
    )
    args = parser.parse_args()

    selected = DATASETS if args.dataset == "all" else [spec for spec in DATASETS if spec["dataset_id"] == args.dataset]
    records = [_prepare_one(spec, force=args.force) for spec in selected]

    payload = {"selected_datasets": records}
    if args.dataset == "all":
        MANIFEST_PATH.write_text(json.dumps(payload, ensure_ascii=True, indent=2), encoding="utf-8")
        print(f"Wrote reference dataset manifest: {MANIFEST_PATH}")
    else:
        print(json.dumps(payload, ensure_ascii=True, indent=2))

    for record in records:
        print(
            f"{record['dataset_id']}: {record['n_obs']} obs, "
            f"{record['selected_coordinate']}, "
            f"{record['annotation_level_count']} annotation levels"
        )


if __name__ == "__main__":
    main()
