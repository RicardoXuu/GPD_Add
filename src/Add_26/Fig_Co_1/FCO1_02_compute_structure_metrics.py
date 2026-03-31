#!/usr/bin/env python3
# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - 运行方式：`python src/Add_26/Fig_Co_1/FCO1_02_compute_structure_metrics.py`
# - 依赖包：anndata, joblib, numpy, pandas, scikit-learn, umap-learn
# - 主要输入：
#   - `results/Add_26/Fig_Co_1/fco1_module_space.h5ad`
# - 主要输出：
#   - `results/Add_26/Fig_Co_1/fco1_*_umap.tsv`
#   - `results/Add_26/Fig_Co_1/fco1_program_metrics.tsv`
#   - `results/Add_26/Fig_Co_1/fco1_subset_summary.tsv`
#   - `results/Add_26/Fig_Co_1/fco1_global_program_centroids.tsv`
#   - `results/Add_26/Fig_Co_1/fco1_assigned_svd.joblib`
#   - `results/Add_26/Fig_Co_1/fco1_global_assigned_umap.joblib`

from __future__ import annotations

import argparse
from pathlib import Path

import anndata as ad
import joblib
import numpy as np
import pandas as pd
from sklearn.decomposition import TruncatedSVD
from sklearn.neighbors import NearestNeighbors

from fco1_common import (
    first_nonempty,
    normalized_entropy,
    program_short_id,
    result_file,
    write_tsv,
)
import umap


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Compute latent structure metrics and UMAP tables for Add_26 Figure Co 1.")
    parser.add_argument("--input-h5ad", default="results/Add_26/Fig_Co_1/fco1_module_space.h5ad", help="Module-space AnnData path.")
    parser.add_argument("--svd-components", type=int, default=40, help="Latent components used for module representation.")
    parser.add_argument("--random-state", type=int, default=42, help="Random state used for SVD and UMAP.")
    parser.add_argument("--global-neighbors", type=int, default=35, help="Neighbors used for the global assigned-module UMAP.")
    parser.add_argument("--top100-neighbors", type=int, default=30, help="Neighbors used for the top100 UMAP.")
    parser.add_argument("--subset-neighbors", type=int, default=25, help="Neighbors used for EC and gut UMAPs.")
    parser.add_argument("--metric-neighbors", type=int, default=15, help="Neighbors used for purity / mixing metrics.")
    return parser.parse_args()


def fit_latent_svd(matrix, n_components: int, random_state: int) -> tuple[TruncatedSVD, np.ndarray]:
    max_components = max(2, min(n_components, matrix.shape[1] - 1, matrix.shape[0] - 1))
    svd = TruncatedSVD(n_components=max_components, random_state=random_state)
    latent = svd.fit_transform(matrix)
    return svd, latent


def fit_umap(latent: np.ndarray, n_neighbors: int, random_state: int, min_dist: float) -> tuple[umap.UMAP, np.ndarray]:
    if latent.shape[0] < 3:
        raise ValueError("Need at least three observations to fit UMAP.")
    model = umap.UMAP(
        n_components=2,
        metric="cosine",
        random_state=random_state,
        n_neighbors=max(2, min(n_neighbors, latent.shape[0] - 1)),
        min_dist=min_dist,
        low_memory=True,
    )
    embedding = model.fit_transform(latent)
    return model, embedding


def compute_neighbor_metrics(
    latent: np.ndarray,
    program_ids: np.ndarray,
    collections: np.ndarray,
    tissues: np.ndarray,
    n_neighbors: int,
) -> dict[str, np.ndarray]:
    if latent.shape[0] < 3:
        zeros = np.zeros(latent.shape[0], dtype=float)
        return {
            "same_program_neighbor_fraction": zeros.copy(),
            "collection_neighbor_entropy_norm": zeros.copy(),
            "tissue_neighbor_entropy_norm": zeros.copy(),
        }

    model = NearestNeighbors(
        n_neighbors=max(2, min(n_neighbors + 1, latent.shape[0])),
        metric="cosine",
        algorithm="auto",
        n_jobs=-1,
    )
    model.fit(latent)
    indices = model.kneighbors(return_distance=False)
    neighbor_idx = indices[:, 1:]

    neighbor_programs = program_ids[neighbor_idx]
    neighbor_collections = collections[neighbor_idx]
    neighbor_tissues = tissues[neighbor_idx]

    same_program = (neighbor_programs == program_ids[:, None]).mean(axis=1)
    collection_entropy = np.asarray([normalized_entropy(row) for row in neighbor_collections], dtype=float)
    tissue_entropy = np.asarray([normalized_entropy(row) for row in neighbor_tissues], dtype=float)

    return {
        "same_program_neighbor_fraction": same_program,
        "collection_neighbor_entropy_norm": collection_entropy,
        "tissue_neighbor_entropy_norm": tissue_entropy,
    }


