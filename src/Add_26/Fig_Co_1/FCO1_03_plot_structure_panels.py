#!/usr/bin/env python3
# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - 运行方式：`python src/Add_26/Fig_Co_1/FCO1_03_plot_structure_panels.py`
# - 依赖包：matplotlib, numpy, pandas
# - 主要输入：
#   - `results/Add_26/Fig_Co_1/fco1_*_umap.tsv`
#   - `results/Add_26/Fig_Co_1/fco1_program_metrics.tsv`
#   - `results/Add_26/Fig_Co_1/fco1_subset_summary.tsv`
# - 主要输出：
#   - `figures/Add_26/Fig_Co_1/FigCO1A_*.pdf/png`
#   - `figures/Add_26/Fig_Co_1/FigCO1_summary_grid.pdf/png`

from __future__ import annotations

import argparse

import numpy as np
import pandas as pd

from fco1_common import (
    BROAD_CATEGORY_COLORS,
    BROAD_CATEGORY_ORDER,
    annotate_points,
    centroid_frame,
    make_program_palette,
    save_figure,
)
import matplotlib.pyplot as plt


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Plot Add_26 Figure Co 1 structure panels from prepared TSV tables.")
    parser.add_argument("--global-table", default="results/Add_26/Fig_Co_1/fco1_global_assigned_umap.tsv")
    parser.add_argument("--top100-table", default="results/Add_26/Fig_Co_1/fco1_top100_umap.tsv")
    parser.add_argument("--endothelial-table", default="results/Add_26/Fig_Co_1/fco1_endothelial_umap.tsv")
    parser.add_argument("--gut-table", default="results/Add_26/Fig_Co_1/fco1_gut_umap.tsv")
    parser.add_argument("--program-metrics", default="results/Add_26/Fig_Co_1/fco1_program_metrics.tsv")
    parser.add_argument("--subset-summary", default="results/Add_26/Fig_Co_1/fco1_subset_summary.tsv")
    parser.add_argument("--top100-highlight-n", type=int, default=15)
    parser.add_argument("--endothelial-highlight-n", type=int, default=12)
    parser.add_argument("--gut-label-n", type=int, default=12)
    return parser.parse_args()


def style_umap_axis(ax: plt.Axes, title: str, subtitle: str = "") -> None:
    ax.set_title(title, fontsize=14, loc="left", pad=10)
    if subtitle:
        ax.text(0.0, 1.01, subtitle, transform=ax.transAxes, fontsize=10, color="#4b4b4b", ha="left", va="bottom")
    ax.set_xlabel("UMAP1")
    ax.set_ylabel("UMAP2")
    ax.set_xticks([])
    ax.set_yticks([])


def plot_broad_category_umap(ax: plt.Axes, frame: pd.DataFrame, title: str, subtitle: str = "", annotate_groups: bool = True) -> None:
    style_umap_axis(ax, title, subtitle)
    for category in BROAD_CATEGORY_ORDER:
        subset = frame.loc[frame["broad_category"] == category]
        if subset.empty:
            continue
        ax.scatter(
            subset["umap1"],
            subset["umap2"],
            s=5,
            c=BROAD_CATEGORY_COLORS[category],
            alpha=0.72 if category not in {"Unresolved", "Unassigned / excluded"} else 0.35,
            linewidths=0,
            rasterized=True,
            label=category,
        )

    if annotate_groups:
        centroids = centroid_frame(frame.loc[frame["broad_category"].isin(BROAD_CATEGORY_ORDER)], "broad_category")
        centroids = centroids.loc[centroids["broad_category"].isin(["Shared", "Immune / hematopoietic", "Stromal / vascular", "Neural / glial", "Epithelial / parenchymal", "Tumor"])]
        annotate_points(ax, centroids, label_col="broad_category", fontsize=10)

    legend = ax.legend(frameon=False, fontsize=9, ncol=1, loc="upper right", markerscale=2.2)
    handles = getattr(legend, "legend_handles", None)
    if handles is None:
        handles = getattr(legend, "legendHandles", [])
    for handle in handles:
        handle.set_alpha(1.0)


