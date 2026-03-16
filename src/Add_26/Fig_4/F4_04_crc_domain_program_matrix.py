#!/usr/bin/env python3
# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - 运行方式：`python src/Add_26/Fig_4/F4_04_crc_domain_program_matrix.py`
# - 依赖包：pandas, numpy, matplotlib
# - 主要输入：
#   - `results/Add_26/Fig_4/fig4c_domain_program_top_table.tsv`
#   - `results/Add_26/Fig_4/fig4c_domain_program_full_matrix.tsv`
#   - `results/Add_26/Fig_4/fig4b_domain_mapping_full.tsv`
# - 主要输出：
#   - `figures/Add_26/Fig_4/Fig4C_crc_domain_programs.pdf`
#   - `figures/Add_26/Fig_4/Fig4C_crc_domain_programs.png`
#   - `figures/Add_26/Fig_4/Fig4C_crc_domain_programs_full_matrix.pdf`
#   - `figures/Add_26/Fig_4/Fig4C_crc_domain_programs_full_matrix.png`

from __future__ import annotations

import argparse

import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from matplotlib.colors import to_rgba
from matplotlib.gridspec import GridSpec
from matplotlib.patches import Rectangle

from f4_common import (
    PROGRAM_FAMILY_COLORS,
    add_text_label,
    figure_file,
    make_expression_cmap,
    save_figure,
)


STATUS_COLORS = {
    "Annotated": "#d9ccbb",
    "Novel / unresolved": "#8a9bb0",
}


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Draw the Figure 4 domain-program matrix.")
    parser.add_argument(
        "--top-table",
        default="results/Add_26/Fig_4/fig4c_domain_program_top_table.tsv",
        help="Top domain-program table from F4_01.",
    )
    parser.add_argument(
        "--full-table",
        default="results/Add_26/Fig_4/fig4c_domain_program_full_matrix.tsv",
        help="Full domain-program matrix table from F4_01.",
    )
    parser.add_argument(
        "--domain-map",
        default="results/Add_26/Fig_4/fig4b_domain_mapping_full.tsv",
        help="Domain mapping table from F4_01.",
    )
    parser.add_argument("--max-programs", type=int, default=16, help="Maximum programs kept in the main panel.")
    parser.add_argument("--clip-z", type=float, default=2.75, help="Upper clip for the mean-z heatmap.")
    return parser.parse_args()


def select_panel_programs(top_table: pd.DataFrame, max_programs: int) -> list[str]:
    anchor_programs = (
        top_table.sort_values(["structural_group_order", "specificity_score"], ascending=[True, False])
        .groupby("structural_group", as_index=False)
        .first()["program_id"]
        .tolist()
    )
    ranked_programs = (
        top_table[["program_id", "program_display_id", "panel_priority"]]
        .drop_duplicates()
        .sort_values(["panel_priority", "program_display_id"], ascending=[False, True])["program_id"]
        .tolist()
    )
    selected: list[str] = []
    for program_id in anchor_programs + ranked_programs:
        if program_id not in selected:
            selected.append(program_id)
        if len(selected) >= max_programs:
            break
    return selected


def build_matrices(
    *,
    full_table: pd.DataFrame,
    domain_map: pd.DataFrame,
    program_ids: list[str],
    clip_z: float,
) -> tuple[np.ndarray, np.ndarray, pd.DataFrame]:
    ordered_domains = domain_map.sort_values("domain_order")["domain"].tolist()
    meta = (
        full_table.loc[full_table["program_id"].isin(program_ids), ["program_id", "program_display_id", "program_label_short", "program_family", "annotation_status"]]
        .drop_duplicates("program_id")
        .set_index("program_id")
        .loc[program_ids]
        .reset_index()
    )

    mean_matrix = (
        full_table.loc[full_table["program_id"].isin(program_ids)]
        .pivot_table(index="domain", columns="program_id", values="mean_z")
        .reindex(index=ordered_domains, columns=program_ids)
        .fillna(0.0)
        .clip(lower=-0.6, upper=clip_z)
        .to_numpy()
    )
    frac_matrix = (
        full_table.loc[full_table["program_id"].isin(program_ids)]
        .pivot_table(index="domain", columns="program_id", values="fraction_high")
        .reindex(index=ordered_domains, columns=program_ids)
        .fillna(0.0)
        .to_numpy()
    )
    return mean_matrix, frac_matrix, meta


def group_boundaries(domain_map: pd.DataFrame) -> list[tuple[float, str]]:
    ordered = domain_map.sort_values("domain_order")[["domain", "structural_group"]].reset_index(drop=True)
    boundaries: list[tuple[float, str]] = []
    start = 0
    current = ordered.loc[0, "structural_group"]
    for idx, value in enumerate(ordered["structural_group"].tolist() + ["__END__"]):
        if idx == len(ordered) or value != current:
            center = (start + idx - 1) / 2.0
            boundaries.append((center, current))
            if idx < len(ordered):
                current = value
                start = idx
    return boundaries


def separator_positions(domain_map: pd.DataFrame) -> list[float]:
    ordered = domain_map.sort_values("domain_order")["structural_group"].reset_index(drop=True)
    return [idx - 0.5 for idx in range(1, len(ordered)) if ordered[idx] != ordered[idx - 1]]


