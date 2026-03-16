#!/usr/bin/env python3
# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - 运行方式：`python src/Add_26/Fig_4/F4_05_crc_tumor_tme_panels.py`
# - 依赖包：scanpy, pandas, numpy, matplotlib
# - 主要输入：
#   - `data/Colorectal_Cancer/CRC.P2.h5ad`
#   - `results/Add_26/Fig_4/fig4b_domain_mapping_full.tsv`
#   - `results/Add_26/Fig_4/fig4def_spatial_labels.tsv`
# - 主要输出：
#   - `figures/Add_26/Fig_4/Fig4D_crc_tumor_domains.pdf`
#   - `figures/Add_26/Fig_4/Fig4E_crc_tme_a.pdf`
#   - `figures/Add_26/Fig_4/Fig4F_crc_tme_b.pdf`

from __future__ import annotations

import argparse

import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt
import pandas as pd
import scanpy as sc
from matplotlib.patches import FancyArrowPatch, Rectangle
from mpl_toolkits.axes_grid1.inset_locator import inset_axes

from f4_common import (
    add_text_label,
    blend_with_white,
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


OUTPUT_NAMES = {
    "D": "Fig4D_crc_tumor_domains",
    "E": "Fig4E_crc_tme_a",
    "F": "Fig4F_crc_tme_b",
}


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Draw the shared tumor/TME zoom panels for Figure 4.")
    parser.add_argument("--input", default="data/Colorectal_Cancer/CRC.P2.h5ad", help="Input CRC AnnData.")
    parser.add_argument("--domain-column", default="leiden_2", help="Obs column used as the fine domain label.")
    parser.add_argument(
        "--domain-map",
        default="results/Add_26/Fig_4/fig4b_domain_mapping_full.tsv",
        help="Domain mapping table from F4_01.",
    )
    parser.add_argument(
        "--spatial-labels",
        default="results/Add_26/Fig_4/fig4def_spatial_labels.tsv",
        help="Focus/context label table from F4_01.",
    )
    parser.add_argument("--spot-size", type=float, default=5.8, help="Scatter size used for the spatial bins.")
    parser.add_argument("--bin-size-um", type=float, default=16.0, help="Spatial bin size for scale-bar estimation.")
    return parser.parse_args()


def full_bbox(coords: pd.DataFrame, pad_frac: float = 0.025) -> tuple[float, float, float, float]:
    x_min, x_max = coords["x"].min(), coords["x"].max()
    y_min, y_max = coords["y"].min(), coords["y"].max()
    pad_x = (x_max - x_min) * pad_frac
    pad_y = (y_max - y_min) * pad_frac
    return x_min - pad_x, x_max + pad_x, y_min - pad_y, y_max + pad_y


def add_focus_label(ax, *, x: float, y: float, text: str, dx: float, dy: float) -> None:
    target_x = x + dx
    target_y = y + dy
    arrow = FancyArrowPatch(
        (target_x, target_y),
        (x, y),
        arrowstyle="-",
        linewidth=1.0,
        color="#56585e",
        alpha=0.9,
        shrinkA=2,
        shrinkB=2,
    )
    ax.add_patch(arrow)
    add_text_label(ax, target_x, target_y, text, fontsize=8.0, ha="center", va="center")


def draw_overview_inset(ax, spot_table: pd.DataFrame, bbox: tuple[float, float, float, float]) -> None:
    inset = inset_axes(ax, width="27%", height="27%", loc="upper left", borderpad=1.1)
    inset.set_facecolor("white")
    inset.scatter(spot_table["x"], spot_table["y"], s=0.9, c="#d7d2ca", linewidths=0, alpha=0.28, rasterized=True)
    for structural_group, frame in spot_table.groupby("structural_group", sort=False):
        color = frame["structural_color"].iloc[0]
        inset.scatter(frame["x"], frame["y"], s=0.9, c=color, linewidths=0, alpha=0.78, rasterized=True)

    x_min, x_max, y_min, y_max = bbox
    inset.add_patch(Rectangle((x_min, y_min), x_max - x_min, y_max - y_min, facecolor="none", edgecolor="#1f1f24", linewidth=1.2))
    inset.set_xlim(spot_table["x"].min(), spot_table["x"].max())
    inset.set_ylim(spot_table["y"].max(), spot_table["y"].min())
    inset.set_xticks([])
    inset.set_yticks([])
    for spine in inset.spines.values():
        spine.set_edgecolor("#4d4d54")
        spine.set_linewidth(0.8)


def draw_panel(
    *,
    adata,
    spot_table: pd.DataFrame,
    panel_labels: pd.DataFrame,
    output_stem: str,
    spot_size: float,
    pixels_per_um: float,
) -> None:
    bbox = (
        float(panel_labels["bbox_xmin"].iloc[0]),
        float(panel_labels["bbox_xmax"].iloc[0]),
        float(panel_labels["bbox_ymin"].iloc[0]),
        float(panel_labels["bbox_ymax"].iloc[0]),
    )
    focus_domains = panel_labels.loc[panel_labels["focus_or_context"] == "focus", "domain"].astype(str).tolist()
    context_domains = panel_labels.loc[panel_labels["focus_or_context"] == "context", "domain"].astype(str).tolist()

    fig = plt.figure(figsize=(7.1, 6.3), facecolor="white")
    ax = fig.add_axes([0.02, 0.02, 0.96, 0.96])

    coords = spot_table[["x", "y"]]
    draw_spatial_background(ax, adata, coords, tissue_alpha=0.84)
    ax.scatter(spot_table["x"], spot_table["y"], s=spot_size, c="#ddd8d1", alpha=0.18, linewidths=0, rasterized=True)

    context_table = spot_table.loc[spot_table["domain"].isin(context_domains)]
    for domain, frame in context_table.groupby("domain", sort=False):
        color = blend_with_white(frame["domain_color"].iloc[0], 0.48)
        ax.scatter(frame["x"], frame["y"], s=spot_size, c=color, linewidths=0, alpha=0.58, rasterized=True)

    focus_table = spot_table.loc[spot_table["domain"].isin(focus_domains)]
    for domain, frame in focus_table.groupby("domain", sort=False):
        color = frame["domain_color"].iloc[0]
        ax.scatter(frame["x"], frame["y"], s=spot_size, c=color, linewidths=0, alpha=0.96, rasterized=True)
        draw_density_outline(ax, frame[["x", "y"]].to_numpy(), color=color, linewidth=1.7, quantile=0.74)

    bbox_width = bbox[1] - bbox[0]
    bbox_height = bbox[3] - bbox[2]
    for idx, row in enumerate(panel_labels.loc[panel_labels["focus_or_context"] == "focus"].itertuples(index=False)):
        dx = (0.08 + 0.03 * (idx % 2)) * bbox_width * (1 if idx % 2 == 0 else -1)
        dy = -(0.06 + 0.025 * idx) * bbox_height
        add_focus_label(ax, x=row.label_x, y=row.label_y, text=row.label_text, dx=dx, dy=dy)

    clip_view_to_bbox(ax, bbox)
    draw_scale_bar(ax, pixels_per_um=pixels_per_um)
    draw_overview_inset(ax, spot_table, bbox)

    save_figure(fig, figure_file(output_stem))
    plt.close(fig)


def main() -> None:
    args = parse_args()
    ensure_dirs()

    adata = sc.read_h5ad(args.input)
    if args.domain_column not in adata.obs.columns:
        raise ValueError(f"`{args.domain_column}` was not found in AnnData obs.")

    domain_map = pd.read_csv(args.domain_map, sep="\t")
    domain_map["domain"] = domain_map["domain"].astype(str)
    spatial_labels = pd.read_csv(args.spatial_labels, sep="\t")
    spatial_labels["domain"] = spatial_labels["domain"].astype(str)

    coords = extract_spatial_coords(adata)
    spot_table = coords.copy()
    spot_table["domain"] = adata.obs[args.domain_column].astype(str).values
    spot_table = spot_table.merge(
        domain_map[["domain", "structural_group", "structural_color", "domain_color"]],
        on="domain",
        how="left",
    )

    pixels_per_um = estimate_pixels_per_um(adata, bin_size_um=args.bin_size_um)
    _ = full_bbox(coords)

    for panel_id, output_name in OUTPUT_NAMES.items():
        panel_frame = spatial_labels.loc[spatial_labels["panel_id"] == panel_id].copy()
        if panel_frame.empty:
            continue
        draw_panel(
            adata=adata,
            spot_table=spot_table,
            panel_labels=panel_frame,
            output_stem=output_name,
            spot_size=args.spot_size,
            pixels_per_um=pixels_per_um,
        )


if __name__ == "__main__":
    main()

