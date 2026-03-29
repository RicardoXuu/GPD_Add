from __future__ import annotations

import json
import uuid
from datetime import datetime, timezone
from pathlib import Path

import anndata as ad
import h5py
import numpy as np
import pandas as pd
import scanpy as sc
import scipy.sparse as sp

from .gpd_reference import get_program_gene_weights, get_program_summary, list_program_summaries
from .paths import DATA_ROOT


UPLOAD_DIR = DATA_ROOT / "uploads"
EXPRESSION_RUN_DIR = DATA_ROOT / "derived" / "expression_runs"
PLOT_POINT_LIMIT = 20000
PROGRAM_CACHE_FILENAME = "program_scores.h5"
PREPARE_META_FILENAME = "prepare.json"
INSPECT_FILENAME = "inspect.json"
SCORE_TRANSFORM = "X-count-like|scanpy.normalize_total(target_sum=1e4)+log1p"


def ensure_expression_dirs() -> None:
    UPLOAD_DIR.mkdir(parents=True, exist_ok=True)
    EXPRESSION_RUN_DIR.mkdir(parents=True, exist_ok=True)


def _utc_timestamp() -> str:
    return datetime.now(timezone.utc).replace(microsecond=0).isoformat()


def _build_upload_id() -> str:
    return uuid.uuid4().hex[:12]


def _run_dir(upload_id: str) -> Path:
    return EXPRESSION_RUN_DIR / upload_id


def _inspect_path(upload_id: str) -> Path:
    return _run_dir(upload_id) / INSPECT_FILENAME


def _prepare_meta_path(upload_id: str) -> Path:
    return _run_dir(upload_id) / PREPARE_META_FILENAME


def _cache_path(upload_id: str) -> Path:
    return _run_dir(upload_id) / PROGRAM_CACHE_FILENAME


def _load_adata(upload_path: Path) -> ad.AnnData:
    return ad.read_h5ad(upload_path)


def _find_upload_path(upload_id: str) -> Path:
    upload_matches = sorted(UPLOAD_DIR.glob(f"{upload_id}.*"))
    if not upload_matches:
        raise FileNotFoundError(f"Upload not found for id {upload_id}.")
    return upload_matches[0]


def _available_coordinate_keys(adata: ad.AnnData) -> list[str]:
    keys = []
    if "spatial" in adata.obsm:
        keys.append("spatial")
    if "X_umap" in adata.obsm:
        keys.append("X_umap")
    return keys


def _expression_matrix_bundle(adata: ad.AnnData) -> tuple[sp.spmatrix | np.ndarray, pd.Index, str]:
    matrix = adata.X
    if not _matrix_looks_like_counts(matrix):
        raise ValueError(
            "The uploaded dataset does not expose a count-like matrix in `adata.X`. "
            "Store the unnormalized expression matrix in `adata.X` before scoring program expression."
        )
    return matrix, adata.var_names, "X"


def _normalized_score_matrix(matrix: sp.spmatrix | np.ndarray) -> sp.spmatrix | np.ndarray:
    matrix_min = float(matrix.min()) if hasattr(matrix, "min") else float(np.min(matrix))
    if matrix_min < 0:
        raise ValueError(
            "The selected scoring matrix contains negative values. "
            "Program scoring requires an unnormalized non-negative count matrix in `adata.X`."
        )

    if sp.issparse(matrix):
        working_matrix = matrix.tocsr(copy=True).astype(np.float32)
    else:
        working_matrix = np.asarray(matrix, dtype=np.float32).copy()

    working_adata = ad.AnnData(X=working_matrix)
    sc.pp.normalize_total(working_adata, target_sum=1e4)
    sc.pp.log1p(working_adata)
    return working_adata.X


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


def _resolve_coordinate_from_names(available: list[str], selected: str, preference: str | None = None) -> str:
    if preference == "spatial" and "spatial" in available:
        return "spatial"
    if preference == "umap" and "X_umap" in available:
        return "X_umap"
    if selected in available:
        return selected
    if "spatial" in available:
        return "spatial"
    if "X_umap" in available:
        return "X_umap"
    raise ValueError("No supported cached coordinate is available.")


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


