#!/usr/bin/env python3
# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - 运行方式：`python src/Add_26/Fig_4/F4_03_crc_structural_domains.py`
# - 依赖包：scanpy, pandas, numpy, matplotlib
# - 主要输入：
#   - `data/Colorectal_Cancer/CRC.P2.h5ad`
#   - `results/Add_26/Fig_4/fig4b_domain_mapping_full.tsv`
# - 主要输出：
#   - `figures/Add_26/Fig_4/Fig4B_crc_structural_domains.pdf`
#   - `figures/Add_26/Fig_4/Fig4B_crc_structural_domains.png`
#   - `figures/Add_26/Fig_4/Fig4B_crc_full_domains_supplement.pdf`
#   - `figures/Add_26/Fig_4/Fig4B_crc_full_domains_supplement.png`

from __future__ import annotations

import argparse

import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt
import pandas as pd
import scanpy as sc
from matplotlib.gridspec import GridSpec
from matplotlib.patches import Rectangle

from f4_common import (
    STRUCTURAL_GROUP_ORDER,
    add_text_label,
    clip_view_to_bbox,
    draw_density_outline,
    draw_scale_bar,
    draw_spatial_background,
    ensure_dirs,
    estimate_pixels_per_um,
    extract_spatial_coords,
    figure_file,
    save_figure,
)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Draw structural domain maps for Figure 4.")
    parser.add_argument("--input", default="data/Colorectal_Cancer/CRC.P2.h5ad", help="Input CRC AnnData.")
    parser.add_argument("--domain-column", default="leiden_2", help="Obs column used as the fine domain label.")
    parser.add_argument(
        "--domain-map",
        default="results/Add_26/Fig_4/fig4b_domain_mapping_full.tsv",
        help="Domain mapping table from F4_01.",
    )
    parser.add_argument("--spot-size", type=float, default=5.6, help="Scatter size used for the spatial bins.")
    parser.add_argument("--bin-size-um", type=float, default=16.0, help="Spatial bin size for scale-bar estimation.")
    return parser.parse_args()


def full_bbox(coords: pd.DataFrame, pad_frac: float = 0.025) -> tuple[float, float, float, float]:
    x_min, x_max = coords["x"].min(), coords["x"].max()
    y_min, y_max = coords["y"].min(), coords["y"].max()
    pad_x = (x_max - x_min) * pad_frac
    pad_y = (y_max - y_min) * pad_frac
    return x_min - pad_x, x_max + pad_x, y_min - pad_y, y_max + pad_y


def draw_group_legend(ax, domain_map: pd.DataFrame) -> None:
    summary = (
        domain_map.groupby(["structural_group", "structural_color"], as_index=False)
        .agg(
            n_spots=("n_spots", "sum"),
            spot_fraction=("spot_fraction", "sum"),
            example_domains=("domain_display_id", lambda values: ", ".join(list(values)[:4])),
        )
        .sort_values("spot_fraction", ascending=False)
    )

    ax.axis("off")
    y = 0.96
    ax.text(0.0, y, "Structural domains", fontsize=11.2, fontweight="bold", color="#1f1f24", ha="left", va="top")
    y -= 0.08
    for row in summary.itertuples(index=False):
        ax.add_patch(Rectangle((0.0, y - 0.026), 0.06, 0.04, facecolor=row.structural_color, edgecolor="none"))
        ax.text(0.085, y, row.structural_group, fontsize=9.2, fontweight="semibold", color="#1f1f24", ha="left", va="center")
        ax.text(0.085, y - 0.05, f"{row.spot_fraction * 100:.1f}% of bins", fontsize=8.1, color="#4d4d54", ha="left", va="center")
        ax.text(0.085, y - 0.093, row.example_domains, fontsize=7.9, color="#6a6a70", ha="left", va="center")
        y -= 0.145
        if y < 0.08:
            break


def draw_domain_legend(ax, domain_map: pd.DataFrame) -> None:
    ordered = domain_map.sort_values(["structural_group_order", "domain_rank_within_group", "domain_numeric"])
    ax.axis("off")
    ax.text(0.0, 0.985, "Full 42-domain mapping", fontsize=11.0, fontweight="bold", color="#1f1f24", ha="left", va="top")
    ax.text(0.0, 0.948, "Supplementary reference only", fontsize=8.0, color="#7a7a80", ha="left", va="top")

    y = 0.91
    current_group = None
    for row in ordered.itertuples(index=False):
        if row.structural_group != current_group:
            current_group = row.structural_group
            ax.text(0.0, y, current_group, fontsize=8.7, fontweight="bold", color="#33363b", ha="left", va="top")
            y -= 0.04
        ax.add_patch(Rectangle((0.0, y - 0.018), 0.04, 0.026, facecolor=row.domain_color, edgecolor="none"))
        label = f"{row.domain_display_id}  {row.top_program_display_id} {row.top_program_label_short}"
        ax.text(0.055, y - 0.004, label, fontsize=7.5, color="#4d4d54", ha="left", va="center")
        y -= 0.034
        if y < 0.035:
            break