def build_program_metrics(subset_df: pd.DataFrame, subset_name: str, latent_cols: list[str]) -> pd.DataFrame:
    agg_map: dict[str, tuple[str, object]] = {
        "program_short_id": ("program_short_id", lambda values: first_nonempty(values, "NA")),
        "category_clean": ("category_clean", lambda values: first_nonempty(values, "Unresolved")),
        "broad_category": ("broad_category", lambda values: first_nonempty(values, "Unresolved")),
        "dominant_program_tissue": ("dominant_program_tissue", lambda values: first_nonempty(values, "")),
        "n_modules": ("program_id", "size"),
        "n_networks": ("network", "nunique"),
        "n_collections": ("collection", "nunique"),
        "n_tissues": ("tissue", "nunique"),
        "collection_entropy_norm": ("collection", normalized_entropy),
        "tissue_entropy_norm": ("tissue", normalized_entropy),
        "mean_same_program_neighbor_fraction": ("same_program_neighbor_fraction", "mean"),
        "mean_collection_neighbor_entropy_norm": ("collection_neighbor_entropy_norm", "mean"),
        "mean_tissue_neighbor_entropy_norm": ("tissue_neighbor_entropy_norm", "mean"),
        "umap1": ("umap1", "median"),
        "umap2": ("umap2", "median"),
        "is_top100_program": ("is_top100_program", "max"),
    }
    for column in latent_cols:
        agg_map[column] = (column, "mean")

    program_metrics = (
        subset_df.groupby("program_id", as_index=False, observed=False)
        .agg(**agg_map)
        .sort_values(["n_modules", "program_id"], ascending=[False, True])
        .reset_index(drop=True)
    )
    program_metrics.insert(0, "subset", subset_name)
    return program_metrics


def build_subset_summary(
    subset_name: str,
    subset_df: pd.DataFrame,
    program_metrics: pd.DataFrame,
) -> dict[str, object]:
    return {
        "subset": subset_name,
        "n_modules": int(len(subset_df)),
        "n_programs": int(subset_df["program_id"].nunique()),
        "mean_same_program_neighbor_fraction": float(subset_df["same_program_neighbor_fraction"].mean()),
        "mean_collection_neighbor_entropy_norm": float(subset_df["collection_neighbor_entropy_norm"].mean()),
        "mean_tissue_neighbor_entropy_norm": float(subset_df["tissue_neighbor_entropy_norm"].mean()),
        "median_modules_per_program": float(program_metrics["n_modules"].median()),
        "median_program_collection_entropy_norm": float(program_metrics["collection_entropy_norm"].median()),
        "median_program_tissue_entropy_norm": float(program_metrics["tissue_entropy_norm"].median()),
    }


def compute_subset(
    *,
    subset_name: str,
    subset_obs: pd.DataFrame,
    subset_latent: np.ndarray,
    n_neighbors_umap: int,
    metric_neighbors: int,
    random_state: int,
    min_dist: float,
) -> tuple[pd.DataFrame, pd.DataFrame, dict[str, object], umap.UMAP]:
    umap_model, embedding = fit_umap(subset_latent, n_neighbors=n_neighbors_umap, random_state=random_state, min_dist=min_dist)
    frame = subset_obs.copy()
    frame["umap1"] = embedding[:, 0]
    frame["umap2"] = embedding[:, 1]

    latent_cols = [f"svd_{index + 1}" for index in range(subset_latent.shape[1])]
    for index, column in enumerate(latent_cols):
        frame[column] = subset_latent[:, index]

    collections = frame["collection"].astype("string").fillna("").astype(str).to_numpy(dtype=object)
    tissues = frame["tissue"].astype("string").fillna("").astype(str).to_numpy(dtype=object)
    metrics = compute_neighbor_metrics(
        subset_latent,
        frame["program_id"].to_numpy(dtype=object),
        collections,
        tissues,
        n_neighbors=metric_neighbors,
    )
    for column, values in metrics.items():
        frame[column] = values

    program_metrics = build_program_metrics(frame, subset_name, latent_cols)
    subset_summary = build_subset_summary(subset_name, frame, program_metrics)
    return frame, program_metrics, subset_summary, umap_model