def _annotation_cache_payload(adata: ad.AnnData) -> tuple[np.ndarray | None, list[str] | None]:
    resolved = _annotation_series(adata)
    if resolved is None:
        return None, None

    _, column = resolved
    codes = column.cat.codes.to_numpy(dtype=np.int32, copy=True)
    labels = [str(item) for item in column.cat.categories]
    return codes, labels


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
        "score_transform": SCORE_TRANSFORM,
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
    run_dir = _run_dir(resolved_upload_id)
    run_dir.mkdir(parents=True, exist_ok=True)
    _inspect_path(resolved_upload_id).write_text(json.dumps(payload, ensure_ascii=True), encoding="utf-8")
    return payload


def _load_inspect_payload(upload_id: str) -> dict | None:
    path = _inspect_path(upload_id)
    if not path.exists():
        return None
    return json.loads(path.read_text(encoding="utf-8"))


def _save_prepare_meta(upload_id: str, payload: dict) -> None:
    _run_dir(upload_id).mkdir(parents=True, exist_ok=True)
    _prepare_meta_path(upload_id).write_text(json.dumps(payload, ensure_ascii=True), encoding="utf-8")


def load_prepare_meta(upload_id: str) -> dict | None:
    path = _prepare_meta_path(upload_id)
    if not path.exists():
        return None
    return json.loads(path.read_text(encoding="utf-8"))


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


def _resolve_program_genes(
    program_id: str,
    var_names: pd.Index,
    exact_lookup: dict[str, int] | None = None,
    upper_lookup: dict[str, int] | None = None,
) -> tuple[list[int], np.ndarray, list[dict], dict]:
    genes = get_program_gene_weights(program_id)
    if not genes:
        return [], np.asarray([], dtype=float), [], {
            "matched_gene_count": 0,
            "candidate_gene_count": 0,
            "exact_matches": 0,
            "uppercase_matches": 0,
        }

    if exact_lookup is None or upper_lookup is None:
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

    weights_array = np.asarray(weights, dtype=float)
    if matched_rows:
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
    if not column_indices:
        if sp.issparse(matrix):
            return np.zeros(matrix.shape[0], dtype=float)
        return np.zeros(np.asarray(matrix).shape[0], dtype=float)

    if sp.issparse(matrix):
        matrix = matrix.tocsr()
        score = matrix[:, column_indices].dot(weights)
        return np.asarray(score).ravel()

    dense = np.asarray(matrix)
    return dense[:, column_indices].dot(weights)


def _build_plot_payload_from_arrays(
    coords: np.ndarray,
    coordinate_key: str,
    scores: np.ndarray,
    annotation_codes: np.ndarray | None = None,
    annotation_labels: list[str] | None = None,
) -> dict:
    if coords.ndim != 2 or coords.shape[1] < 2:
        raise ValueError(f"{coordinate_key} exists but is not a 2D coordinate matrix.")

    points = pd.DataFrame({
        "x": coords[:, 0].astype(float),
        "y": coords[:, 1].astype(float),
        "score": scores.astype(float),
    })

    if (
        annotation_codes is not None
        and annotation_labels is not None
        and len(annotation_codes) == len(points)
    ):
        resolved_annotations: list[str | None] = []
        for code in annotation_codes.astype(int):
            if 0 <= code < len(annotation_labels):
                resolved_annotations.append(str(annotation_labels[code]))
            else:
                resolved_annotations.append(None)
        points["annotation"] = resolved_annotations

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


def _build_annotation_score_summary_from_cache(
    scores: np.ndarray,
    annotation_codes: np.ndarray | None,
    annotation_labels: list[str] | None,
) -> list[dict]:
    if annotation_codes is None or annotation_labels is None:
        return []

    frame = pd.DataFrame(
        {
            "annotation_code": annotation_codes.astype(int),
            "score": scores.astype(float),
        }
    )
    frame = frame.loc[frame["annotation_code"] >= 0].copy()
    if frame.empty:
        return []

    summary = (
        frame.groupby("annotation_code", sort=False)
        .agg(n_obs=("score", "size"), mean_score=("score", "mean"), median_score=("score", "median"))
        .reset_index()
    )
    summary["annotation"] = summary["annotation_code"].map(lambda code: annotation_labels[int(code)])
    summary = summary.sort_values(["mean_score", "n_obs", "annotation"], ascending=[False, False, True])
    return summary[["annotation", "n_obs", "mean_score", "median_score"]].head(20).round(
        {"mean_score": 6, "median_score": 6}
    ).to_dict(orient="records")


