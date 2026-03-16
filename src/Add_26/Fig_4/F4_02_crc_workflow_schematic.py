#!/usr/bin/env python3
# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - 运行方式：`python src/Add_26/Fig_4/F4_02_crc_workflow_schematic.py`
# - 依赖包：pandas, matplotlib
# - 主要输入：
#   - `results/Add_26/Fig_4/fig4a_crc_workflow_meta.tsv`
# - 主要输出：
#   - `figures/Add_26/Fig_4/Fig4A_crc_workflow.pdf`
#   - `figures/Add_26/Fig_4/Fig4A_crc_workflow.png`

from __future__ import annotations

import argparse

import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt
import pandas as pd
from matplotlib.patches import FancyArrowPatch, FancyBboxPatch

from f4_common import figure_file, save_figure


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Draw the Figure 4 workflow schematic.")
    parser.add_argument(
        "--workflow-meta",
        default="results/Add_26/Fig_4/fig4a_crc_workflow_meta.tsv",
        help="Workflow metadata table exported by F4_01.",
    )
    return parser.parse_args()


def lookup_metrics(path: str) -> dict[str, str]:
    frame = pd.read_csv(path, sep="\t")
    return {row.metric: str(row.value) for row in frame.itertuples(index=False)}


def draw_lane_label(ax, x: float, y: float, width: float, label: str, color: str) -> None:
    patch = FancyBboxPatch(
        (x, y),
        width,
        0.08,
        boxstyle="round,pad=0.012,rounding_size=0.03",
        linewidth=0,
        facecolor=color,
        alpha=0.16,
    )
    ax.add_patch(patch)
    ax.text(x + width / 2.0, y + 0.04, label, ha="center", va="center", fontsize=9.2, color=color, fontweight="bold")


def draw_node(
    ax,
    *,
    xy: tuple[float, float],
    width: float,
    height: float,
    title: str,
    detail: str,
    accent: str,
    chip: str | None = None,
) -> None:
    x, y = xy
    patch = FancyBboxPatch(
        (x, y),
        width,
        height,
        boxstyle="round,pad=0.016,rounding_size=0.03",
        linewidth=1.05,
        edgecolor=accent,
        facecolor="white",
    )
    ax.add_patch(patch)
    ax.add_patch(
        FancyBboxPatch(
            (x + 0.012, y + height - 0.07),
            width * 0.48,
            0.045,
            boxstyle="round,pad=0.01,rounding_size=0.02",
            linewidth=0,
            facecolor=accent,
            alpha=0.15,
        )
    )
    ax.text(x + 0.03, y + height - 0.05, title, ha="left", va="center", fontsize=10.5, fontweight="bold", color="#1f1f24")
    ax.text(x + 0.03, y + 0.075, detail, ha="left", va="bottom", fontsize=9.2, color="#4a4a52", linespacing=1.35)
    if chip:
        chip_w = min(0.12 + 0.008 * len(chip), width - 0.05)
        chip_patch = FancyBboxPatch(
            (x + width - chip_w - 0.02, y + 0.018),
            chip_w,
            0.048,
            boxstyle="round,pad=0.008,rounding_size=0.02",
            linewidth=0,
            facecolor="#f3f0ea",
        )
        ax.add_patch(chip_patch)
        ax.text(x + width - chip_w / 2.0 - 0.02, y + 0.042, chip, ha="center", va="center", fontsize=8.2, color="#5a4b3d")


def draw_arrow(ax, start: tuple[float, float], end: tuple[float, float], color: str = "#7d7267") -> None:
    arrow = FancyArrowPatch(
        start,
        end,
        arrowstyle="-|>",
        mutation_scale=12,
        linewidth=1.45,
        color=color,
        shrinkA=2,
        shrinkB=3,
        connectionstyle="arc3,rad=0.0",
    )
    ax.add_patch(arrow)


