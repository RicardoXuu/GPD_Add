#!/usr/bin/env python3

from __future__ import annotations

import shutil
import sys
from pathlib import Path

import anndata as ad
import numpy as np
import pandas as pd
import scanpy as sc
import scipy.sparse as sp
from pandas.api.types import CategoricalDtype

ROOT = Path(__file__).resolve().parents[2]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from web_design.backend.app.services.expression import (  # noqa: E402
    UPLOAD_DIR,
    ensure_expression_dirs,
    get_cached_program_payload,
    inspect_existing_h5ad,
    prepare_expression_cache,
)


RAW_DIR = ROOT / "web_design" / "data" / "reference" / "expression" / "raw"
PROCESSED_DIR = ROOT / "web_design" / "data" / "reference" / "expression" / "processed"
RAW_PATH = RAW_DIR / "GSM6416058_RNA_PBMC.h5ad"
PROCESSED_PATH = PROCESSED_DIR / "GSM6416058_RNA_PBMC_demo.h5ad"
UPLOAD_ID = "demo_pbmc_gsm6416058"
UPLOAD_PATH = UPLOAD_DIR / f"{UPLOAD_ID}.h5ad"
CHECK_PROGRAMS = ["M0001", "M0011"]
ANNOTATION_COLUMN = "cell_type"
TARGET_CELLS = 9000
RANDOM_SEED = 20260329


def _clean_annotation(series: pd.Series) -> pd.Series:
    cleaned = series.astype("string")
    cleaned = cleaned.replace({"nan": pd.NA, "None": pd.NA, "NA": pd.NA, "": pd.NA})
    return cleaned


def _allocate_per_group(counts: pd.Series, target_n: int) -> pd.Series:
    if target_n >= int(counts.sum()):
        return counts.copy()

    exact = counts / float(counts.sum()) * target_n
    alloc = np.floor(exact).astype(int)
    alloc[alloc <= 0] = 1
    alloc = np.minimum(alloc, counts)

    current = int(alloc.sum())
    if current < target_n:
        remainder = exact - alloc
        for label in remainder.sort_values(ascending=False).index:
            if current >= target_n:
                break
            if alloc[label] < counts[label]:
                alloc[label] += 1
                current += 1
    elif current > target_n:
        remainder = exact - alloc
        for label in remainder.sort_values().index:
            if current <= target_n:
                break
            if alloc[label] > 1:
                alloc[label] -= 1
                current -= 1

    if int(alloc.sum()) != target_n:
        for label in counts.sort_values(ascending=False).index:
            if int(alloc.sum()) >= target_n:
                break
            if alloc[label] < counts[label]:
                alloc[label] += 1
        for label in counts.sort_values(ascending=False).index[::-1]:
            if int(alloc.sum()) <= target_n:
                break
            if alloc[label] > 1:
                alloc[label] -= 1

    return alloc


def _stratified_subset_obs(backed: ad.AnnData, target_n: int) -> list[str]:
    annotation = _clean_annotation(backed.obs[ANNOTATION_COLUMN])
    keep = annotation.notna()
    labels = annotation.loc[keep]
    counts = labels.value_counts().sort_index()
    allocation = _allocate_per_group(counts, min(target_n, int(counts.sum())))
    rng = np.random.default_rng(RANDOM_SEED)

    selected: list[str] = []
    label_frame = pd.DataFrame({"annotation": labels.astype(str)}, index=labels.index)
    for label, n_take in allocation.items():
        group_obs = label_frame.index[label_frame["annotation"] == label].to_numpy()
        if n_take >= len(group_obs):
            chosen = group_obs
        else:
            chosen = rng.choice(group_obs, size=int(n_take), replace=False)
        selected.extend(chosen.tolist())
    rng.shuffle(selected)
    return selected