def plot_highlight_program_umap(
    ax: plt.Axes,
    frame: pd.DataFrame,
    metrics: pd.DataFrame,
    title: str,
    subtitle: str,
    highlight_n: int,
) -> None:
    style_umap_axis(ax, title, subtitle)
    selected = metrics.sort_values(["n_modules", "program_id"], ascending=[False, True]).head(highlight_n).copy()
    palette = make_program_palette(selected["program_id"].tolist())
    selected_ids = set(selected["program_id"])

    background = frame.loc[~frame["program_id"].isin(selected_ids)]
    ax.scatter(
        background["umap1"],
        background["umap2"],
        s=5,
        c="#d8d8d8",
        alpha=0.42,
        linewidths=0,
        rasterized=True,
    )

    for program_id, color in palette.items():
        subset = frame.loc[frame["program_id"] == program_id]
        ax.scatter(
            subset["umap1"],
            subset["umap2"],
            s=8,
            c=color,
            alpha=0.9,
            linewidths=0,
            rasterized=True,
        )

    centroids = selected[["program_id", "program_short_id", "umap1", "umap2"]].copy()
    annotate_points(ax, centroids, label_col="program_short_id", fontsize=10)


def plot_collection_mixing(ax: plt.Axes, metrics: pd.DataFrame, title: str) -> None:
    ax.set_title(title, fontsize=14, loc="left", pad=10)
    ax.text(
        0.0,
        1.01,
        "x = modules per program; y = collection entropy; point size = same-program neighbor purity",
        transform=ax.transAxes,
        fontsize=10,
        color="#4b4b4b",
        ha="left",
        va="bottom",
    )

    for category in BROAD_CATEGORY_ORDER:
        subset = metrics.loc[metrics["broad_category"] == category]
        if subset.empty:
            continue
        size = 25 + 120 * subset["mean_same_program_neighbor_fraction"].clip(0, 1).to_numpy()
        ax.scatter(
            subset["n_modules"],
            subset["collection_entropy_norm"],
            s=size,
            c=BROAD_CATEGORY_COLORS[category],
            alpha=0.78,
            edgecolors="white",
            linewidths=0.5,
            label=category,
        )

    label_rows = metrics.sort_values(["n_modules", "collection_entropy_norm"], ascending=[False, False]).head(12)
    for _, row in label_rows.iterrows():
        ax.text(
            float(row["n_modules"]),
            float(row["collection_entropy_norm"]),
            str(row["program_short_id"]),
            fontsize=9,
            ha="left",
            va="bottom",
        )

    ax.set_xscale("log")
    ax.set_xlabel("Modules per program (log scale)")
    ax.set_ylabel("Collection entropy (0-1)")
    ax.set_ylim(-0.02, 1.02)
    ax.grid(alpha=0.18, linestyle="--", linewidth=0.6)
    ax.legend(frameon=False, fontsize=8, loc="lower right", ncol=1)


def plot_gut_category_with_labels(
    ax: plt.Axes,
    frame: pd.DataFrame,
    metrics: pd.DataFrame,
    title: str,
    subtitle: str,
    label_n: int,
) -> None:
    plot_broad_category_umap(ax, frame, title=title, subtitle=subtitle, annotate_groups=False)
    label_frame = metrics.sort_values(["n_modules", "program_id"], ascending=[False, True]).head(label_n)
    label_frame = label_frame[["program_short_id", "umap1", "umap2"]].copy()
    annotate_points(ax, label_frame, label_col="program_short_id", fontsize=9)


def plot_subset_summary(ax: plt.Axes, summary: pd.DataFrame, title: str) -> None:
    order = ["global_assigned", "top100", "endothelial", "gut"]
    label_map = {
        "global_assigned": "Global assigned",
        "top100": "Top100",
        "endothelial": "Endothelial",
        "gut": "Gut",
    }
    frame = summary.copy()
    frame["subset"] = pd.Categorical(frame["subset"], categories=order, ordered=True)
    frame = frame.sort_values("subset").reset_index(drop=True)

    y = np.arange(len(frame))
    height = 0.34

    ax.set_title(title, fontsize=14, loc="left", pad=10)
    ax.barh(y + height / 2, frame["mean_same_program_neighbor_fraction"], height=height, color="#2f7f78", label="Neighbor program purity")
    ax.barh(y - height / 2, frame["mean_collection_neighbor_entropy_norm"], height=height, color="#e45756", label="Neighbor collection entropy")
    ax.set_yticks(y)
    ax.set_yticklabels([label_map[item] for item in frame["subset"]])
    ax.set_xlim(0, 1)
    ax.set_xlabel("Score (0-1)")
    ax.grid(alpha=0.18, linestyle="--", linewidth=0.6, axis="x")
    ax.legend(frameon=False, fontsize=9, loc="lower right")
    ax.invert_yaxis()


