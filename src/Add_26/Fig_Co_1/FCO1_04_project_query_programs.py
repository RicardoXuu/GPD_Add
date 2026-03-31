#!/usr/bin/env python3
# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - 运行方式：
#   - `python src/Add_26/Fig_Co_1/FCO1_04_project_query_programs.py --query-table path/to/query.tsv`
#   - `python src/Add_26/Fig_Co_1/FCO1_04_project_query_programs.py --demo-query-programs M0051,M0065,M0019`
# - 依赖包：anndata, joblib, numpy, pandas, scipy, scikit-learn, umap-learn, matplotlib
# - 主要用途：
#   - 将外部 query gene programs 投影到 Figure Co 1 的参考 latent / UMAP 空间

from __future__ import annotations

import argparse
import re
from pathlib import Path

import anndata as ad
import joblib
import numpy as np
import pandas as pd
from scipy import sparse
from sklearn.metrics.pairwise import cosine_similarity

from fco1_common import annotate_points, canonical_program_id, figure_file, make_program_palette, result_file, save_figure, write_tsv
import matplotlib.pyplot as plt


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Project query gene programs into the Figure Co 1 reference space.")
    parser.add_argument("--input-h5ad", default="results/Add_26/Fig_Co_1/fco1_module_space.h5ad")
    parser.add_argument("--svd-model", default="results/Add_26/Fig_Co_1/fco1_assigned_svd.joblib")
    parser.add_argument("--umap-model", default="results/Add_26/Fig_Co_1/fco1_global_assigned_umap.joblib")
    parser.add_argument("--global-table", default="results/Add_26/Fig_Co_1/fco1_global_assigned_umap.tsv")
    parser.add_argument("--centroid-table", default="results/Add_26/Fig_Co_1/fco1_global_program_centroids.tsv")
    parser.add_argument("--query-table", default=None, help="TSV with columns `query_id`, `gene`, and optional `rank` / `weight`.")
    parser.add_argument("--demo-query-programs", default=None, help="Comma-separated reference programs used to build demo query signatures.")
    parser.add_argument("--output-prefix", default="fco1_projection")
    parser.add_argument("--max-genes", type=int, default=50, help="Maximum genes kept per query.")
    parser.add_argument("--top-k", type=int, default=8, help="Number of nearest reference programs to report.")
    return parser.parse_args()


def sanitize_stem(text: str) -> str:
    return re.sub(r"[^A-Za-z0-9._-]+", "_", text).strip("_")


def build_demo_query_table(adata: ad.AnnData, demo_programs: list[str], max_genes: int) -> pd.DataFrame:
    if "degree" not in adata.layers:
        raise ValueError("The module-space AnnData does not contain the `degree` layer required for demo queries.")

    records: list[dict[str, object]] = []
    degree = adata.layers["degree"]
    program_series = adata.obs["program_id"].astype("string").fillna("").astype(str)

    for program_id in demo_programs:
        canonical = canonical_program_id(program_id)
        if canonical is None:
            continue
        mask = (program_series == canonical).to_numpy()
        if not mask.any():
            raise ValueError(f"Demo program `{canonical}` is not present in the reference AnnData.")

        mean_profile = np.asarray(degree[mask].mean(axis=0)).ravel()
        nonzero = np.flatnonzero(mean_profile > 0)
        if nonzero.size == 0:
            raise ValueError(f"Demo program `{canonical}` has no non-zero degree profile.")

        order = nonzero[np.argsort(mean_profile[nonzero])[::-1][:max_genes]]
        for rank, gene_idx in enumerate(order, start=1):
            records.append(
                {
                    "query_id": f"demo_{canonical}",
                    "gene": adata.var_names[int(gene_idx)],
                    "rank": rank,
                    "weight": float(mean_profile[int(gene_idx)]),
                }
            )
    if not records:
        raise ValueError("No demo query programs could be constructed.")
    return pd.DataFrame(records)