def main() -> None:
    args = parse_args()
    input_h5ad = Path(args.input_h5ad)
    print(f"[read] {input_h5ad}")
    adata = ad.read_h5ad(input_h5ad)

    obs = adata.obs.copy()
    assigned_mask = obs["has_program_assignment"].astype(bool).to_numpy()
    assigned_obs = obs.loc[assigned_mask].copy().reset_index(drop=True)
    assigned_matrix = adata.X[assigned_mask]
    print(f"[assigned] modules={assigned_matrix.shape[0]} genes={assigned_matrix.shape[1]}")

    svd_model, latent = fit_latent_svd(assigned_matrix, args.svd_components, args.random_state)
    latent_cols = [f"svd_{index + 1}" for index in range(latent.shape[1])]
    print(f"[svd] latent shape={latent.shape}")

    global_frame, global_program_metrics, global_summary, global_umap_model = compute_subset(
        subset_name="global_assigned",
        subset_obs=assigned_obs,
        subset_latent=latent,
        n_neighbors_umap=args.global_neighbors,
        metric_neighbors=args.metric_neighbors,
        random_state=args.random_state,
        min_dist=0.35,
    )

    top100_mask = global_frame["is_top100_program"].astype(bool).to_numpy()
    endothelial_mask = (global_frame["category_clean"] == "endothelial").to_numpy()
    gut_mask = (global_frame["tissue"] == "gut").to_numpy()

    top100_frame, top100_program_metrics, top100_summary, _ = compute_subset(
        subset_name="top100",
        subset_obs=global_frame.loc[top100_mask].copy().reset_index(drop=True),
        subset_latent=latent[top100_mask],
        n_neighbors_umap=args.top100_neighbors,
        metric_neighbors=args.metric_neighbors,
        random_state=args.random_state,
        min_dist=0.22,
    )

    endothelial_frame, endothelial_program_metrics, endothelial_summary, _ = compute_subset(
        subset_name="endothelial",
        subset_obs=global_frame.loc[endothelial_mask].copy().reset_index(drop=True),
        subset_latent=latent[endothelial_mask],
        n_neighbors_umap=args.subset_neighbors,
        metric_neighbors=args.metric_neighbors,
        random_state=args.random_state,
        min_dist=0.18,
    )

    gut_frame, gut_program_metrics, gut_summary, _ = compute_subset(
        subset_name="gut",
        subset_obs=global_frame.loc[gut_mask].copy().reset_index(drop=True),
        subset_latent=latent[gut_mask],
        n_neighbors_umap=args.subset_neighbors,
        metric_neighbors=args.metric_neighbors,
        random_state=args.random_state,
        min_dist=0.24,
    )

    global_centroids = global_program_metrics.copy()
    latent_centroid_cols = ["subset", "program_id", "program_short_id", "category_clean", "broad_category", "n_modules", "umap1", "umap2"]
    latent_centroid_cols.extend(latent_cols)
    global_centroids = global_centroids[latent_centroid_cols].reset_index(drop=True)

    program_metrics = pd.concat(
        [global_program_metrics, top100_program_metrics, endothelial_program_metrics, gut_program_metrics],
        ignore_index=True,
    )
    subset_summary = pd.DataFrame([global_summary, top100_summary, endothelial_summary, gut_summary])

    write_tsv(global_frame, result_file("fco1_global_assigned_umap.tsv"))
    write_tsv(top100_frame, result_file("fco1_top100_umap.tsv"))
    write_tsv(endothelial_frame, result_file("fco1_endothelial_umap.tsv"))
    write_tsv(gut_frame, result_file("fco1_gut_umap.tsv"))
    write_tsv(program_metrics, result_file("fco1_program_metrics.tsv"))
    write_tsv(subset_summary, result_file("fco1_subset_summary.tsv"))
    write_tsv(global_centroids, result_file("fco1_global_program_centroids.tsv"))

    joblib.dump(svd_model, result_file("fco1_assigned_svd.joblib"))
    joblib.dump(global_umap_model, result_file("fco1_global_assigned_umap.joblib"))
    print("[done] structure metrics written to results/Add_26/Fig_Co_1")


if __name__ == "__main__":
    main()