def main() -> None:
    args = parse_args()

    global_df = pd.read_csv(args.global_table, sep="\t")
    top100_df = pd.read_csv(args.top100_table, sep="\t")
    endothelial_df = pd.read_csv(args.endothelial_table, sep="\t")
    gut_df = pd.read_csv(args.gut_table, sep="\t")
    program_metrics = pd.read_csv(args.program_metrics, sep="\t")
    subset_summary = pd.read_csv(args.subset_summary, sep="\t")

    top100_metrics = program_metrics.loc[program_metrics["subset"] == "top100"].copy()
    endothelial_metrics = program_metrics.loc[program_metrics["subset"] == "endothelial"].copy()
    gut_metrics = program_metrics.loc[program_metrics["subset"] == "gut"].copy()

    fig, ax = plt.subplots(figsize=(9, 8))
    plot_broad_category_umap(
        ax,
        global_df,
        title="FigCO1A. Global assigned-module manifold",
        subtitle=f"{len(global_df):,} assigned modules across {global_df['program_id'].nunique():,} programs",
    )
    save_figure(fig, "FigCO1A_global_broad_category_umap")
    plt.close(fig)

    fig, ax = plt.subplots(figsize=(9, 8))
    plot_highlight_program_umap(
        ax,
        top100_df,
        top100_metrics,
        title="FigCO1B. Top100 module manifold",
        subtitle=f"{len(top100_df):,} modules from the first 100 programs; top {args.top100_highlight_n} labeled",
        highlight_n=args.top100_highlight_n,
    )
    save_figure(fig, "FigCO1B_top100_program_manifold")
    plt.close(fig)

    fig, ax = plt.subplots(figsize=(8.6, 6.8))
    plot_collection_mixing(ax, top100_metrics, title="FigCO1C. Top100 collection mixing")
    save_figure(fig, "FigCO1C_top100_collection_mixing")
    plt.close(fig)

    fig, ax = plt.subplots(figsize=(9, 8))
    plot_highlight_program_umap(
        ax,
        endothelial_df,
        endothelial_metrics,
        title="FigCO1D. Endothelial submanifold",
        subtitle=f"{len(endothelial_df):,} modules across {endothelial_df['program_id'].nunique():,} EC programs; top {args.endothelial_highlight_n} labeled",
        highlight_n=args.endothelial_highlight_n,
    )
    save_figure(fig, "FigCO1D_endothelial_submanifold")
    plt.close(fig)

    fig, ax = plt.subplots(figsize=(9, 8))
    plot_gut_category_with_labels(
        ax,
        gut_df,
        gut_metrics,
        title="FigCO1E. Gut reference submanifold",
        subtitle=f"{len(gut_df):,} gut modules across {gut_df['program_id'].nunique():,} assigned gut programs",
        label_n=args.gut_label_n,
    )
    save_figure(fig, "FigCO1E_gut_submanifold")
    plt.close(fig)

    fig, ax = plt.subplots(figsize=(8.2, 4.8))
    plot_subset_summary(ax, subset_summary, title="FigCO1F. Structure and mixing summary")
    save_figure(fig, "FigCO1F_subset_metrics_summary")
    plt.close(fig)

    grid = plt.figure(figsize=(15, 17))
    axes = grid.subplots(3, 2)
    plot_broad_category_umap(
        axes[0, 0],
        global_df,
        title="A. Global assigned manifold",
        subtitle=f"{len(global_df):,} assigned modules",
    )
    plot_highlight_program_umap(
        axes[0, 1],
        top100_df,
        top100_metrics,
        title="B. Top100 module manifold",
        subtitle=f"top {args.top100_highlight_n} programs labeled",
        highlight_n=args.top100_highlight_n,
    )
    plot_collection_mixing(axes[1, 0], top100_metrics, title="C. Top100 collection mixing")
    plot_highlight_program_umap(
        axes[1, 1],
        endothelial_df,
        endothelial_metrics,
        title="D. Endothelial submanifold",
        subtitle=f"top {args.endothelial_highlight_n} programs labeled",
        highlight_n=args.endothelial_highlight_n,
    )
    plot_gut_category_with_labels(
        axes[2, 0],
        gut_df,
        gut_metrics,
        title="E. Gut submanifold",
        subtitle=f"top {args.gut_label_n} gut programs labeled",
        label_n=args.gut_label_n,
    )
    plot_subset_summary(axes[2, 1], subset_summary, title="F. Summary metrics")
    grid.tight_layout()
    save_figure(grid, "FigCO1_summary_grid")
    plt.close(grid)

    print("[done] figures/Add_26/Fig_Co_1 updated")


if __name__ == "__main__":
    main()