def main() -> None:
    args = parse_args()
    metrics = lookup_metrics(args.workflow_meta)

    n_spots = int(float(metrics.get("n_spots", "0")))
    n_programs = int(float(metrics.get("n_programs", "65")))
    n_domains = int(float(metrics.get("n_domains", "42")))
    n_structural = int(float(metrics.get("n_structural_groups", "8")))
    bin_size = int(float(metrics.get("bin_size_um", "16")))

    fig = plt.figure(figsize=(11.8, 4.2), facecolor="white")
    ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, 1)
    ax.set_ylim(0, 1)
    ax.axis("off")

    draw_lane_label(ax, 0.055, 0.875, 0.235, "Input tissue and program layer", "#6f7d92")
    draw_lane_label(ax, 0.335, 0.875, 0.33, "Interpretable spatial annotation path", "#9e6247")
    draw_lane_label(ax, 0.705, 0.875, 0.23, "Structural readout for main panels", "#4b7d6b")

    boxes = [
        {
            "xy": (0.05, 0.28),
            "width": 0.14,
            "height": 0.46,
            "title": "CRC Visium HD",
            "detail": f"{bin_size} um bins\nH&E-linked spatial coordinates",
            "accent": "#6f7d92",
            "chip": f"{n_spots:,} bins",
        },
        {
            "xy": (0.215, 0.28),
            "width": 0.14,
            "height": 0.46,
            "title": "Reference programs",
            "detail": f"CRC de novo programs\nlabel harmonization and family tags",
            "accent": "#8f7748",
            "chip": f"{n_programs} programs",
        },
        {
            "xy": (0.38, 0.28),
            "width": 0.14,
            "height": 0.46,
            "title": "Program scoring",
            "detail": "Spot-wise program scores\nrobust z scaling and QC filtering",
            "accent": "#9e6247",
            "chip": "spot x program",
        },
        {
            "xy": (0.545, 0.28),
            "width": 0.14,
            "height": 0.46,
            "title": "Spatial graph",
            "detail": "KNN graph on the score matrix\nLeiden segmentation of spatial states",
            "accent": "#9e6247",
            "chip": f"{n_domains} domains",
        },
        {
            "xy": (0.71, 0.28),
            "width": 0.14,
            "height": 0.46,
            "title": "Structural merge",
            "detail": "Tumor, immune, stromal and vascular\nmeta-domains for the main figure",
            "accent": "#4b7d6b",
            "chip": f"{n_structural} groups",
        },
        {
            "xy": (0.875, 0.28),
            "width": 0.075,
            "height": 0.46,
            "title": "Panels",
            "detail": "B\nC\nD-F",
            "accent": "#4b7d6b",
            "chip": None,
        },
    ]

    for node in boxes:
        draw_node(ax, **node)

    arrow_y = 0.51
    arrow_pairs = [
        ((0.19, arrow_y), (0.215, arrow_y)),
        ((0.355, arrow_y), (0.38, arrow_y)),
        ((0.52, arrow_y), (0.545, arrow_y)),
        ((0.685, arrow_y), (0.71, arrow_y)),
        ((0.85, arrow_y), (0.875, arrow_y)),
    ]
    for start, end in arrow_pairs:
        draw_arrow(ax, start, end)

    ax.text(
        0.13,
        0.18,
        "Raw spatial transcriptome",
        ha="center",
        va="center",
        fontsize=8.7,
        color="#6f7d92",
        fontweight="semibold",
    )
    ax.text(
        0.46,
        0.18,
        "Program to domain path is visible in the figure",
        ha="center",
        va="center",
        fontsize=8.7,
        color="#8d5641",
        fontweight="semibold",
    )
    ax.text(
        0.81,
        0.18,
        "Shared spatial grammar for B and D-F",
        ha="center",
        va="center",
        fontsize=8.7,
        color="#4b7d6b",
        fontweight="semibold",
    )

    ax.text(
        0.91,
        0.735,
        "Overview\nHeatmap\nZooms",
        ha="center",
        va="top",
        fontsize=8.2,
        color="#4a4a52",
        linespacing=1.35,
    )

    save_figure(fig, figure_file("Fig4A_crc_workflow"))
    plt.close(fig)


if __name__ == "__main__":
    main()