def _public_prepare_summary(meta: dict) -> dict:
    return {
        "upload_id": meta["upload_id"],
        "prepared_at": meta["prepared_at"],
        "cache_status": meta["cache_status"],
        "program_count": meta["program_count"],
        "ready_program_count": meta["ready_program_count"],
        "empty_match_program_count": meta["empty_match_program_count"],
        "missing_weight_program_count": meta["missing_weight_program_count"],
        "dataset_summary": meta["dataset_summary"],
    }


def prepare_expression_cache(upload_id: str, force: bool = False) -> dict:
    ensure_expression_dirs()
    run_dir = _run_dir(upload_id)
    run_dir.mkdir(parents=True, exist_ok=True)
    cache_path = _cache_path(upload_id)
    meta_path = _prepare_meta_path(upload_id)

    if not force and cache_path.exists() and meta_path.exists():
        cached_meta = load_prepare_meta(upload_id)
        if (
            cached_meta is not None
            and cached_meta.get("dataset_summary", {}).get("score_transform") == SCORE_TRANSFORM
        ):
            return _public_prepare_summary(cached_meta)

    upload_path = _find_upload_path(upload_id)
    inspect_payload = _load_inspect_payload(upload_id)
    if inspect_payload is None:
        inspect_payload = inspect_existing_h5ad(upload_path, filename=upload_path.name, upload_id=upload_id)

    adata = _load_adata(upload_path)
    base_matrix, var_names, matrix_source = _expression_matrix_bundle(adata)
    matrix = _normalized_score_matrix(base_matrix)
    available_coordinates = _available_coordinate_keys(adata)
    default_coordinate = _resolve_coordinate_key(adata, preference=None)
    annotation_codes, annotation_labels = _annotation_cache_payload(adata)
    exact_lookup, upper_lookup = _build_gene_lookup(var_names)

    program_summaries = list_program_summaries()
    program_ids = [program["program_id"] for program in program_summaries]
    n_programs = len(program_ids)
    n_obs = int(adata.n_obs)

    string_dtype = h5py.string_dtype(encoding="utf-8")
    with h5py.File(cache_path, "w") as handle:
        scores_ds = handle.create_dataset(
            "scores",
            shape=(n_programs, n_obs),
            dtype="float32",
            chunks=(1, max(1, min(n_obs, 2048))),
        )
        coords_group = handle.create_group("coords")
        for key in available_coordinates:
            coords = np.asarray(adata.obsm[key])
            coords_group.create_dataset(key, data=np.asarray(coords[:, :2], dtype=np.float32))
        if annotation_codes is not None and annotation_labels is not None:
            handle.create_dataset("annotation_codes", data=annotation_codes.astype(np.int32))
            handle.create_dataset("annotation_labels", data=np.asarray(annotation_labels, dtype=object), dtype=string_dtype)
        handle.create_dataset("program_ids", data=np.asarray(program_ids, dtype=object), dtype=string_dtype)

        program_records: dict[str, dict] = {}
        ready_program_count = 0
        empty_match_program_count = 0
        missing_weight_program_count = 0

        for program_index, program_id in enumerate(program_ids):
            column_indices, weights, matched_rows, match_info = _resolve_program_genes(
                program_id,
                var_names,
                exact_lookup=exact_lookup,
                upper_lookup=upper_lookup,
            )

            if match_info["candidate_gene_count"] == 0:
                status = "missing_program_genes"
                score_vector = np.zeros(n_obs, dtype=np.float32)
                missing_weight_program_count += 1
            elif match_info["matched_gene_count"] == 0:
                status = "empty_match"
                score_vector = np.zeros(n_obs, dtype=np.float32)
                empty_match_program_count += 1
            else:
                status = "ready"
                score_vector = _compute_score_vector(matrix, column_indices, weights).astype(np.float32)
                ready_program_count += 1

            scores_ds[program_index, :] = score_vector
            program_records[program_id] = {
                "program_index": int(program_index),
                "status": status,
                "gene_match": {
                    **match_info,
                    "matched_genes": matched_rows,
                },
            }

    dataset_summary = {
        **inspect_payload,
        "matrix_source": matrix_source,
        "score_transform": SCORE_TRANSFORM,
        "score_gene_universe": int(len(var_names)),
        "available_coordinates": available_coordinates,
        "selected_coordinate": default_coordinate,
    }
    meta = {
        "upload_id": upload_id,
        "prepared_at": _utc_timestamp(),
        "cache_status": "ready",
        "program_count": n_programs,
        "ready_program_count": ready_program_count,
        "empty_match_program_count": empty_match_program_count,
        "missing_weight_program_count": missing_weight_program_count,
        "dataset_summary": dataset_summary,
        "programs": program_records,
    }
    _save_prepare_meta(upload_id, meta)
    return _public_prepare_summary(meta)


