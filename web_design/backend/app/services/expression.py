from __future__ import annotations

import json
import uuid
from pathlib import Path

import anndata as ad
import numpy as np
import pandas as pd
import scipy.sparse as sp

from .gpd_reference import get_program_gene_weights, get_program_summary
from .paths import DATA_ROOT


UPLOAD_DIR = DATA_ROOT / "uploads"
EXPRESSION_RUN_DIR = DATA_ROOT / "derived" / "expression_runs"
PLOT_POINT_LIMIT = 20000


def ensure_expression_dirs() -> None:
    UPLOAD_DIR.mkdir(parents=True, exist_ok=True)
    EXPRESSION_RUN_DIR.mkdir(parents=True, exist_ok=True)


def _build_upload_id() -> str:
    return uuid.uuid4().hex[:12]


def _load_adata(upload_path: Path) -> ad.AnnData:
    return ad.read_h5ad(upload_path)


def _available_coordinate_keys(adata: ad.AnnData) -> list[str]:
    keys = []
    if "spatial" in adata.obsm:
        keys.append("spatial")
    if "X_umap" in adata.obsm:
        keys.append("X_umap")
    return keys


def _expression_matrix_bundle(adata: ad.AnnData) -> tuple[sp.spmatrix | np.ndarray, pd.Index, str]:
    if adata.raw is not None:
        raw_matrix = adata.raw.X
        raw_rows = raw_matrix.shape[0]
        if raw_rows == adata.n_obs:
            return raw_matrix, adata.raw.var_names, "raw"
    return adata.X, adata.var_names, "X"


def _resolve_coordinate_key(adata: ad.AnnData, preference: str | None = None) -> str:
    available = _available_coordinate_keys(adata)
    if not available:
        raise ValueError("Neither `spatial` nor `X_umap` was found in adata.obsm.")

    if preference == "spatial" and "spatial" in adata.obsm:
        return "spatial"
    if preference == "umap" and "X_umap" in adata.obsm:
        return "X_umap"
    if "spatial" in adata.obsm:
        return "spatial"
    return "X_umap"


def _annotation_series(adata: ad.AnnData) -> tuple[str, pd.Series] | None:
    if "annotation" not in adata.obs:
        return None

    column = adata.obs["annotation"]
    if pd.api.types.is_categorical_dtype(column):
        return "annotation", column
    if pd.api.types.is_object_dtype(column) or pd.api.types.is_string_dtype(column):
        return "annotation", column.astype("category")
    return None


def _annotation_summary(adata: ad.AnnData) -> dict | None:
    resolved = _annotation_series(adata)
    if resolved is None:
        return None

    column_name, column = resolved
    return {
        "column": column_name,
        "category_count": int(len(column.cat.categories)),
        "categories_preview": [str(item) for item in list(column.cat.categories[:12])],
    }


def _metadata_payload(
    adata: ad.AnnData,
    upload_id: str,
    filename: str,
    coordinate_key: str,
    matrix_source: str,
    var_names: pd.Index,
) -> dict:
    return {
        "upload_id": upload_id,
        "filename": filename,
        "n_obs": int(adata.n_obs),
        "n_vars": int(adata.n_vars),
        "matrix_source": matrix_source,
        "score_gene_universe": int(len(var_names)),
        "available_coordinates": _available_coordinate_keys(adata),
        "selected_coordinate": coordinate_key,
        "annotation": _annotation_summary(adata),
        "annotation_note": str(adata.uns.get("gpd_demo_annotation_note", "")).strip() or None,
        "var_name_preview": [str(item) for item in list(var_names[:12])],
    }


def save_upload(file_bytes: bytes, filename: str) -> Path:
    ensure_expression_dirs()
    upload_id = _build_upload_id()
    suffix = Path(filename).suffix or ".h5ad"
    target = UPLOAD_DIR / f"{upload_id}{suffix}"
    target.write_bytes(file_bytes)
    return target