def load_query_table(query_path: Path) -> pd.DataFrame:
    frame = pd.read_csv(query_path, sep="\t")
    frame = frame.rename(columns=lambda col: col.strip().lower())
    required = {"query_id", "gene"}
    if not required.issubset(frame.columns):
        raise ValueError("Query table must contain `query_id` and `gene` columns.")
    return frame


def trim_query_table(frame: pd.DataFrame, max_genes: int) -> pd.DataFrame:
    query = frame.copy()
    if "rank" in query.columns:
        query = query.sort_values(["query_id", "rank", "gene"])
        query = query.loc[query["rank"] <= max_genes].copy()
    elif "weight" in query.columns:
        query["_abs_weight"] = query["weight"].astype(float).abs()
        query = query.sort_values(["query_id", "_abs_weight", "gene"], ascending=[True, False, True])
        query = query.groupby("query_id", as_index=False, group_keys=False).head(max_genes).drop(columns="_abs_weight")
    else:
        query = query.groupby("query_id", as_index=False, group_keys=False).head(max_genes)

    if "weight" not in query.columns:
        query["weight"] = 1.0
    query["weight"] = query["weight"].astype(float).abs()
    query["gene"] = query["gene"].astype(str)
    return query


def build_query_matrix(query: pd.DataFrame, gene_to_idx: dict[str, int], n_genes: int) -> tuple[pd.DataFrame, sparse.csr_matrix]:
    rows: list[int] = []
    cols: list[int] = []
    vals: list[float] = []
    queries = sorted(query["query_id"].astype(str).unique())
    row_lookup = {query_id: idx for idx, query_id in enumerate(queries)}
    matched_records: list[dict[str, object]] = []

    for _, row in query.iterrows():
        query_id = str(row["query_id"])
        gene = str(row["gene"])
        gene_idx = gene_to_idx.get(gene)
        if gene_idx is None:
            continue
        rows.append(row_lookup[query_id])
        cols.append(gene_idx)
        vals.append(float(row["weight"]))
        matched_records.append({"query_id": query_id, "gene": gene, "weight": float(row["weight"])})

    if not matched_records:
        raise ValueError("None of the query genes matched the reference feature space.")

    matrix = sparse.coo_matrix((vals, (rows, cols)), shape=(len(queries), n_genes), dtype=np.float32).tocsr()
    matched_frame = pd.DataFrame(matched_records)
    return matched_frame, matrix