def maybe_label_structural_groups(ax, spot_table: pd.DataFrame) -> None:
    label_groups = (
        spot_table.groupby("structural_group")
        .agg(x=("x", "median"), y=("y", "median"), n=("domain", "size"))
        .sort_values("n", ascending=False)
        .reset_index()
    )
    for row in label_groups.itertuples(index=False):
        if row.n < 0.03 * len(spot_table):
            continue
        label = row.structural_group.replace(" ", "\n", 1)
        add_text_label(ax, row.x, row.y, label, fontsize=8.2)


def main() -> None:
    args = parse_args()
    ensure_dirs()

    adata = sc.read_h5ad(args.input)
    if args.domain_column not in adata.obs.columns:
        raise ValueError(f"`{args.domain_column}` was not found in AnnData obs.")

    domain_map = pd.read_csv(args.domain_map, sep="\t")
    domain_map["domain"] = domain_map["domain"].astype(str)
    coords = extract_spatial_coords(adata)
    spot_table = coords.copy()
    spot_table["domain"] = adata.obs[args.domain_column].astype(str).values
    spot_table = spot_table.merge(
        domain_map[
            [
                "domain",
                "domain_display_id",
                "structural_group",
                "structural_group_order",
                "domain_color",
                "structural_color",
            ]
        ],
        on="domain",
        how="left",
    )

    bbox = full_bbox(coords)
    pixels_per_um = estimate_pixels_per_um(adata, bin_size_um=args.bin_size_um)

    fig = plt.figure(figsize=(11.5, 6.6), facecolor="white")
    gs = GridSpec(1, 2, width_ratios=[1.0, 0.34], wspace=0.05, figure=fig)
    ax_map = fig.add_subplot(gs[0, 0])
    ax_leg = fig.add_subplot(gs[0, 1])

    draw_spatial_background(ax_map, adata, coords, tissue_alpha=0.82)
    ax_map.scatter(spot_table["x"], spot_table["y"], s=args.spot_size, c="#d7d2ca", alpha=0.28, linewidths=0, rasterized=True)

    ordered_groups = [group for group in STRUCTURAL_GROUP_ORDER if group in set(spot_table["structural_group"])]
    for structural_group in ordered_groups:
        frame = spot_table.loc[spot_table["structural_group"] == structural_group]
        if frame.empty:
            continue
        color = frame["structural_color"].iloc[0]
        ax_map.scatter(frame["x"], frame["y"], s=args.spot_size, c=color, linewidths=0, alpha=0.93, rasterized=True)
        draw_density_outline(ax_map, frame[["x", "y"]].to_numpy(), color=color, linewidth=1.4, quantile=0.76)

    clip_view_to_bbox(ax_map, bbox)
    maybe_label_structural_groups(ax_map, spot_table)
    draw_scale_bar(ax_map, pixels_per_um=pixels_per_um)
    draw_group_legend(ax_leg, domain_map)
    save_figure(fig, figure_file("Fig4B_crc_structural_domains"))
    plt.close(fig)

    fig_sup = plt.figure(figsize=(14.2, 7.2), facecolor="white")
    gs_sup = GridSpec(1, 2, width_ratios=[1.0, 0.52], wspace=0.06, figure=fig_sup)
    ax_map_sup = fig_sup.add_subplot(gs_sup[0, 0])
    ax_leg_sup = fig_sup.add_subplot(gs_sup[0, 1])

    draw_spatial_background(ax_map_sup, adata, coords, tissue_alpha=0.8)
    ax_map_sup.scatter(spot_table["x"], spot_table["y"], s=args.spot_size, c="#ddd8d1", alpha=0.25, linewidths=0, rasterized=True)

    ordered_domains = domain_map.sort_values(["structural_group_order", "domain_rank_within_group", "domain_numeric"])["domain"].tolist()
    for domain in ordered_domains:
        frame = spot_table.loc[spot_table["domain"] == domain]
        if frame.empty:
            continue
        color = frame["domain_color"].iloc[0]
        ax_map_sup.scatter(frame["x"], frame["y"], s=args.spot_size, c=color, linewidths=0, alpha=0.95, rasterized=True)

    clip_view_to_bbox(ax_map_sup, bbox)
    draw_scale_bar(ax_map_sup, pixels_per_um=pixels_per_um)
    draw_domain_legend(ax_leg_sup, domain_map)
    save_figure(fig_sup, figure_file("Fig4B_crc_full_domains_supplement"))
    plt.close(fig_sup)


if __name__ == "__main__":
    main()