def inspect_uploaded_h5ad(file_bytes: bytes, filename: str) -> dict:
    upload_path = save_upload(file_bytes, filename)
    return inspect_existing_h5ad(upload_path, filename=filename, upload_id=upload_path.stem)


def inspect_existing_h5ad(upload_path: Path, filename: str | None = None, upload_id: str | None = None) -> dict:
    adata = _load_adata(upload_path)
    coordinate_key = _resolve_coordinate_key(adata, preference=None)
    _, var_names, matrix_source = _expression_matrix_bundle(adata)
    resolved_upload_id = upload_id or upload_path.stem
    payload = _metadata_payload(
        adata,
        resolved_upload_id,
        filename or upload_path.name,
        coordinate_key,
        matrix_source,
        var_names,
    )
    run_dir = EXPRESSION_RUN_DIR / resolved_upload_id
    run_dir.mkdir(parents=True, exist_ok=True)
    (run_dir / "inspect.json").write_text(json.dumps(payload, ensure_ascii=True), encoding="utf-8")
    return payload


def _build_gene_lookup(var_names: pd.Index) -> tuple[dict[str, int], dict[str, int]]:
    exact = {}
    upper = {}
    duplicate_upper = set()

    for index, value in enumerate(var_names.astype(str)):
        exact[value] = index
        key = value.upper()
        if key in upper:
            duplicate_upper.add(key)
        else:
            upper[key] = index

    for key in duplicate_upper:
        upper.pop(key, None)

    return exact, upper


def _resolve_program_genes(program_id: str, var_names: pd.Index) -> tuple[list[int], np.ndarray, list[dict], dict]:
    genes = get_program_gene_weights(program_id)
    if not genes:
        raise ValueError(f"No gene weights were found for {program_id}.")

    exact_lookup, upper_lookup = _build_gene_lookup(var_names)
    matched_rows: list[dict] = []
    indices: list[int] = []
    weights: list[float] = []
    exact_matches = 0
    uppercase_matches = 0

    for row in genes:
        symbol = row["symbol"]
        if symbol in exact_lookup:
            column_index = exact_lookup[symbol]
            exact_matches += 1
        elif symbol.upper() in upper_lookup:
            column_index = upper_lookup[symbol.upper()]
            uppercase_matches += 1
        else:
            continue

        indices.append(column_index)
        weights.append(float(row["sample_num"]))
        matched_rows.append(
            {
                "symbol": symbol,
                "rank": int(row["rank"]),
                "sample_num": float(row["sample_num"]),
                "degree": float(row["degree"]),
                "matched_var_name": str(var_names[column_index]),
            }
        )

    if not matched_rows:
        raise ValueError(f"None of the top program genes for {program_id} matched adata.var_names.")

    weights_array = np.asarray(weights, dtype=float)
    if float(weights_array.sum()) <= 0:
        weights_array = np.ones_like(weights_array) / len(weights_array)
    else:
        weights_array = weights_array / float(weights_array.sum())

    match_info = {
        "matched_gene_count": len(matched_rows),
        "candidate_gene_count": len(genes),
        "exact_matches": exact_matches,
        "uppercase_matches": uppercase_matches,
    }
    return indices, weights_array, matched_rows, match_info


def _compute_score_vector(matrix: sp.spmatrix | np.ndarray, column_indices: list[int], weights: np.ndarray) -> np.ndarray:
    if sp.issparse(matrix):
        matrix = matrix.tocsr()
        score = matrix[:, column_indices].dot(weights)
        return np.asarray(score).ravel()

    dense = np.asarray(matrix)
    return dense[:, column_indices].dot(weights)