def _load_cached_arrays(upload_id: str, program_index: int, coordinate_key: str) -> tuple[np.ndarray, np.ndarray, np.ndarray | None, list[str] | None]:
    with h5py.File(_cache_path(upload_id), "r") as handle:
        scores = np.asarray(handle["scores"][program_index, :], dtype=float)
        coords = np.asarray(handle["coords"][coordinate_key], dtype=float)
        annotation_codes = np.asarray(handle["annotation_codes"], dtype=np.int32) if "annotation_codes" in handle else None
        annotation_labels = [str(item) for item in handle["annotation_labels"].asstr()[:]] if "annotation_labels" in handle else None
    return scores, coords, annotation_codes, annotation_labels


def get_cached_program_payload(
    upload_id: str,
    program_id: str,
    coordinate_preference: str | None = None,
) -> dict:
    meta = load_prepare_meta(upload_id)
    if meta is None or not _cache_path(upload_id).exists():
        prepare_expression_cache(upload_id, force=False)
        meta = load_prepare_meta(upload_id)
    if meta is None:
        raise FileNotFoundError(f"No prepared program cache is available for upload {upload_id}.")

    program_record = meta["programs"].get(program_id)
    if program_record is None:
        raise FileNotFoundError(f"Program {program_id} is not available in the prepared cache for upload {upload_id}.")

    dataset_summary = dict(meta["dataset_summary"])
    coordinate_key = _resolve_coordinate_from_names(
        dataset_summary.get("available_coordinates", []),
        dataset_summary.get("selected_coordinate", ""),
        preference=coordinate_preference,
    )
    dataset_summary["selected_coordinate"] = coordinate_key

    scores, coords, annotation_codes, annotation_labels = _load_cached_arrays(
        upload_id,
        int(program_record["program_index"]),
        coordinate_key,
    )
    annotation_score_summary = _build_annotation_score_summary_from_cache(scores, annotation_codes, annotation_labels)
    plot_payload = _build_plot_payload_from_arrays(
        coords,
        coordinate_key,
        scores,
        annotation_codes=annotation_codes,
        annotation_labels=annotation_labels,
    )
    program_summary = get_program_summary(program_id) or {"program_id": program_id}

    return {
        "upload_id": upload_id,
        "program_id": program_id,
        "cache_status": program_record["status"],
        "program_summary": {
            "program_id": program_summary.get("program_id", program_id),
            "annotation": program_summary.get("annotation", ""),
            "category": program_summary.get("category", ""),
            "cell_type_group": program_summary.get("cell_type_group", ""),
            "annotation_summary": program_summary.get("annotation_summary", {}),
        },
        "dataset_summary": dataset_summary,
        "gene_match": program_record["gene_match"],
        "score_summary": {
            "mean_score": float(np.mean(scores)),
            "median_score": float(np.median(scores)),
            "max_score": float(np.max(scores)),
            "min_score": float(np.min(scores)),
        },
        "annotation_score_summary": annotation_score_summary,
        "plot_payload": plot_payload,
    }


def score_uploaded_h5ad(upload_id: str, program_id: str, coordinate_preference: str | None = None) -> dict:
    prepare_expression_cache(upload_id, force=False)
    return get_cached_program_payload(upload_id, program_id, coordinate_preference=coordinate_preference)