def draw_domain_axis(ax, domain_map: pd.DataFrame) -> None:
    ordered = domain_map.sort_values("domain_order").reset_index(drop=True)
    ax.set_xlim(0, 1.9)
    ax.set_ylim(len(ordered) - 0.5, -0.5)
    ax.axis("off")
    for idx, row in enumerate(ordered.itertuples(index=False)):
        ax.add_patch(Rectangle((0.0, idx - 0.5), 0.26, 1.0, facecolor=row.structural_color, edgecolor="white", linewidth=0.6))
        ax.text(0.33, idx, row.domain_display_id, ha="left", va="center", fontsize=8.0, fontweight="semibold", color="#242429")
    for center, label in group_boundaries(domain_map):
        ax.text(1.1, center, label.replace(" ", "\n", 1), ha="center", va="center", fontsize=8.1, color="#4a4a52")


def draw_annotation_strip(ax, colors: list[str], label: str) -> None:
    rgba = np.array([[to_rgba(color) for color in colors]])
    ax.imshow(rgba, aspect="auto", interpolation="nearest")
    ax.set_yticks([0])
    ax.set_yticklabels([label], fontsize=8.1, color="#4a4a52")
    ax.set_xticks([])
    ax.tick_params(length=0)
    for spine in ax.spines.values():
        spine.set_visible(False)


def draw_program_guide(ax, meta: pd.DataFrame) -> None:
    ax.axis("off")
    ax.text(0.0, 0.985, "Selected programs", ha="left", va="top", fontsize=10.4, fontweight="bold", color="#1f1f24")
    y = 0.93
    for row in meta.itertuples(index=False):
        ax.add_patch(Rectangle((0.0, y - 0.02), 0.032, 0.024, facecolor=PROGRAM_FAMILY_COLORS.get(row.program_family, "#a0a0a0"), edgecolor="none"))
        ax.text(0.046, y - 0.008, row.program_display_id, ha="left", va="center", fontsize=8.2, fontweight="bold", color="#1f1f24")
        ax.text(0.18, y - 0.008, row.program_label_short, ha="left", va="center", fontsize=8.0, color="#4a4a52")
        y -= 0.053
        if y < 0.17:
            break

    ax.text(0.0, 0.13, "Heatmap fill", ha="left", va="center", fontsize=8.0, color="#4a4a52", fontweight="semibold")
    ax.text(0.42, 0.13, "mean z-score", ha="left", va="center", fontsize=8.0, color="#4a4a52")
    ax.text(0.0, 0.08, "Dot size", ha="left", va="center", fontsize=8.0, color="#4a4a52", fontweight="semibold")
    ax.text(0.42, 0.08, "fraction of high-score bins", ha="left", va="center", fontsize=8.0, color="#4a4a52")

    for size, x, label in [(38, 0.08, "0.25"), (92, 0.17, "0.50"), (162, 0.29, "0.75")]:
        ax.scatter(x, 0.03, s=size, facecolor="#3e647f", edgecolor="white", linewidth=0.6)
        ax.text(x + 0.055, 0.03, label, ha="left", va="center", fontsize=7.7, color="#4a4a52")


def add_horizontal_separators(ax, positions: list[float], n_cols: int) -> None:
    for y in positions:
        ax.hlines(y, -0.5, n_cols - 0.5, color="#f1ede6", linewidth=1.1)