def _build_plot_payload(
    adata: ad.AnnData,
    coordinate_key: str,
    scores: np.ndarray,
    annotation_available: bool,
) -> dict:
    coords = np.asarray(adata.obsm[coordinate_key])
    if coords.ndim != 2 or coords.shape[1] < 2:
        raise ValueError(f"{coordinate_key} exists but is not a 2D coordinate matrix.")

    points = pd.DataFrame(
        {
            "x": coords[:, 0].astype(float),
            "y": coords[:, 1].astype(float),
            "score": scores.astype(float),
        }
    )

    if annotation_available:
        points["annotation"] = adata.obs["annotation"].astype(str).values

    downsampled = False
    if len(points) > PLOT_POINT_LIMIT:
        downsampled = True
        step = max(1, len(points) // PLOT_POINT_LIMIT)
        points = points.iloc[::step, :].reset_index(drop=True)

    return {
        "coordinate_key": coordinate_key,
        "point_count": int(len(points)),
        "downsampled": downsampled,
        "score_min": float(np.min(scores)),
        "score_max": float(np.max(scores)),
        "points": points.round({"x": 4, "y": 4, "score": 6}).to_dict(orient="records"),
    }


def _build_annotation_score_summary(adata: ad.AnnData, scores: np.ndarray) -> list[dict]:
    resolved = _annotation_series(adata)
    if resolved is None:
        return []

    _, annotation_series = resolved
    frame = pd.DataFrame(
        {
            "annotation": annotation_series.astype(str).values,
            "score": scores.astype(float),
        }
    )
    summary = (
        frame.groupby("annotation", sort=False)
        .agg(n_obs=("score", "size"), mean_score=("score", "mean"), median_score=("score", "median"))
        .reset_index()
        .sort_values(["mean_score", "n_obs", "annotation"], ascending=[False, False, True])
    )
    return summary.head(20).round({"mean_score": 6, "median_score": 6}).to_dict(orient="records")


def score_uploaded_h5ad(upload_id: str, program_id: str, coordinate_preference: str | None = None) -> dict:
    upload_matches = list(UPLOAD_DIR.glob(f"{upload_id}.*"))
    if not upload_matches:
        raise FileNotFoundError(f"Upload not found for id {upload_id}.")

    upload_path = upload_matches[0]
    adata = _load_adata(upload_path)
    coordinate_key = _resolve_coordinate_key(adata, preference=coordinate_preference)
    matrix, var_names, matrix_source = _expression_matrix_bundle(adata)
    column_indices, weights, matched_rows, match_info = _resolve_program_genes(program_id, var_names)
    scores = _compute_score_vector(matrix, column_indices, weights)
    program_summary = get_program_summary(program_id) or {"program_id": program_id}
    annotation_available = _annotation_summary(adata) is not None

    payload = {
        "upload_id": upload_id,
        "program_id": program_id,
        "program_summary": {
            "program_id": program_summary.get("program_id", program_id),
            "annotation": program_summary.get("annotation", ""),
            "category": program_summary.get("category", ""),
            "cell_type_group": program_summary.get("cell_type_group", ""),
            "annotation_summary": program_summary.get("annotation_summary", {}),
        },
        "dataset_summary": _metadata_payload(
            adata,
            upload_id,
            upload_path.name,
            coordinate_key,
            matrix_source,
            var_names,
        ),
        "gene_match": {
            **match_info,
            "matched_genes": matched_rows,
        },
        "score_summary": {
            "mean_score": float(np.mean(scores)),
            "median_score": float(np.median(scores)),
            "max_score": float(np.max(scores)),
            "min_score": float(np.min(scores)),
        },
        "annotation_score_summary": _build_annotation_score_summary(adata, scores),
        "plot_payload": _build_plot_payload(adata, coordinate_key, scores, annotation_available),
    }

    run_dir = EXPRESSION_RUN_DIR / upload_id
    run_dir.mkdir(parents=True, exist_ok=True)
    (run_dir / f"{program_id}.json").write_text(json.dumps(payload, ensure_ascii=True), encoding="utf-8")
    return payload