def _matrix_looks_like_counts(matrix: sp.spmatrix | np.ndarray, sample_size: int = 50000, tol: float = 1e-6) -> bool:
    if sp.issparse(matrix):
        data = np.asarray(matrix.data, dtype=np.float64)
        if data.size == 0:
            return True
        if float(data.min()) < 0:
            return False
        sample = data
    else:
        dense = np.asarray(matrix, dtype=np.float64)
        if dense.size == 0:
            return True
        if float(dense.min()) < 0:
            return False
        sample = dense.ravel()

    nonzero = sample[sample != 0]
    if nonzero.size == 0:
        return True
    if nonzero.size > sample_size:
        step = max(1, nonzero.size // sample_size)
        nonzero = nonzero[::step][:sample_size]
    return bool(np.max(np.abs(nonzero - np.round(nonzero))) <= tol)


def _compute_umap_from_counts(adata: ad.AnnData) -> np.ndarray:
    work = adata.copy()
    sc.pp.normalize_total(work, target_sum=1e4)
    sc.pp.log1p(work)
    sc.pp.highly_variable_genes(work, n_top_genes=3000, flavor="seurat")
    if "highly_variable" in work.var:
        keep = work.var["highly_variable"].to_numpy(dtype=bool)
        if int(keep.sum()) > 0:
            work = work[:, keep].copy()
    sc.pp.scale(work, max_value=10)
    sc.tl.pca(work, svd_solver="arpack")
    sc.pp.neighbors(work, n_neighbors=15, n_pcs=min(30, work.obsm["X_pca"].shape[1]))
    sc.tl.umap(work)
    return np.asarray(work.obsm["X_umap"], dtype=np.float32)


def _standardize_demo_adata(adata: ad.AnnData) -> ad.AnnData:
    annotation = _clean_annotation(adata.obs[ANNOTATION_COLUMN])
    keep = annotation.notna().to_numpy()
    adata = adata[keep].copy()
    annotation = annotation.loc[annotation.notna()].astype("category")
    if not isinstance(annotation.dtype, CategoricalDtype):
        annotation = annotation.astype("category")
    adata.obs["annotation"] = annotation

    if not _matrix_looks_like_counts(adata.X):
        raise ValueError(
            "The selected PBMC demo source does not store a count-like matrix in `adata.X`; it cannot be used as the default expression demo."
        )

    if "X_umap" not in adata.obsm:
        adata.obsm["X_umap"] = _compute_umap_from_counts(adata)

    adata.uns["gpd_demo_annotation_note"] = (
        "This bundled demo uses a stratified 9,000-cell subset from `GSM6416058_RNA_PBMC.h5ad`. "
        "The displayed `annotation` column is copied from the source `cell_type` labels, and `adata.X` keeps the source count matrix."
    )
    adata.uns["gpd_demo_source"] = "GSE210065 / GSM6416058_RNA_PBMC.h5ad"
    return adata


def prepare_demo_file() -> Path:
    if not RAW_PATH.exists():
        raise FileNotFoundError(f"Raw labeled PBMC source file is missing: {RAW_PATH}")

    PROCESSED_DIR.mkdir(parents=True, exist_ok=True)
    backed = ad.read_h5ad(RAW_PATH, backed="r")
    if ANNOTATION_COLUMN not in backed.obs:
        raise ValueError(f"{RAW_PATH.name} does not contain the expected `{ANNOTATION_COLUMN}` column.")

    selected_obs = _stratified_subset_obs(backed, TARGET_CELLS)
    adata = backed[selected_obs].to_memory()
    backed.file.close()

    adata.var_names_make_unique()
    adata.obs_names_make_unique()
    adata = _standardize_demo_adata(adata)
    adata.write_h5ad(PROCESSED_PATH)
    return PROCESSED_PATH


def publish_demo_upload(prepared_path: Path) -> Path:
    ensure_expression_dirs()
    shutil.copy2(prepared_path, UPLOAD_PATH)
    return UPLOAD_PATH


def main() -> None:
    prepared_path = prepare_demo_file()
    upload_path = publish_demo_upload(prepared_path)
    inspect_payload = inspect_existing_h5ad(upload_path, filename=prepared_path.name, upload_id=UPLOAD_ID)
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