def main() -> None:
    args = parse_args()
    top_table = pd.read_csv(args.top_table, sep="\t")
    full_table = pd.read_csv(args.full_table, sep="\t")
    domain_map = pd.read_csv(args.domain_map, sep="\t")

    selected_programs = select_panel_programs(top_table, max_programs=args.max_programs)
    mean_matrix, frac_matrix, meta = build_matrices(
        full_table=full_table,
        domain_map=domain_map,
        program_ids=selected_programs,
        clip_z=args.clip_z,
    )

    domain_map = domain_map.sort_values("domain_order").reset_index(drop=True)
    separators = separator_positions(domain_map)
    family_colors = [PROGRAM_FAMILY_COLORS.get(value, "#a0a0a0") for value in meta["program_family"]]
    status_colors = [STATUS_COLORS.get(value, "#8a9bb0") for value in meta["annotation_status"]]

    fig = plt.figure(figsize=(13.2, 10.1), facecolor="white")
    gs = GridSpec(
        4,
        4,
        figure=fig,
        height_ratios=[0.18, 0.18, 1.0, 0.02],
        width_ratios=[0.18, 1.0, 0.72, 0.58],
        wspace=0.05,
        hspace=0.04,
    )

    ax_family = fig.add_subplot(gs[0, 1])
    ax_status = fig.add_subplot(gs[1, 1])
    ax_domain = fig.add_subplot(gs[2, 0])
    ax_heat = fig.add_subplot(gs[2, 1])
    ax_frac = fig.add_subplot(gs[2, 2], sharey=ax_heat)
    ax_guide = fig.add_subplot(gs[:, 3])

    draw_annotation_strip(ax_family, family_colors, "Family")
    draw_annotation_strip(ax_status, status_colors, "Status")
    draw_domain_axis(ax_domain, domain_map)

    heat = ax_heat.imshow(mean_matrix, aspect="auto", cmap=make_expression_cmap(), vmin=-0.6, vmax=args.clip_z)
    ax_heat.set_xticks(np.arange(len(selected_programs)))
    ax_heat.set_xticklabels(meta["program_display_id"], rotation=90, fontsize=8.2)
    ax_heat.set_yticks(np.arange(len(domain_map)))
    ax_heat.set_yticklabels([])
    ax_heat.tick_params(length=0)
    ax_heat.set_xlim(-0.5, len(selected_programs) - 0.5)
    ax_heat.set_ylim(len(domain_map) - 0.5, -0.5)
    for spine in ax_heat.spines.values():
        spine.set_visible(False)
    add_horizontal_separators(ax_heat, separators, len(selected_programs))
    ax_heat.set_xlabel("Programs retained in the main figure", fontsize=8.8, color="#4a4a52")

    x_grid, y_grid = np.meshgrid(np.arange(len(selected_programs)), np.arange(len(domain_map)))
    dot_sizes = 18 + frac_matrix * 185
    ax_frac.scatter(
        x_grid.ravel(),
        y_grid.ravel(),
        s=dot_sizes.ravel(),
        c="#3e647f",
        edgecolors="white",
        linewidths=0.6,
        alpha=0.96,
    )
    ax_frac.set_xlim(-0.5, len(selected_programs) - 0.5)
    ax_frac.set_ylim(len(domain_map) - 0.5, -0.5)
    ax_frac.set_xticks(np.arange(len(selected_programs)))
    ax_frac.set_xticklabels(meta["program_display_id"], rotation=90, fontsize=8.2)
    ax_frac.set_yticks(np.arange(len(domain_map)))
    ax_frac.set_yticklabels([])
    ax_frac.tick_params(length=0)
    for spine in ax_frac.spines.values():
        spine.set_visible(False)
    add_horizontal_separators(ax_frac, separators, len(selected_programs))
    ax_frac.set_xlabel("High-score fraction", fontsize=8.8, color="#4a4a52")

    cbar = fig.colorbar(heat, ax=[ax_heat, ax_frac], fraction=0.025, pad=0.018)
    cbar.outline.set_visible(False)
    cbar.ax.tick_params(labelsize=7.7, length=0)
    cbar.set_label("mean z-score", fontsize=8.4, color="#4a4a52")

    draw_program_guide(ax_guide, meta)
    save_figure(fig, figure_file("Fig4C_crc_domain_programs"))
    plt.close(fig)

    full_programs = (
        full_table[["program_id", "program_display_id", "program_label_short", "program_family", "annotation_status", "panel_priority"]]
        .drop_duplicates("program_id")
        .sort_values(["panel_priority", "program_display_id"], ascending=[False, True])["program_id"]
        .tolist()
    )
    mean_full, _, full_meta = build_matrices(
        full_table=full_table,
        domain_map=domain_map,
        program_ids=full_programs,
        clip_z=args.clip_z,
    )
    full_family_colors = [PROGRAM_FAMILY_COLORS.get(value, "#a0a0a0") for value in full_meta["program_family"]]

    fig_sup = plt.figure(figsize=(16.0, 10.6), facecolor="white")
    gs_sup = GridSpec(2, 2, figure=fig_sup, height_ratios=[0.18, 1.0], width_ratios=[0.2, 1.0], hspace=0.04, wspace=0.04)
    ax_sup_top = fig_sup.add_subplot(gs_sup[0, 1])
    ax_sup_domain = fig_sup.add_subplot(gs_sup[1, 0])
    ax_sup_heat = fig_sup.add_subplot(gs_sup[1, 1])

    draw_annotation_strip(ax_sup_top, full_family_colors, "Family")
    draw_domain_axis(ax_sup_domain, domain_map)
    heat_sup = ax_sup_heat.imshow(mean_full, aspect="auto", cmap=make_expression_cmap(), vmin=-0.6, vmax=args.clip_z)
    ax_sup_heat.set_xticks(np.arange(len(full_programs)))
    ax_sup_heat.set_xticklabels(full_meta["program_display_id"], rotation=90, fontsize=7.1)
    ax_sup_heat.set_yticks(np.arange(len(domain_map)))
    ax_sup_heat.set_yticklabels([])
    ax_sup_heat.tick_params(length=0)
    for spine in ax_sup_heat.spines.values():
        spine.set_visible(False)
    add_horizontal_separators(ax_sup_heat, separators, len(full_programs))
    cbar_sup = fig_sup.colorbar(heat_sup, ax=ax_sup_heat, fraction=0.028, pad=0.015)
    cbar_sup.outline.set_visible(False)
    cbar_sup.ax.tick_params(labelsize=7.4, length=0)
    cbar_sup.set_label("mean z-score", fontsize=8.1, color="#4a4a52")
    save_figure(fig_sup, figure_file("Fig4C_crc_domain_programs_full_matrix"))
    plt.close(fig_sup)


if __name__ == "__main__":
    main()