def main() -> None:
    args = parse_args()
    adata = ad.read_h5ad(args.input_h5ad)
    svd_model = joblib.load(args.svd_model)
    umap_model = joblib.load(args.umap_model)
    global_df = pd.read_csv(args.global_table, sep="\t")
    centroids = pd.read_csv(args.centroid_table, sep="\t")

    if args.query_table:
        query = load_query_table(Path(args.query_table))
    elif args.demo_query_programs:
        demo_programs = [token.strip() for token in args.demo_query_programs.split(",") if token.strip()]
        query = build_demo_query_table(adata, demo_programs, args.max_genes)
    else:
        raise ValueError("Provide either `--query-table` or `--demo-query-programs`.")

    query = trim_query_table(query, args.max_genes)
    gene_to_idx = {gene: idx for idx, gene in enumerate(adata.var_names)}
    matched_query, query_matrix = build_query_matrix(query, gene_to_idx, adata.n_vars)
    query_ids = sorted(matched_query["query_id"].unique())

    latent = svd_model.transform(query_matrix)
    embedding = umap_model.transform(latent)

    latent_cols = [col for col in centroids.columns if col.startswith("svd_")]
    centroid_latent = centroids[latent_cols].to_numpy()
    similarity = cosine_similarity(latent, centroid_latent)

    query_summary_records: list[dict[str, object]] = []
    neighbor_records: list[dict[str, object]] = []
    for query_index, query_id in enumerate(query_ids):
        top_idx = np.argsort(similarity[query_index])[::-1][: args.top_k]
        query_summary_records.append(
            {
                "query_id": query_id,
                "umap1": float(embedding[query_index, 0]),
                "umap2": float(embedding[query_index, 1]),
                "matched_gene_count": int((query_matrix[query_index] > 0).sum()),
            }
        )
        for rank, centroid_index in enumerate(top_idx, start=1):
            hit = centroids.iloc[int(centroid_index)]
            neighbor_records.append(
                {
                    "query_id": query_id,
                    "rank": rank,
                    "program_id": hit["program_id"],
                    "program_short_id": hit["program_short_id"],
                    "category_clean": hit["category_clean"],
                    "broad_category": hit["broad_category"],
                    "similarity": float(similarity[query_index, centroid_index]),
                    "program_umap1": float(hit["umap1"]),
                    "program_umap2": float(hit["umap2"]),
                }
            )

    query_summary = pd.DataFrame(query_summary_records)
    neighbor_table = pd.DataFrame(neighbor_records)

    write_tsv(matched_query, result_file(f"{args.output_prefix}_matched_query_genes.tsv"))
    write_tsv(query_summary, result_file(f"{args.output_prefix}_query_summary.tsv"))
    write_tsv(neighbor_table, result_file(f"{args.output_prefix}_top_neighbors.tsv"))

    for query_id in query_ids:
        query_row = query_summary.loc[query_summary["query_id"] == query_id].iloc[0]
        hits = neighbor_table.loc[neighbor_table["query_id"] == query_id].copy()
        palette = make_program_palette(hits["program_id"].tolist())

        fig, axes = plt.subplots(1, 2, figsize=(12.5, 5.8), gridspec_kw={"width_ratios": [1.35, 0.95]})

        axes[0].set_title(f"Projection: {query_id}", fontsize=14, loc="left")
        axes[0].scatter(global_df["umap1"], global_df["umap2"], s=4, c="#d8d8d8", alpha=0.28, linewidths=0, rasterized=True)
        for _, hit in hits.iterrows():
            hit_points = global_df.loc[global_df["program_id"] == hit["program_id"]]
            axes[0].scatter(
                hit_points["umap1"],
                hit_points["umap2"],
                s=6,
                c=palette[hit["program_id"]],
                alpha=0.9,
                linewidths=0,
                rasterized=True,
            )
        axes[0].scatter(
            [query_row["umap1"]],
            [query_row["umap2"]],
            s=160,
            c="#111111",
            marker="*",
            edgecolors="white",
            linewidths=0.9,
            zorder=9,
        )
        label_frame = hits[["program_short_id", "program_umap1", "program_umap2"]].rename(columns={"program_umap1": "umap1", "program_umap2": "umap2"})
        annotate_points(axes[0], label_frame, label_col="program_short_id", fontsize=9)
        axes[0].text(
            float(query_row["umap1"]),
            float(query_row["umap2"]),
            query_id,
            fontsize=10,
            ha="left",
            va="bottom",
        )
        axes[0].set_xlabel("UMAP1")
        axes[0].set_ylabel("UMAP2")
        axes[0].set_xticks([])
        axes[0].set_yticks([])

        axes[1].set_title("Nearest reference programs", fontsize=14, loc="left")
        bars = axes[1].barh(hits["program_short_id"][::-1], hits["similarity"][::-1], color=[palette[pid] for pid in hits["program_id"][::-1]])
        axes[1].set_xlabel("Cosine similarity in latent space")
        axes[1].set_xlim(0, max(1.0, hits["similarity"].max() * 1.05))
        axes[1].grid(alpha=0.18, linestyle="--", linewidth=0.6, axis="x")
        for bar in bars:
            width = bar.get_width()
            axes[1].text(width + 0.01, bar.get_y() + bar.get_height() / 2, f"{width:.3f}", va="center", fontsize=9)

        fig.tight_layout()
        save_figure(fig, f"FigCO1_projection_{sanitize_stem(query_id)}")
        plt.close(fig)

    print(f"[done] projected {len(query_ids)} query programs")


if __name__ == "__main__":
    main()
